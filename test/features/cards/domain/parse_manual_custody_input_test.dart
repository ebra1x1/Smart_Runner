import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/features/cards/domain/entities/manual_custody.dart';
import 'package:smart_runner/features/cards/domain/usecases/parse_manual_custody_input.dart';

void main() {
  test('splits single or pasted lists and normalizes ZIP5 codes', () {
    final parsed = parseManualCustodyZips(' ab12c\nCD34E, fg567;  HI890\t');
    expect(parsed, [
      const ParsedManualCustodyZip(rawZip5: 'ab12c', normalizedZip5: 'AB12C'),
      const ParsedManualCustodyZip(rawZip5: 'CD34E', normalizedZip5: 'CD34E'),
      const ParsedManualCustodyZip(rawZip5: 'fg567', normalizedZip5: 'FG567'),
      const ParsedManualCustodyZip(rawZip5: 'HI890', normalizedZip5: 'HI890'),
    ]);
  });

  test(
    'flags invalid tokens and repeated valid codes without discarding raw text',
    () {
      final parsed = parseManualCustodyZips('AB12C ab12c 1234 AB12C');
      expect(parsed, [
        const ParsedManualCustodyZip(rawZip5: 'AB12C', normalizedZip5: 'AB12C'),
        const ParsedManualCustodyZip(
          rawZip5: 'ab12c',
          normalizedZip5: 'AB12C',
          inputIssue: ManualCustodyItemStatus.duplicateInInput,
        ),
        const ParsedManualCustodyZip(
          rawZip5: '1234',
          inputIssue: ManualCustodyItemStatus.invalidZip5,
        ),
        const ParsedManualCustodyZip(
          rawZip5: 'AB12C',
          normalizedZip5: 'AB12C',
          inputIssue: ManualCustodyItemStatus.duplicateInInput,
        ),
      ]);
    },
  );

  test('empty or whitespace-only input yields no tokens', () {
    expect(parseManualCustodyZips('  \n , ; \t '), isEmpty);
  });
}
