import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/billing_service.dart';
import '../../core/constants.dart';

class PaywallScreen extends StatelessWidget {
  const PaywallScreen({super.key, this.reason});

  final String? reason;

  @override
  Widget build(BuildContext context) {
    final billing = context.watch<BillingService>();
    final price = billing.premiumProduct?.price ?? '\$4.99';

    return Scaffold(
      appBar: AppBar(title: const Text('StudyDeck Premium')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (reason != null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(reason!, style: Theme.of(context).textTheme.bodyMedium),
                ),
              ),
              const SizedBox(height: 16),
            ],
            Icon(
              Icons.workspace_premium,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'One-time purchase',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Text(
              'Included free',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 8),
            const _FreeBenefit(text: 'Unlimited SRS study & cram mode'),
            const _FreeBenefit(text: 'Daily reminder, JSON & Anki export'),
            const _FreeBenefit(text: 'Scan to new or existing decks'),
            const SizedBox(height: 16),
            Text(
              'Premium unlocks',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            const _Benefit(text: 'Unlimited decks and new cards per month'),
            const _Benefit(text: 'Anki CSV import (no monthly card cap)'),
            const _Benefit(text: 'Export all decks — full JSON backup'),
            const _Benefit(text: 'Exam date per deck · priority on Today'),
            const _Benefit(text: 'Full offline — no account'),
            const Spacer(),
            if (billing.error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  billing.error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                  textAlign: TextAlign.center,
                ),
              ),
            FilledButton(
              onPressed: billing.isLoading ? null : () => billing.buyPremium(),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: billing.isLoading
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text('Unlock for $price'),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: billing.isLoading ? null : () => billing.restorePurchases(),
              child: const Text('Restore purchases'),
            ),
            Text(
              'Product ID: ${AppConstants.premiumProductId}',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
            ),
          ],
        ),
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(Icons.check_circle, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyLarge)),
        ],
      ),
    );
  }
}

class _FreeBenefit extends StatelessWidget {
  const _FreeBenefit({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(Icons.check, size: 20, color: Colors.grey.shade600),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
