import 'package:english_connect/core/utils/wordle_logic.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Product catalog identifiers matching App Store Connect & Google Play Console SKUs.
class StoreProductIds {
  static const String removeAds = 'english_connect_remove_ads';
  static const String proMonthly = 'english_connect_pro_monthly';
  static const String proLifetime = 'english_connect_pro_lifetime';
  static const String coinsPack500 = 'english_connect_coins_500';
  static const String coinsPack1500 = 'english_connect_coins_1500';
}

/// Abstract adapter for integrating real AdMob / Unity Ads SDKs later without
/// changing UI or gameplay code.
abstract class AdNetworkAdapter {
  Future<bool> showRewardedAd({required String placementId});
}

/// Default sandbox/demo ad adapter used on Web and before AdMob SDK keys are added.
class DemoAdNetworkAdapter implements AdNetworkAdapter {
  @override
  Future<bool> showRewardedAd({required String placementId}) async {
    return true;
  }
}

/// Abstract adapter for integrating `in_app_purchase` (App Store / Google Play Billing)
/// or RevenueCat in production releases.
abstract class BillingAdapter {
  Future<bool> purchaseProduct(String productId);
  Future<Set<String>> restorePurchases();
}

class DemoBillingAdapter implements BillingAdapter {
  @override
  Future<bool> purchaseProduct(String productId) async => true;

  @override
  Future<Set<String>> restorePurchases() async => const {};
}

/// Manages in-game economy (Coins, Hint Tokens, Streak Freezes), Ads state,
/// and IAP entitlements (Remove Ads, VIP PRO) with clean adapter hooks for Store release.
class MonetizationService extends ChangeNotifier {
  static final MonetizationService instance = MonetizationService._internal();
  MonetizationService._internal();

  static const String _coinsKey = 'econ_coins';
  static const String _hintsKey = 'econ_hint_tokens';
  static const String _freezesKey = 'econ_streak_freezes';
  static const String _adsRemovedKey = 'iap_ads_removed';
  static const String _isProKey = 'iap_is_pro';
  static const String _rewardedAdDateKey = 'ad_rewarded_date';
  static const String _rewardedAdCountKey = 'ad_rewarded_count';

  static const int maxDailyRewardedAds = 5;
  static const int rewardedAdCoins = 50;
  static const int hintPackCostCoins = 60;
  static const int streakFreezeCostCoins = 100;

  /// Flip to `true` once a real AdMob / Unity Ads SDK adapter is configured.
  /// When `false`, all banner placeholders, rewarded-ad buttons, and Remove Ads
  /// cards stay hidden so players see a clean ad-free UI.
  static const bool defaultAdsEnabled = false;

  AdNetworkAdapter adAdapter = DemoAdNetworkAdapter();
  BillingAdapter billingAdapter = DemoBillingAdapter();

  bool _adsEnabled = defaultAdsEnabled;
  int _coins = 120; // Starter welcome gift
  int _hintTokens = 3;
  int _streakFreezes = 1;
  bool _adsRemoved = false;
  bool _isPro = false;
  String _rewardedAdDate = '';
  int _rewardedAdCountToday = 0;

  bool get adsEnabled => _adsEnabled;
  int get coins => _coins;
  int get hintTokens => _hintTokens;
  int get streakFreezes => _streakFreezes;
  bool get isPro => _isPro;
  bool get adsRemoved => _adsRemoved || _isPro;
  bool get shouldShowAds => _adsEnabled && !adsRemoved;
  double get proXpBonusMultiplier => _isPro ? 1.5 : 1.0;

  void setAdsEnabled(bool value) {
    if (_adsEnabled == value) return;
    _adsEnabled = value;
    notifyListeners();
  }

  int get remainingRewardedAdsToday {
    final today = formatDateKey(DateTime.now());
    if (_rewardedAdDate != today) return maxDailyRewardedAds;
    return (maxDailyRewardedAds - _rewardedAdCountToday).clamp(
      0,
      maxDailyRewardedAds,
    );
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _coins = prefs.getInt(_coinsKey) ?? 120;
      _hintTokens = prefs.getInt(_hintsKey) ?? 3;
      _streakFreezes = prefs.getInt(_freezesKey) ?? 1;
      _adsRemoved = prefs.getBool(_adsRemovedKey) ?? false;
      _isPro = prefs.getBool(_isProKey) ?? false;
      _rewardedAdDate = prefs.getString(_rewardedAdDateKey) ?? '';
      _rewardedAdCountToday = prefs.getInt(_rewardedAdCountKey) ?? 0;
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to load monetization state: $e');
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await Future.wait([
        prefs.setInt(_coinsKey, _coins),
        prefs.setInt(_hintsKey, _hintTokens),
        prefs.setInt(_freezesKey, _streakFreezes),
        prefs.setBool(_adsRemovedKey, _adsRemoved),
        prefs.setBool(_isProKey, _isPro),
        prefs.setString(_rewardedAdDateKey, _rewardedAdDate),
        prefs.setInt(_rewardedAdCountKey, _rewardedAdCountToday),
      ]);
    } catch (e) {
      debugPrint('Failed to persist monetization state: $e');
    }
  }

  Future<void> addCoins(int amount) async {
    if (amount <= 0) return;
    _coins += amount;
    notifyListeners();
    await _persist();
  }

  Future<bool> spendCoins(int amount) async {
    if (amount <= 0 || _coins < amount) return false;
    _coins -= amount;
    notifyListeners();
    await _persist();
    return true;
  }

  Future<bool> consumeHintToken() async {
    if (_isPro) return true; // VIP PRO has unlimited hints
    if (_hintTokens <= 0) return false;
    _hintTokens--;
    notifyListeners();
    await _persist();
    return true;
  }

  Future<bool> buyHintPackWithCoins() async {
    if (!await spendCoins(hintPackCostCoins)) return false;
    _hintTokens += 3;
    notifyListeners();
    await _persist();
    return true;
  }

  Future<bool> buyStreakFreezeWithCoins() async {
    if (!await spendCoins(streakFreezeCostCoins)) return false;
    _streakFreezes += 1;
    notifyListeners();
    await _persist();
    return true;
  }

  Future<bool> consumeStreakFreeze() async {
    if (_streakFreezes <= 0) return false;
    _streakFreezes -= 1;
    notifyListeners();
    await _persist();
    return true;
  }

  /// Watches a rewarded ad (with daily anti-abuse cap) and grants coins.
  Future<bool> claimRewardedAdCoins() async {
    if (remainingRewardedAdsToday <= 0) return false;
    final rewarded = await adAdapter.showRewardedAd(
      placementId: 'shop_free_coins',
    );
    if (!rewarded) return false;

    final today = formatDateKey(DateTime.now());
    if (_rewardedAdDate != today) {
      _rewardedAdDate = today;
      _rewardedAdCountToday = 0;
    }
    _rewardedAdCountToday++;
    _coins += rewardedAdCoins;
    notifyListeners();
    await _persist();
    return true;
  }

  /// Executes an IAP purchase through [billingAdapter] and unlocks entitlements.
  Future<bool> purchaseProduct(String productId) async {
    final success = await billingAdapter.purchaseProduct(productId);
    if (!success) return false;

    switch (productId) {
      case StoreProductIds.removeAds:
        _adsRemoved = true;
        break;
      case StoreProductIds.proMonthly:
      case StoreProductIds.proLifetime:
        _isPro = true;
        _adsRemoved = true;
        _coins += 300;
        _hintTokens += 10;
        break;
      case StoreProductIds.coinsPack500:
        _coins += 500;
        break;
      case StoreProductIds.coinsPack1500:
        _coins += 1500;
        break;
      default:
        return false;
    }
    notifyListeners();
    await _persist();
    return true;
  }

  @visibleForTesting
  Future<void> resetForTest({bool adsEnabled = defaultAdsEnabled}) async {
    _adsEnabled = adsEnabled;
    _coins = 120;
    _hintTokens = 3;
    _streakFreezes = 1;
    _adsRemoved = false;
    _isPro = false;
    _rewardedAdDate = '';
    _rewardedAdCountToday = 0;
    notifyListeners();
    await _persist();
  }
}
