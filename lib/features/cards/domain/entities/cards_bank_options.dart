/// Filter chip options derived from cards currently in custody.
///
/// [banks] holds the bank names present in custody, sorted case-insensitively.
/// [hasUnspecified] is true when at least one in-custody card has no
/// identifiable bank, so the "Unspecified" chip is only shown when needed.
class CardsBankOptions {
  const CardsBankOptions({this.banks = const [], this.hasUnspecified = false});

  final List<String> banks;
  final bool hasUnspecified;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CardsBankOptions &&
          _listEquals(other.banks, banks) &&
          other.hasUnspecified == hasUnspecified;

  @override
  int get hashCode => Object.hash(Object.hashAll(banks), hasUnspecified);
}

bool _listEquals(List<String> a, List<String> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
