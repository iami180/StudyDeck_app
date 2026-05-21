import 'package:flutter/material.dart';

import '../features/premium/paywall_screen.dart';

Future<void> openPaywall(BuildContext context, {String? reason}) {
  return Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => PaywallScreen(reason: reason),
    ),
  );
}

void showLimitSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      action: SnackBarAction(
        label: 'Upgrade',
        onPressed: () => openPaywall(context, reason: message),
      ),
    ),
  );
}
