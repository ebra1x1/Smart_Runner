final List<String> distributorCodes = List<String>.unmodifiable(
  List.generate(66, (index) => 'X${(index + 1).toString().padLeft(2, '0')}'),
);

String normalizeRunnerCode(String raw) => raw.trim();

/// Normalizes an OUT receiving distributor code to the canonical `X01` form.
String normalizeReceivingDistributorCode(String raw) =>
    normalizeRunnerCode(raw).toUpperCase();

bool isValidDistributorCode(String? code) =>
    code != null && distributorCodes.contains(code);
