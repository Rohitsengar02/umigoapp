import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../data/demo_data.dart';
import '../state/app_state.dart';

/// Coins are digital goods, so both stores require their own billing
/// (App Store 3.1.1, Play Payments policy). Each coin pack is a consumable
/// product with id `umigo.coins.<coins>` that must be created in App Store
/// Connect and Play Console (see store/iap-products.md).
///
/// Purchases are credited on the phone and then completed (acknowledged), so
/// Play never auto-refunds them. TODO(backend): send `verificationData` to the
/// NestJS server, verify with Apple / Google there, and credit coins server-side.
class CoinStore extends ChangeNotifier {
  CoinStore._();
  static final CoinStore I = CoinStore._();

  static String productId(CoinPack p) => 'umigo.coins.${p.coins}';

  /// Billing only exists in the iOS and Android apps; the web preview uses demo top-ups.
  static bool get supported => !kIsWeb && (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.android);

  bool available = false;
  bool loading = false;
  String? error;
  final Map<String, ProductDetails> products = {};
  StreamSubscription<List<PurchaseDetails>>? _sub;

  /// Last pack credited, for the "+N coins" message.
  final lastCredited = ValueNotifier<int?>(null);

  /// Call once at app start so purchases that finished while the app was closed are credited.
  Future<void> init() async {
    if (!supported || _sub != null) return;
    _sub = InAppPurchase.instance.purchaseStream.listen(_onPurchases, onError: (Object e) {
      error = 'Purchase failed. Please try again.';
      notifyListeners();
    });
    await load();
  }

  Future<void> load() async {
    if (!supported) return;
    loading = true;
    notifyListeners();
    try {
      available = await InAppPurchase.instance.isAvailable();
      if (available) {
        final r = await InAppPurchase.instance.queryProductDetails({for (final p in coinPacks) productId(p)});
        for (final d in r.productDetails) {
          products[d.id] = d;
        }
        error = r.productDetails.isEmpty ? 'Coin packs are not available right now.' : null;
      } else {
        error = 'The store is not available on this device.';
      }
    } catch (_) {
      error = 'Could not reach the store.';
    }
    loading = false;
    notifyListeners();
  }

  /// Price as the store shows it (local currency and tax), or null until loaded.
  String? priceOf(CoinPack p) => products[productId(p)]?.price;

  Future<void> buy(CoinPack p) async {
    final d = products[productId(p)];
    if (d == null) return;
    error = null;
    notifyListeners();
    await InAppPurchase.instance.buyConsumable(purchaseParam: PurchaseParam(productDetails: d, applicationUserName: AppState.I.userId));
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final pd in list) {
      if (pd.status == PurchaseStatus.purchased || pd.status == PurchaseStatus.restored) {
        final pack = coinPacks.where((p) => productId(p) == pd.productID).firstOrNull;
        if (pack != null) {
          final amount = pack.coins + pack.bonus;
          AppState.I.addPurchasedCoins(amount, pd.productID);
          lastCredited.value = amount;
        }
      } else if (pd.status == PurchaseStatus.error) {
        error = 'Purchase failed. You were not charged.';
      }
      // pending: Play is waiting on the payment (cash, UPI collect); it arrives here again later.
      if (pd.pendingCompletePurchase) await InAppPurchase.instance.completePurchase(pd);
    }
    notifyListeners();
  }
}
