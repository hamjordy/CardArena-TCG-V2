class EuropeanCardmarketPrice {
  const EuropeanCardmarketPrice({
    required this.currency,
    required this.source,
    required this.updatedAt,
    this.average,
    this.trend,
    this.low,
    this.average1Day,
    this.average7Day,
    this.average30Day,
    this.variant,
  }) : assert(currency == 'EUR'), assert(source == 'Cardmarket');

  final String currency;
  final String source;
  final DateTime updatedAt;
  final double? average;
  final double? trend;
  final double? low;
  final double? average1Day;
  final double? average7Day;
  final double? average30Day;
  final String? variant;

  bool get hasAnyPrice => average != null || trend != null || low != null ||
      average1Day != null || average7Day != null || average30Day != null;
}
