enum ScanStatus { matched, ambiguous, noMatch, unavailable, invalidImage, rateLimited, error }

class ScanCandidate {
  const ScanCandidate({
    required this.providerCardId,
    required this.name,
    required this.setName,
    required this.cardNumber,
    required this.confidence,
    this.imageUrl,
    this.language,
    this.variant,
  }) : assert(confidence >= 0 && confidence <= 1);

  final String providerCardId;
  final String name;
  final String setName;
  final String cardNumber;
  final double confidence;
  final Uri? imageUrl;
  final String? language;
  final String? variant;
}

class ScanResult {
  const ScanResult({required this.status, this.candidates = const [], this.message});
  final ScanStatus status;
  final List<ScanCandidate> candidates;
  final String? message;

  bool get requiresUserChoice => status == ScanStatus.ambiguous || candidates.length > 1;
  bool get canConfirmSingleMatch => status == ScanStatus.matched && candidates.length == 1;
}
