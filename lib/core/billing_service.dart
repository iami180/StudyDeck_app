import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'constants.dart';
import 'preferences_service.dart';

class BillingService extends ChangeNotifier {
  BillingService(this._prefs, {this.onPremiumUnlocked});

  final PreferencesService _prefs;
  final Future<void> Function()? onPremiumUnlocked;
  final InAppPurchase _iap = InAppPurchase.instance;

  StreamSubscription<List<PurchaseDetails>>? _sub;
  ProductDetails? _premiumProduct;
  bool _available = false;
  bool _loading = false;
  String? _error;

  bool get isAvailable => _available;
  bool get isLoading => _loading;
  String? get error => _error;
  bool get isPremium => _prefs.isPremium;
  ProductDetails? get premiumProduct => _premiumProduct;

  Future<void> initialize() async {
    _available = await _iap.isAvailable();
    if (!_available) {
      notifyListeners();
      return;
    }

    _sub = _iap.purchaseStream.listen(
      _onPurchases,
      onError: (e) {
        _error = e.toString();
        notifyListeners();
      },
    );

    await _loadProducts();
    notifyListeners();
  }

  Future<void> _loadProducts() async {
    _loading = true;
    notifyListeners();
    final response = await _iap.queryProductDetails(
      {AppConstants.premiumProductId},
    );
    if (response.error != null) {
      _error = response.error!.message;
    } else if (response.productDetails.isNotEmpty) {
      _premiumProduct = response.productDetails.first;
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> buyPremium() async {
    if (_premiumProduct == null) {
      _error = 'Premium product not available. Configure Play Console.';
      notifyListeners();
      return;
    }
    final param = PurchaseParam(productDetails: _premiumProduct!);
    await _iap.buyNonConsumable(purchaseParam: param);
  }

  Future<void> restorePurchases() async {
    await _iap.restorePurchases();
  }

  void _onPurchases(List<PurchaseDetails> purchases) {
    for (final purchase in purchases) {
      if (purchase.productID == AppConstants.premiumProductId) {
        switch (purchase.status) {
          case PurchaseStatus.purchased:
          case PurchaseStatus.restored:
            _prefs.setPremium(true);
            onPremiumUnlocked?.call();
            _complete(purchase);
            break;
          case PurchaseStatus.error:
            _error = purchase.error?.message ?? 'Purchase failed';
            _complete(purchase);
            break;
          case PurchaseStatus.canceled:
            _complete(purchase);
            break;
          case PurchaseStatus.pending:
            break;
        }
      } else {
        if (purchase.pendingCompletePurchase) {
          _iap.completePurchase(purchase);
        }
      }
    }
    notifyListeners();
  }

  void _complete(PurchaseDetails purchase) {
    if (purchase.pendingCompletePurchase) {
      _iap.completePurchase(purchase);
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
