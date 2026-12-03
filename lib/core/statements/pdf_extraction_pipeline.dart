import '../mpesa/pdf_layout_geometry.dart';
import 'profile_models.dart';

enum PdfPageKind { digitalText, imageOnly }

class PdfPageInput {
  const PdfPageInput({
    required this.number,
    required this.text,
    required this.words,
  });
  final int number;
  final String text;
  final List<StatementWord> words;
  PdfPageKind get kind => text.trim().isEmpty || words.isEmpty
      ? PdfPageKind.imageOnly
      : PdfPageKind.digitalText;
}

class PdfExtractionLog {
  const PdfExtractionLog({
    required this.sourceId,
    required this.page,
    required this.strategy,
    this.fallback = false,
  });
  final String sourceId;
  final int page;
  final PdfTableStrategy strategy;
  final bool fallback;
}

class ColumnMappingTemplate {
  const ColumnMappingTemplate({required this.sourceId, required this.columns});
  final String sourceId;
  final Map<String, int> columns;
}

class StrategyResult {
  const StrategyResult({
    required this.rows,
    required this.strategy,
    required this.reconciles,
    required this.confidence,
  });
  final List<List<String>> rows;
  final PdfTableStrategy strategy;
  final bool reconciles;
  final double confidence;
  bool get usable => rows.isNotEmpty && rows.first.length >= 3;
}

class PdfExtractionResult {
  const PdfExtractionResult({
    required this.rows,
    required this.logs,
    required this.warnings,
    this.mappingRequired = false,
  });
  final List<List<String>> rows;
  final List<PdfExtractionLog> logs;
  final List<ProfileWarning> warnings;
  final bool mappingRequired;
}

/// Source-selected extraction orchestration. It never guesses a provider.
class PdfExtractionPipeline {
  const PdfExtractionPipeline({this.onLog});
  final void Function(PdfExtractionLog log)? onLog;

  PdfExtractionResult extract({
    required StatementProfile profile,
    required List<PdfPageInput> pages,
  }) {
    final warnings = <ProfileWarning>[];
    final logs = <PdfExtractionLog>[];
    if (pages.isNotEmpty && !profile.matchesFingerprint(pages.first.text)) {
      warnings.add(
        ProfileWarning(
          "This doesn't look like a ${profile.label} statement. Continue anyway?",
        ),
      );
    }
    final allRows = <List<String>>[];
    var mappingRequired = false;
    for (final page in pages) {
      if (page.kind == PdfPageKind.imageOnly) {
        throw StateError(
          'Page ${page.number} is image-only. OCR is not enabled; export a digital text PDF or CSV.',
        );
      }
      final order = [
        profile.preferredStrategy,
        ...PdfTableStrategy.values.where((v) => v != profile.preferredStrategy),
      ];
      final candidates = <StrategyResult>[];
      for (var i = 0; i < order.length; i++) {
        final strategy = order[i];
        final result = _run(strategy, page, profile);
        if (result.usable) candidates.add(result);
        if (result.usable && result.reconciles) break;
      }
      if (candidates.isEmpty) {
        mappingRequired = true;
        continue;
      }
      candidates.sort(
        (a, b) => (b.reconciles ? 1 : 0).compareTo(a.reconciles ? 1 : 0) != 0
            ? (b.reconciles ? 1 : 0).compareTo(a.reconciles ? 1 : 0)
            : b.confidence.compareTo(a.confidence),
      );
      final selected = candidates.first;
      final usedFallback = selected.strategy != profile.preferredStrategy;
      final log = PdfExtractionLog(
        sourceId: profile.id,
        page: page.number,
        strategy: selected.strategy,
        fallback: usedFallback,
      );
      logs.add(log);
      onLog?.call(log);
      allRows.addAll(selected.rows);
      if (selected.confidence < .65) mappingRequired = true;
    }
    return PdfExtractionResult(
      rows: allRows,
      logs: logs,
      warnings: warnings,
      mappingRequired: mappingRequired,
    );
  }

  StrategyResult _run(
    PdfTableStrategy strategy,
    PdfPageInput page,
    StatementProfile profile,
  ) {
    final header = _headerWords(page.words, profile);
    if (header.length < 3)
      return StrategyResult(
        rows: const [],
        strategy: strategy,
        reconciles: false,
        confidence: 0,
      );
    final rows = _positionedRows(page.words, header, profile);
    final confidence = rows.isEmpty
        ? 0.0
        : header.length / profile.columns.length.clamp(3, 99).toDouble();
    return StrategyResult(
      rows: rows,
      strategy: strategy,
      reconciles: _reconciles(rows, profile),
      confidence: confidence.clamp(0.0, 1.0).toDouble(),
    );
  }

  List<StatementWord> _headerWords(
    List<StatementWord> words,
    StatementProfile profile,
  ) {
    final keys = profile.columns.values.expand((v) => v).map(_normal).toSet();
    final lines = <int, List<StatementWord>>{};
    for (final word in words) {
      final key = _normal(word.text);
      if (keys.any(
        (candidate) => candidate == key || candidate.contains(key),
      )) {
        final band = (word.top / 4).round();
        (lines[band] ??= []).add(word);
      }
    }
    final best = lines.values.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    return best.isEmpty
        ? const []
        : (best.first..sort((a, b) => a.left.compareTo(b.left)));
  }

  List<List<String>> _positionedRows(
    List<StatementWord> words,
    List<StatementWord> headers,
    StatementProfile profile,
  ) {
    if (headers.length < 3) return const [];
    final boundaries = [
      for (var i = 1; i < headers.length; i++)
        (headers[i - 1].right + headers[i].left) / 2,
    ];
    int col(StatementWord word) => boundaries
        .indexWhere((edge) => word.left < edge)
        .let((v) => v < 0 ? headers.length - 1 : v);
    final body = words
        .where(
          (word) =>
              word.top >
              headers.map((h) => h.bottom).reduce((a, b) => a > b ? a : b),
        )
        .toList();
    final groups = <int, List<StatementWord>>{};
    for (final word in body) (groups[(word.top / 5).round()] ??= []).add(word);
    final rows = <List<String>>[];
    for (final group in groups.values) {
      final cells = List.generate(headers.length, (_) => <String>[]);
      for (final word in group) cells[col(word)].add(word.text);
      final values = cells.map((v) => v.join(' ').trim()).toList();
      if (values.any((v) => v.isNotEmpty) && _looksLikeDate(values.first))
        rows.add(values);
    }
    return rows;
  }

  bool _reconciles(List<List<String>> rows, StatementProfile profile) {
    final balance = profile.columns.keys.toList().indexOf('balance');
    final incoming = profile.columns.keys.toList().indexOf('moneyIn');
    final outgoing = profile.columns.keys.toList().indexOf('moneyOut');
    if (balance < 0 || incoming < 0 || outgoing < 0 || rows.length < 2)
      return false;
    int money(String value) =>
        int.tryParse(
          value.replaceAll(',', '').replaceAll(RegExp(r'[^0-9-]'), ''),
        ) ??
        0;
    for (var i = 1; i < rows.length; i++) {
      if (balance >= rows[i - 1].length || balance >= rows[i].length)
        return false;
      final expected =
          money(rows[i - 1][balance]) +
          money(rows[i][incoming]) -
          money(rows[i][outgoing]);
      if ((expected - money(rows[i][balance])).abs() > 1) return false;
    }
    return true;
  }

  static bool _looksLikeDate(String value) =>
      RegExp(r'\d{1,4}[-/]\w{1,3}[-/]\d{2,4}|\d{1,2}\s+[A-Za-z]{3}\s+\d{2,4}')
          .hasMatch(value);
  static String _normal(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
}

extension on int {
  T let<T>(T Function(int value) callback) => callback(this);
}
