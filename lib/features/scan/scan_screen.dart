import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../core/constants.dart';
import '../../core/note_card_extractor.dart';
import '../../core/paywall_helper.dart';
import 'confirm_cards_screen.dart';
import 'scan_target_dialog.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _picker = ImagePicker();
  bool _processing = false;

  Future<ScanTargetResult?> _chooseTarget() async {
    final state = context.read<AppState>();
    final decks = await state.decks.allSortedByCreated();
    return showScanTargetDialog(context, decks: decks);
  }

  Future<void> _pick(ImageSource source) async {
    final state = context.read<AppState>();
    final target = await _chooseTarget();
    if (target == null || !mounted) return;

    if (!target.isExisting) {
      final deckCount = await state.decks.count();
      if (!state.prefs.canCreateDeck(deckCount)) {
        await openPaywall(
          context,
          reason:
              'Free plan allows ${AppConstants.freeMaxDecks} decks. Unlock unlimited decks with Premium.',
        );
        return;
      }
    }

    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 2048,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    setState(() => _processing = true);
    try {
      final savedPath = await state.images.saveReceiptImage(File(picked.path));
      final text = await state.ocr.recognizeFromFile(
        await state.images.fullPath(savedPath),
      );
      final extracted = NoteCardExtractor.extract(text);
      if (!mounted) return;
      if (extracted.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No cards detected. Try a clearer photo or add manually.'),
          ),
        );
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ConfirmCardsScreen(
            imageRelativePath: savedPath,
            extracted: extracted,
            existingDeckId: target.deckId,
            existingDeckName: target.deckName,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Scan failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<AppState>().prefs;
    final remaining = prefs.cardsRemainingThisMonth();

    return Scaffold(
      appBar: AppBar(title: const Text('Scan notes')),
      body: _processing
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Reading notes on your device…'),
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'On-device OCR',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            prefs.isPremium
                                ? 'Premium: unlimited decks and cards'
                                : '$remaining new cards left this month · max ${AppConstants.freeMaxDecks} decks',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: () => _pick(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Take photo'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => _pick(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Choose from gallery'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
    );
  }
}
