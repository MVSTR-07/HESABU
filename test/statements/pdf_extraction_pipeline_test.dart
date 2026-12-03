import 'package:flutter_test/flutter_test.dart';
import 'package:hesabu/core/mpesa/pdf_layout_geometry.dart';
import 'package:hesabu/core/statements/pdf_extraction_pipeline.dart';
import 'package:hesabu/core/statements/profile_models.dart';

StatementProfile _profile({
  PdfTableStrategy strategy = PdfTableStrategy.positioned,
}) => StatementProfile(
  id: 'fixture',
  label: 'Fixture bank',
  preferredStrategy: strategy,
  fingerprints: const ['FIXTURE BANK', 'Date', 'Balance'],
  columns: const {
    'date': ['Date'],
    'details': ['Details'],
    'moneyIn': ['Money In'],
    'moneyOut': ['Money Out'],
    'balance': ['Balance'],
  },
  dateFormats: const ['dd/MM/yyyy'],
  amountFormats: const ['#,##0.00'],
  keywords: const [],
);

List<StatementWord> _pageWords() => const [
  StatementWord('FIXTURE', 0, 35, 0, 10),
  StatementWord('BANK', 40, 70, 0, 10),
  StatementWord('Date', 0, 20, 30, 40),
  StatementWord('Details', 25, 55, 30, 40),
  StatementWord('Money', 60, 85, 30, 40),
  StatementWord('In', 87, 95, 30, 40),
  StatementWord('Money', 100, 125, 30, 40),
  StatementWord('Out', 127, 145, 30, 40),
  StatementWord('Balance', 150, 180, 30, 40),
  StatementWord('01/11/2026', 0, 20, 50, 60),
  StatementWord('Sale', 25, 50, 50, 60),
  StatementWord('100', 87, 105, 50, 60),
  StatementWord('0', 127, 135, 50, 60),
  StatementWord('100', 150, 170, 50, 60),
  StatementWord('02/11/2026', 0, 20, 70, 80),
  StatementWord('Fee', 25, 45, 70, 80),
  StatementWord('0', 87, 95, 70, 80),
  StatementWord('10', 127, 145, 70, 80),
  StatementWord('90', 150, 168, 70, 80),
];

void main() {
  test('selected source is used and a digital table is extracted', () {
    final result = const PdfExtractionPipeline().extract(
      profile: _profile(),
      pages: [
        PdfPageInput(
          number: 1,
          text: 'FIXTURE BANK Date Balance',
          words: _pageWords(),
        ),
      ],
    );
    expect(result.rows, isNotEmpty);
    expect(result.logs.single.sourceId, 'fixture');
    expect(result.warnings, isEmpty);
  });

  test('wrong source produces a warning but does not crash', () {
    final result = const PdfExtractionPipeline().extract(
      profile: _profile(),
      pages: [PdfPageInput(number: 1, text: 'OTHER BANK', words: _pageWords())],
    );
    expect(result.warnings.single.message, contains("doesn't look like"));
  });

  test('image-only pages are rejected without OCR', () {
    expect(
      () => const PdfExtractionPipeline().extract(
        profile: _profile(),
        pages: const [PdfPageInput(number: 1, text: '', words: [])],
      ),
      throwsA(isA<StateError>()),
    );
  });

  test('low-confidence pages request column mapping', () {
    final result = const PdfExtractionPipeline().extract(
      profile: _profile(),
      pages: [
        PdfPageInput(
          number: 1,
          text: 'FIXTURE BANK Date Balance',
          words: const [
            StatementWord('Date', 0, 20, 30, 40),
            StatementWord('Balance', 40, 70, 30, 40),
          ],
        ),
      ],
    );
    expect(result.mappingRequired, isTrue);
  });
}
