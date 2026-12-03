import 'profile_models.dart';

/// Profile loading is deliberately injectable so pure Dart tests never touch
/// Flutter assets and adding a provider remains a JSON-only change.
class StatementProfileLoader {
  const StatementProfileLoader(this.readAsset);
  final Future<String?> Function(String path) readAsset;

  Future<StatementProfile> load(String id) async {
    final source =
        await readAsset('assets/statement_profiles/$id.json') ??
        await readAsset('assets/statement_profiles/generic.json');
    if (source == null) return _generic;
    return StatementProfile.fromJson(source);
  }

  static const _generic = StatementProfile(
    id: 'generic',
    label: 'Generic financial statement',
    preferredStrategy: PdfTableStrategy.positioned,
    fingerprints: [],
    columns: {},
    dateFormats: ['yyyy-MM-dd', 'dd/MM/yyyy'],
    amountFormats: ['#,##0.00'],
    keywords: [],
  );
}
