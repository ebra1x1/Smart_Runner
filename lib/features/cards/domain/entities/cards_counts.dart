/// Database counts for cards still in custody.
class CardsCounts {
  const CardsCounts({required this.inCustody});

  final int inCustody;

  @override
  bool operator ==(Object other) =>
      other is CardsCounts && other.inCustody == inCustody;

  @override
  int get hashCode => inCustody.hashCode;
}
