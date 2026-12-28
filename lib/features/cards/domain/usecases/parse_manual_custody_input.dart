import 'package:smart_runner/features/cards/domain/entities/manual_custody.dart';

/// One token from a manually entered `ZIP5` list.
class ParsedManualCustodyZip {
  const ParsedManualCustodyZip({
    required this.rawZip5,
    this.normalizedZip5,
    this.inputIssue,
  });

  final String rawZip5;
  final String? normalizedZip5;

  /// Set when the token is an invalid `ZIP5` or repeats an earlier valid one.
  final ManualCustodyItemStatus? inputIssue;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ParsedManualCustodyZip &&
          other.rawZip5 == rawZip5 &&
          other.normalizedZip5 == normalizedZip5 &&
          other.inputIssue == inputIssue;

  @override
  int get hashCode => Object.hash(rawZip5, normalizedZip5, inputIssue);
}

final RegExp _zip5Pattern = RegExp(r'^[A-Z0-9]{5}$');

const int manualCustodyBulkZipMaxChars = 4000;
const int manualCustodyBulkZipMaxCodes = 500;

/// Validates a pasted bulk `ZIP5` list before parsing or querying it.
ManualCustodyValidationReason? validateManualCustodyZipListInput(String input) {
  final parsed = parseManualCustodyZips(input);
  if (parsed.isEmpty) {
    return ManualCustodyValidationReason.emptyInput;
  }
  if (input.length > manualCustodyBulkZipMaxChars ||
      parsed.length > manualCustodyBulkZipMaxCodes) {
    return ManualCustodyValidationReason.tooManyZipCodes;
  }
  return null;
}

/// Parses a single `ZIP5` or a pasted list separated by newlines, spaces,
/// commas or semicolons. Normalization matches Excel import identity:
/// surrounding whitespace is trimmed and letters are uppercased.
/// The first valid occurrence wins; later duplicates are reported, never merged.
List<ParsedManualCustodyZip> parseManualCustodyZips(String input) {
  final tokens = input
      .split(RegExp(r'[\s,;]+'))
      .map((token) => token.trim())
      .where((token) => token.isNotEmpty);
  final seen = <String>{};
  return [for (final token in tokens) ..._parseToken(token, seen: seen)];
}

Iterable<ParsedManualCustodyZip> _parseToken(
  String token, {
  required Set<String> seen,
}) {
  final normalized = token.toUpperCase();
  if (!_zip5Pattern.hasMatch(normalized)) {
    return [
      ParsedManualCustodyZip(
        rawZip5: token,
        inputIssue: ManualCustodyItemStatus.invalidZip5,
      ),
    ];
  }
  if (!seen.add(normalized)) {
    return [
      ParsedManualCustodyZip(
        rawZip5: token,
        normalizedZip5: normalized,
        inputIssue: ManualCustodyItemStatus.duplicateInInput,
      ),
    ];
  }
  return [ParsedManualCustodyZip(rawZip5: token, normalizedZip5: normalized)];
}
