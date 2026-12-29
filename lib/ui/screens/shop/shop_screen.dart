import 'dart:async';

import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/widgets/liquid_glass_surface.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Store & Monetization hub: Rewarded Ad for Free Coins, VIP PRO / Remove Ads /
/// Coin Packs (IAP-ready via BillingAdapter), and Coin-to-Booster exchange.
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  bool _isBusy = false;

  void _showSnack(String message, {Color? bg}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(backgroundColor: bg, content: Text(message)));
  }

  Future<void> _watchRewardedAd(ThemeColors theme) async {
    if (_isBusy) return;
    final econ = MonetizationService.instance;
    if (econ.remainingRewardedAdsToday <= 0) {
      _showSnack(Strings.adDailyLimitReached);
      return;
    }

    _isBusy = true;
    try {
      // Simulated 3-second rewarded ad countdown dialog (swap with AdMob SDK at release)
      final completed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _SimulatedRewardedAdDialog(theme: theme),
      );

      if (completed == true && mounted) {
        final ok = await econ.claimRewardedAdCoins();
        if (ok && mounted) {
          _showSnack(
            '🎉 ${Strings.adRewardClaimed}',
            bg: Colors.green.shade700,
          );
        }
      }
    } finally {
      _isBusy = false;
    }
  }

  Future<void> _buyIap(String productId) async {
    if (_isBusy) return;
    _isBusy = true;
    try {
      final ok = await MonetizationService.instance.purchaseProduct(productId);
      _showSnack(
        ok ? '✅ ${Strings.purchaseSuccess}' : Strings.tryAgain,
        bg: ok ? Colors.green.shade700 : Colors.red.shade600,
      );
    } finally {
      _isBusy = false;
    }
  }

  Future<void> _buyHintPack() async {
    if (_isBusy) return;
    _isBusy = true;
    try {
      final ok = await MonetizationService.instance.buyHintPackWithCoins();
      _showSnack(
        ok ? '💡 ${Strings.purchaseSuccess}' : Strings.notEnoughCoins,
        bg: ok ? Colors.green.shade700 : Colors.orange.shade800,
      );
    } finally {
      _isBusy = false;
    }
  }

  Future<void> _buyStreakFreeze() async {
    if (_isBusy) return;
    _isBusy = true;
    try {
      final ok = await MonetizationService.instance.buyStreakFreezeWithCoins();
      _showSnack(
        ok ? '🛡️ ${Strings.purchaseSuccess}' : Strings.notEnoughCoins,
        bg: ok ? Colors.green.shade700 : Colors.orange.shade800,
      );
    } finally {
      _isBusy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final econ = context.watch<MonetizationService>();

    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(gradient: theme.backgroundGradient),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            centerTitle: true,
            title: Text(Strings.shop),
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 660),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  children: [
                    // Wallet Summary Bar
                    LiquidGlassSurface(
                      padding: const EdgeInsets.all(16),
                      borderRadius: 22,
                      enableBackdropBlur: false,
                      child: Row(
                        children: [
                          Expanded(
                            child: _walletItem(
                              '🪙',
                              '${econ.coins}',
                              Strings.coins,
                              Colors.amber.shade800,
                            ),
                          ),
                          Expanded(
                            child: _walletItem(
                              '💡',
                              econ.isPro ? '∞' : '${econ.hintTokens}',
                              Strings.hints,
                              Colors.indigo,
                            ),
                          ),
                          Expanded(
                            child: _walletItem(
                              '🛡️',
                              '${econ.streakFreezes}',
                              Strings.streakFreeze,
                              Colors.teal.shade700,
                            ),
                          ),
                          if (econ.isPro)
                            Expanded(
                              child: _walletItem(
                                '👑',
                                'PRO',
                                'VIP',
                                Colors.purple.shade700,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Sandbox Notice
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blueGrey.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline_rounded, size: 17),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              Strings.demoSandboxNote,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: theme.textColor.withValues(alpha: 0.8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Section 1: Rewarded Ad for Free Coins (hidden until real Ads SDK is enabled)
                    if (econ.adsEnabled) ...[
                      _sectionHeader(Strings.freeRewardsSection, theme),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.green.shade600,
                              Colors.teal.shade600,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.green.withValues(alpha: 0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Text('🎬', style: TextStyle(fontSize: 36)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    Strings.watchAdFreeCoins,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${econ.remainingRewardedAdsToday}/${MonetizationService.maxDailyRewardedAds} ${Strings.adsLeftToday}',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: Colors.green.shade800,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed:
                                  econ.remainingRewardedAdsToday > 0
                                      ? () => _watchRewardedAd(theme)
                                      : null,
                              child: const Text(
                                '+50 🪙',
                                style: TextStyle(fontWeight: FontWeight.w900),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Section 2: Premium Store IAP Packs (only shown when real Store Billing is enabled)
                    if (econ.storeBillingEnabled) ...[
                      _sectionHeader(Strings.premiumPacksSection, theme),
                      const SizedBox(height: 10),

                      _buildStoreCard(
                        emoji: '👑',
                        title: Strings.vipPro,
                        subtitle: Strings.vipProDesc,
                        priceText: econ.isPro ? Strings.owned : '\$2.99 / mo',
                        accent: Colors.purple.shade700,
                        owned: econ.isPro,
                        theme: theme,
                        onBuy: () => _buyIap(StoreProductIds.proMonthly),
                      ),
                      if (econ.adsEnabled)
                        _buildStoreCard(
                          emoji: '🚫',
                          title: Strings.removeAds,
                          subtitle: Strings.removeAdsDesc,
                          priceText: econ.adsRemoved ? Strings.owned : '\$1.99',
                          accent: Colors.deepOrange.shade600,
                          owned: econ.adsRemoved,
                          theme: theme,
                          onBuy: () => _buyIap(StoreProductIds.removeAds),
                        ),
                      _buildStoreCard(
                        emoji: '🪙',
                        title: Strings.coinPack500,
                        subtitle: '+500 ${Strings.coins}',
                        priceText: '\$0.99',
                        accent: Colors.amber.shade800,
                        owned: false,
                        theme: theme,
                        onBuy: () => _buyIap(StoreProductIds.coinsPack500),
                      ),
                      _buildStoreCard(
                        emoji: '💰',
                        title: Strings.coinPack1500,
                        subtitle: '+1,500 ${Strings.coins}',
                        priceText: '\$2.49',
                        accent: Colors.orange.shade800,
                        owned: false,
                        theme: theme,
                        onBuy: () => _buyIap(StoreProductIds.coinsPack1500),
                      ),
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.center,
                        child: TextButton.icon(
                          onPressed: () async {
                            final count =
                                await MonetizationService.instance
                                    .restorePurchases();
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  count > 0
                                      ? Strings.restorePurchasesSuccess
                                      : Strings.restorePurchasesNone,
                                ),
                              ),
                            );
                          },
                          icon: Icon(
                            Icons.restore_rounded,
                            size: 18,
                            color: theme.iconColor,
                          ),
                          label: Text(
                            Strings.restorePurchases,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: theme.iconColor,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Section 3: Exchange Earned Coins for Boosters
                    _sectionHeader(Strings.coinExchangeSection, theme),
                    const SizedBox(height: 10),

                    _buildStoreCard(
                      emoji: '💡',
                      title: Strings.hintPackTitle,
                      subtitle: Strings.hintPackDesc,
                      priceText: '🪙 ${MonetizationService.hintPackCostCoins}',
                      accent: Colors.indigo.shade600,
                      owned: false,
                      actionLabel: Strings.exchangeNow,
                      theme: theme,
                      onBuy: _buyHintPack,
                    ),
                    _buildStoreCard(
                      emoji: '🛡️',
                      title: Strings.freezePackTitle,
                      subtitle: Strings.freezePackDesc,
                      priceText: '🪙 ${MonetizationService.streakFreezeCostCoins}',
                      accent: Colors.teal.shade600,
                      owned: false,
                      actionLabel: Strings.exchangeNow,
                      theme: theme,
                      onBuy: _buyStreakFreeze,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(String text, ThemeColors theme) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: theme.textColor,
      ),
    );
  }

  Widget _walletItem(String emoji, String value, String label, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(emoji, style: const TextStyle(fontSize: 22)),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11, color: color.withValues(alpha: 0.78)),
        ),
      ],
    );
  }

  Widget _buildStoreCard({
    required String emoji,
    required String title,
    required String subtitle,
    required String priceText,
    required Color accent,
    required bool owned,
    required ThemeColors theme,
    required VoidCallback onBuy,
    String? actionLabel,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: LiquidGlassSurface.decoration(
        context,
        theme,
        borderRadius: 20,
        borderColor: accent.withValues(alpha: owned ? 0.28 : 0.52),
        borderWidth: 1.5,
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(emoji, style: const TextStyle(fontSize: 26)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.bold,
                    color: theme.textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: theme.textColor.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: owned ? Colors.grey.shade400 : accent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: owned ? null : onBuy,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  priceText,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
                if (!owned && actionLabel != null)
                  Text(actionLabel, style: const TextStyle(fontSize: 10)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SimulatedRewardedAdDialog extends StatefulWidget {
  final ThemeColors theme;
  const _SimulatedRewardedAdDialog({required this.theme});

  @override
  State<_SimulatedRewardedAdDialog> createState() =>
      _SimulatedRewardedAdDialogState();
}

class _SimulatedRewardedAdDialogState
    extends State<_SimulatedRewardedAdDialog> {
  int _secondsLeft = 3;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        t.cancel();
        Navigator.pop(context, true);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: widget.theme.cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          const Text('🎬', style: TextStyle(fontSize: 24)),
          const SizedBox(width: 8),
          Expanded(child: Text(Strings.adWatchingTitle)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            Strings.adWatchingDesc,
            style: TextStyle(
              fontSize: 13,
              color: widget.theme.textColor.withValues(alpha: 0.78),
            ),
          ),
          const SizedBox(height: 18),
          CircleAvatar(
            radius: 28,
            backgroundColor: Colors.green.shade600,
            child: Text(
              '$_secondsLeft',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
