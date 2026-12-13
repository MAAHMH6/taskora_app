import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// Google Play Billing (with Google Pay) & Apple IAP bridge.
class BillingService {
  static const String proProductId = 'taskora_pro_monthly';

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;
  ProductDetails? proProduct;
  bool available = false;
  bool busy = false;

  Future<void> init({required Future<void> Function() onProUnlocked, required void Function(String msg, String tone) onMessage}) async {
    try {
      available = await _iap.isAvailable();
      if (!available) return;

      _sub ??= _iap.purchaseStream.listen((purchases) async {
        for (final p in purchases) {
          if (p.status == PurchaseStatus.pending) {
            busy = true;
          } else {
            busy = false;
            if (p.status == PurchaseStatus.error) {
              onMessage(p.error?.message ?? 'Purchase failed', 'er');
            } else if (p.status == PurchaseStatus.purchased || p.status == PurchaseStatus.restored) {
              await onProUnlocked();
              onMessage('Taskora Pro activated!', 'ok');
            }
            if (p.pendingCompletePurchase) {
              await _iap.completePurchase(p);
            }
          }
        }
      });

      final res = await _iap.queryProductDetails({proProductId});
      proProduct = res.productDetails.where((d) => d.id == proProductId).firstOrNull;
    } catch (e) {
      debugPrint('BillingService init skipped: $e');
    }
  }

  Future<String?> buyPro() async {
    if (!available) {
      return 'Google Play Billing is unavailable on this device or sideloaded build. Upload app-release.aab to Play Console Internal Testing to test Google Pay checkout.';
    }
    if (proProduct == null) {
      final res = await _iap.queryProductDetails({proProductId});
      proProduct = res.productDetails.where((d) => d.id == proProductId).firstOrNull;
    }
    if (proProduct == null) {
      return 'Product "$proProductId" not found in Play Console yet. Create it under Monetize → Products → Subscriptions.';
    }
    final param = PurchaseParam(productDetails: proProduct!);
    await _iap.buyNonConsumable(purchaseParam: param);
    return null;
  }

  Future<void> restore() async {
    if (!available) return;
    await _iap.restorePurchases();
  }

  void dispose() {
    _sub?.cancel();
  }
}
