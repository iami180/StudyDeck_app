enum CardConfidence { high, low }

class ExtractedCard {
  const ExtractedCard({
    required this.front,
    required this.back,
    this.confidence = CardConfidence.low,
  });

  final String front;
  final String back;
  final CardConfidence confidence;
}

/// Heuristic Q/A extraction from OCR note text — no cloud API.
class NoteCardExtractor {
  static final _bullet = RegExp(r'^[\s]*[-•*●]\s+');
  static final _numbered = RegExp(r'^[\s]*\d+[\.\)]\s+');
  static final _colonPair = RegExp(r'^(.{2,80}?)\s*:\s*(.+)$');
  static final _dashPair = RegExp(r'^(.{2,60}?)\s+[-–—]\s+(.+)$');
  static final _question = RegExp(r'^(.*\?)\s*(.*)$');

  static List<ExtractedCard> extract(String rawText) {
    final lines = rawText
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.length >= 2)
        .toList();

    if (lines.isEmpty) return [];

    final cards = <ExtractedCard>[];
    final seen = <String>{};

    void add(String front, String back, CardConfidence conf) {
      final f = front.trim();
      final b = back.trim();
      if (f.isEmpty || b.isEmpty || f.length > 500 || b.length > 800) return;
      final key = '${f.toLowerCase()}|${b.toLowerCase()}';
      if (seen.contains(key)) return;
      seen.add(key);
      cards.add(ExtractedCard(front: f, back: b, confidence: conf));
    }

    for (final line in lines) {
      final colon = _colonPair.firstMatch(line);
      if (colon != null) {
        add(colon.group(1)!, colon.group(2)!, CardConfidence.high);
        continue;
      }

      final dash = _dashPair.firstMatch(line);
      if (dash != null) {
        add(dash.group(1)!, dash.group(2)!, CardConfidence.high);
        continue;
      }

      if (line.endsWith('?')) {
        add(line, 'Answer from your notes', CardConfidence.low);
        continue;
      }

      final qMatch = _question.firstMatch(line);
      if (qMatch != null && qMatch.group(2)!.trim().isNotEmpty) {
        add(qMatch.group(1)!, qMatch.group(2)!, CardConfidence.high);
      }
    }

    // Bullet / numbered blocks: title line + following lines = back
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (!_bullet.hasMatch(line) && !_numbered.hasMatch(line)) continue;

      final title = line.replaceFirst(_bullet, '').replaceFirst(_numbered, '').trim();
      if (title.isEmpty) continue;

      final body = <String>[];
      for (var j = i + 1; j < lines.length; j++) {
        final next = lines[j];
        if (_bullet.hasMatch(next) ||
            _numbered.hasMatch(next) ||
            _colonPair.hasMatch(next)) {
          break;
        }
        body.add(next);
      }
      if (body.isNotEmpty) {
        add(title, body.join('\n'), CardConfidence.low);
      }
    }

    // Definition patterns: "X is Y", "X means Y"
    final isPattern = RegExp(
      r'^(.{2,50}?)\s+(is|are|means|refers to)\s+(.+)$',
      caseSensitive: false,
    );
    for (final line in lines) {
      final m = isPattern.firstMatch(line);
      if (m != null) {
        add('What is ${m.group(1)!.trim()}?', m.group(3)!.trim(), CardConfidence.low);
      }
    }

    // Fallback: pairs of consecutive lines only when nothing else matched
    if (cards.isEmpty) {
      for (var i = 0; i < lines.length - 1; i += 2) {
        add(lines[i], lines[i + 1], CardConfidence.low);
      }
    }

    return cards.take(30).toList();
  }
}
