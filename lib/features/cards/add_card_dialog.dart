import 'package:flutter/material.dart';

class AddCardResult {
  const AddCardResult({required this.front, required this.back});
  final String front;
  final String back;
}

Future<AddCardResult?> showAddCardDialog(BuildContext context) {
  final frontCtrl = TextEditingController();
  final backCtrl = TextEditingController();

  return showDialog<AddCardResult>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Add card'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: frontCtrl,
            decoration: const InputDecoration(
              labelText: 'Front (question)',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
            autofocus: true,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: backCtrl,
            decoration: const InputDecoration(
              labelText: 'Back (answer)',
              border: OutlineInputBorder(),
            ),
            maxLines: 3,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final front = frontCtrl.text.trim();
            final back = backCtrl.text.trim();
            if (front.isEmpty || back.isEmpty) return;
            Navigator.pop(ctx, AddCardResult(front: front, back: back));
          },
          child: const Text('Add'),
        ),
      ],
    ),
  ).whenComplete(() {
    frontCtrl.dispose();
    backCtrl.dispose();
  });
}
