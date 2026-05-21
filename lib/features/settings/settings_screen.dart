import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../core/anki_io.dart';
import '../../core/billing_service.dart';
import '../../core/constants.dart';
import '../../core/export_service.dart';
import '../../core/paywall_helper.dart';
import '../premium/paywall_screen.dart';
import '../scan/confirm_cards_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Future<int?> _pickDeckId(AppState state) async {
    final decks = await state.decks.allSortedByCreated();
    if (decks.isEmpty || !mounted) return null;
    return showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Choose deck'),
        children: [
          for (final d in decks)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, d.id),
              child: Text(d.name),
            ),
        ],
      ),
    );
  }

  Future<void> _importAnki() async {
    final state = context.read<AppState>();
    if (!state.prefs.isPremium) {
      await openPaywall(
        context,
        reason: 'Anki CSV import is a Premium feature.',
      );
      return;
    }

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'txt'],
    );
    if (result == null || result.files.single.path == null || !mounted) return;

    final content = await File(result.files.single.path!).readAsString();
    final extracted = AnkiIo.parseCsv(content);
    if (extracted.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No cards found in file')),
      );
      return;
    }

    final deckCount = await state.decks.count();
    if (!state.prefs.canCreateDeck(deckCount)) {
      await openPaywall(
        context,
        reason: 'Free plan allows ${AppConstants.freeMaxDecks} decks.',
      );
      return;
    }

    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ConfirmCardsScreen(
          extracted: extracted,
          importDeckName: 'Imported deck',
          skipMonthlyLimit: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final prefs = state.prefs;
    final billing = context.watch<BillingService>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            leading: Icon(
              prefs.isPremium ? Icons.workspace_premium : Icons.lock_outline,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: Text(prefs.isPremium ? 'Premium active' : 'Upgrade to Premium'),
            subtitle: Text(
              prefs.isPremium
                  ? 'Unlimited · Anki import · full backup · exam dates'
                  : '${prefs.cardsRemainingThisMonth()} cards left · max ${AppConstants.freeMaxDecks} decks',
            ),
            onTap: prefs.isPremium
                ? null
                : () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const PaywallScreen()),
                    ),
          ),
          const Divider(),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined),
            title: const Text('Daily study reminder'),
            subtitle: Text(
              prefs.reminderEnabled
                  ? 'Notify at ${prefs.reminderHour.toString().padLeft(2, '0')}:${prefs.reminderMinute.toString().padLeft(2, '0')}'
                  : 'Optional local notification',
            ),
            value: prefs.reminderEnabled,
            onChanged: (v) async {
              await prefs.setReminder(
                enabled: v,
                hour: prefs.reminderHour,
                minute: prefs.reminderMinute,
              );
              await state.notifications.updateFromPrefs();
              if (mounted) setState(() {});
            },
          ),
          ListTile(
            title: const Text('Reminder time'),
            trailing: Text(
              '${prefs.reminderHour.toString().padLeft(2, '0')}:${prefs.reminderMinute.toString().padLeft(2, '0')}',
            ),
            onTap: () async {
              final time = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(
                  hour: prefs.reminderHour,
                  minute: prefs.reminderMinute,
                ),
              );
              if (time != null) {
                await prefs.setReminder(
                  enabled: prefs.reminderEnabled,
                  hour: time.hour,
                  minute: time.minute,
                );
                await state.notifications.updateFromPrefs();
                setState(() {});
              }
            },
          ),
          const Divider(),
          ListTile(
            title: const Text('Import Anki CSV'),
            subtitle: const Text('Premium · unlimited import, no monthly cap'),
            trailing: const Icon(Icons.download),
            onTap: _importAnki,
          ),
          ListTile(
            title: const Text('Export deck (Anki CSV)'),
            subtitle: const Text('Free · front,back columns'),
            trailing: const Icon(Icons.upload),
            onTap: () async {
              final picked = await _pickDeckId(state);
              if (picked == null || !context.mounted) return;
              final deck = await state.decks.getById(picked);
              final cards = await state.cards.forDeck(picked);
              if (deck == null) return;
              final file = await AnkiIo.writeAnkiCsv(
                cards: cards
                    .map((c) => (front: c.front, back: c.back))
                    .toList(),
              );
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Anki CSV: ${file.path}')),
              );
            },
          ),
          ListTile(
            title: const Text('Export deck (JSON)'),
            subtitle: const Text('Free · single deck backup'),
            trailing: const Icon(Icons.data_object),
            onTap: () async {
              final picked = await _pickDeckId(state);
              if (picked == null || !context.mounted) return;
              final deck = await state.decks.getById(picked);
              final cards = await state.cards.forDeck(picked);
              if (deck == null) return;
              final file = await ExportService().exportDeckJson(deck, cards);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('JSON: ${file.path}')),
              );
            },
          ),
          ListTile(
            title: const Text('Export all decks (JSON)'),
            subtitle: const Text('Premium · full backup'),
            trailing: const Icon(Icons.backup_outlined),
            onTap: () async {
              if (!prefs.isPremium) {
                await openPaywall(
                  context,
                  reason: 'Full backup export is a Premium feature.',
                );
                return;
              }
              final decks = await state.decks.allSortedByCreated();
              final cards = await state.cards.all();
              if (decks.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('No decks to export')),
                );
                return;
              }
              final file =
                  await ExportService().exportAllDecksJson(decks, cards);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Full backup: ${file.path}')),
              );
            },
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              AppConstants.studyDisclaimer,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          if (!prefs.isPremium && billing.isAvailable)
            ListTile(
              title: const Text('Restore purchases'),
              onTap: () => billing.restorePurchases(),
            ),
          ListTile(
            title: const Text('Delete all data'),
            titleTextStyle: TextStyle(color: Theme.of(context).colorScheme.error),
            onTap: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete all decks and cards?'),
                  content: const Text('This cannot be undone.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
              if (ok == true) {
                await state.notifications.cancelReminder();
                await state.cards.deleteAll();
                await state.decks.deleteAll();
                await state.prefs.resetStudyProgress();
                await state.prefs.resetOnboarding();
                await state.refresh();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('All data deleted. Restart app for onboarding.'),
                    ),
                  );
                }
              }
            },
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              '${AppConstants.appName} v1.0.0\nOffline flashcards · spaced repetition',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
