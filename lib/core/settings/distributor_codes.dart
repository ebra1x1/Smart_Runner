final List<String> distributorCodes = List<String>.unmodifiable(
  List.generate(66, (index) => 'X${(index + 1).toString().padLeft(2, '0')}'),
);

String normalizeRunnerCode(String raw) => raw.trim();

bool isValidDistributorCode(String? code) =>
    code != null && distributorCodes.contains(code);
