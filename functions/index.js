/* eslint-disable max-len */
const crypto = require("crypto");
const {onRequest} = require("firebase-functions/v2/https");
const express = require("express");
const cors = require("cors");

const MAX_QUERY_LENGTH = 100;
const RATE_LIMIT_WINDOW_MS = 60 * 1000;
const RATE_LIMIT_MAX_REQUESTS = 60;
const MAX_TRACKED_IPS = 1000;
const UPSTREAM_TIMEOUT_MS = 10000;

const app = express();
app.disable("x-powered-by");
// Trust the single Google Front End proxy hop so req.ip cannot be spoofed
// via client-supplied leftmost X-Forwarded-For values.
app.set("trust proxy", 1);

// Parse allowed origins from env (comma-separated).
// Mobile clients do not send an Origin header and remain allowed;
// browser requests fail closed unless their Origin is explicitly allowlisted.
const allowedOrigins = (process.env.ALLOWED_ORIGINS || "")
    .split(",")
    .map((o) => o.trim())
    .filter(Boolean);

app.use(
    cors({
      origin: (origin, callback) => {
        if (!origin) {
          return callback(null, true);
        }
        if (allowedOrigins.length > 0 && allowedOrigins.includes(origin)) {
          return callback(null, true);
        }
        return callback(null, false);
      },
      methods: ["GET"],
    }),
);

// Basic security headers for API responses.
app.use((req, res, next) => {
  res.setHeader("X-Content-Type-Options", "nosniff");
  res.setHeader("X-Frame-Options", "DENY");
  res.setHeader("Cache-Control", "no-store");
  next();
});

// Lightweight per-instance sliding-window rate limiter to protect API quota.
const rateLimitStore = new Map();

/**
 * Extracts a client identifier for rate limiting using Express's proxy-aware req.ip.
 * @param {object} req Express request object.
 * @return {string} Client IP string.
 */
function getClientIp(req) {
  return req.ip || "unknown";
}

/**
 * Checks whether a client IP has exceeded the rate limit.
 * @param {string} ip Client IP address.
 * @return {boolean} True if allowed, false if rate-limited.
 */
function checkRateLimit(ip) {
  const now = Date.now();
  let entry = rateLimitStore.get(ip);

  if (!entry || now - entry.windowStart >= RATE_LIMIT_WINDOW_MS) {
    if (rateLimitStore.size >= MAX_TRACKED_IPS) {
      // Evict expired entries first, then oldest entry if still full.
      for (const [key, val] of rateLimitStore.entries()) {
        if (now - val.windowStart >= RATE_LIMIT_WINDOW_MS) {
          rateLimitStore.delete(key);
        }
      }
      if (rateLimitStore.size >= MAX_TRACKED_IPS) {
        const oldestKey = rateLimitStore.keys().next().value;
        rateLimitStore.delete(oldestKey);
      }
    }
    entry = {count: 1, windowStart: now};
    rateLimitStore.set(ip, entry);
    return true;
  }

  entry.count += 1;
  return entry.count <= RATE_LIMIT_MAX_REQUESTS;
}

/**
 * Constant-time token verification when TRANSLATE_API_TOKEN is configured.
 * @param {string} provided Token from request header.
 * @param {string} expected Expected token from server env.
 * @return {boolean} True if tokens match.
 */
function isValidApiToken(provided, expected) {
  if (typeof provided !== "string" || provided.length === 0) {
    return false;
  }
  const a = Buffer.from(provided, "utf8");
  const b = Buffer.from(expected, "utf8");
  if (a.length !== b.length) {
    return false;
  }
  return crypto.timingSafeEqual(a, b);
}

app.get("/translate", async (req, res) => {
  try {
    // Enforce rate limiting BEFORE token verification to block key brute-forcing.
    const clientIp = getClientIp(req);
    if (!checkRateLimit(clientIp)) {
      res.setHeader("Retry-After", "60");
      return res.status(429).json({error: "rate_limit_exceeded"});
    }

    // Optional API token guard if configured on the server.
    const requiredToken = process.env.TRANSLATE_API_TOKEN;
    if (requiredToken) {
      const providedToken = req.get("x-api-key") || "";
      if (!isValidApiToken(providedToken, requiredToken)) {
        return res.status(401).json({error: "unauthorized"});
      }
    }

    const googleKey = process.env.GOOGLE_KEY;
    if (!googleKey) {
      console.error("Translate API configuration error: missing GOOGLE_KEY");
      return res.status(503).json({error: "service_unavailable"});
    }

    // Strict input validation against HTTP Parameter Pollution and abuse.
    const rawQuery = req.query.q;
    if (typeof rawQuery !== "string") {
      return res.status(400).json({error: "invalid_query"});
    }

    const text = rawQuery.trim();
    if (!text) {
      return res.status(400).json({error: "missing_query"});
    }
    if (text.length > MAX_QUERY_LENGTH) {
      return res.status(400).json({error: "query_too_long"});
    }
    // Reject ASCII control characters.
    for (let i = 0; i < text.length; i++) {
      const code = text.charCodeAt(i);
      if (code < 0x20 || code === 0x7f) {
        return res.status(400).json({error: "invalid_characters"});
      }
    }

    // Pass API key in header rather than URL query string to avoid log/error leakage.
    const upstreamRes = await fetch(
        "https://translation.googleapis.com/language/translate/v2",
        {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            "X-Goog-Api-Key": googleKey,
          },
          body: JSON.stringify({
            q: text,
            source: "en",
            target: "vi",
            format: "text",
          }),
          signal: AbortSignal.timeout(UPSTREAM_TIMEOUT_MS),
        },
    );

    if (!upstreamRes.ok) {
      console.error(`Upstream Translate API error: HTTP ${upstreamRes.status}`);
      return res.status(502).json({error: "translate_error"});
    }

    const data = await upstreamRes.json();
    let translatedText = null;
    if (
      data &&
      data.data &&
      Array.isArray(data.data.translations) &&
      data.data.translations.length > 0 &&
      typeof data.data.translations[0].translatedText === "string"
    ) {
      translatedText = data.data.translations[0].translatedText;
    }

    return res.json({result: translatedText});
  } catch (err) {
    // Log sanitized error message only; never expose upstream details to clients.
    const message = err && err.name === "TimeoutError" ?
      "Upstream request timed out" :
      (err && err.message ? err.message : "Unknown error");
    console.error("Translate API error:", message);
    return res.status(500).json({error: "translate_error"});
  }
});

// Export with bounded concurrency and timeout to protect billing & resources.
exports.api = onRequest(
    {
      maxInstances: 10,
      timeoutSeconds: 15,
      memory: "256MiB",
    },
    app,
);
