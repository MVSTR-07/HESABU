import 'dart:convert';

enum PdfTableStrategy { ruled, positioned }

class StatementProfile {
  const StatementProfile({
    required this.id,
    required this.label,
    required this.preferredStrategy,
    required this.fingerprints,
    required this.columns,
    required this.dateFormats,
    required this.amountFormats,
    required this.keywords,
  });

  factory StatementProfile.fromJson(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    final rawColumns = json['columns'] as Map<String, dynamic>? ?? const {};
    return StatementProfile(
      id: json['id'] as String,
      label: json['label'] as String,
      preferredStrategy: PdfTableStrategy.values.byName(
        json['preferredStrategy'] as String? ?? 'positioned',
      ),
      fingerprints: _strings(json['fingerprints']),
      columns: {
        for (final entry in rawColumns.entries)
          entry.key: _strings(entry.value),
      },
      dateFormats: _strings(json['dateFormats']),
      amountFormats: _strings(json['amountFormats']),
      keywords: _strings(json['keywords']),
    );
  }

  final String id;
  final String label;
  final PdfTableStrategy preferredStrategy;
  final List<String> fingerprints;
  final Map<String, List<String>> columns;
  final List<String> dateFormats;
  final List<String> amountFormats;
  final List<String> keywords;

  bool matchesFingerprint(String firstPageText) {
    if (fingerprints.isEmpty) return true;
    final text = firstPageText.toLowerCase();
    return fingerprints.any((word) => text.contains(word.toLowerCase()));
  }

  static List<String> _strings(Object? value) => value is List
      ? value.whereType<String>().toList(growable: false)
      : const [];
}

class ProfileWarning {
  const ProfileWarning(this.message);
  final String message;
}
