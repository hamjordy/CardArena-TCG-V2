enum ValoVisionStatus { matched, ambiguous, noMatch, rejected }

class ValoVisionCandidate {
  const ValoVisionCandidate({
    required this.cardId,
    required this.name,
    this.nameEnglish,
    this.number,
    this.language,
    this.edition,
    this.imageUrl,
    this.score,
    this.rank,
  });

  final int cardId;
  final String name;
  final String? nameEnglish;
  final String? number;
  final String? language;
  final String? edition;
  final String? imageUrl;
  final double? score;
  final int? rank;

  factory ValoVisionCandidate.fromJson(Map<String, dynamic> json) {
    final card = json['card'] is Map<String, dynamic>
        ? json['card'] as Map<String, dynamic>
        : json;
    return ValoVisionCandidate(
      cardId: (card['card_id'] as num).toInt(),
      name: card['name'] as String,
      nameEnglish: card['name_en'] as String?,
      number: card['number'] as String?,
      language: card['language'] as String?,
      edition: (card['edition'] as Map<String, dynamic>?)?['name'] as String?,
      imageUrl: card['image_url'] as String?,
      score: (json['score'] as num?)?.toDouble(),
      rank: (json['rank'] as num?)?.toInt(),
    );
  }
}

class ValoVisionScanResult {
  const ValoVisionScanResult({
    required this.status,
    required this.candidates,
    this.finishConfidence,
    this.modelVersion,
    this.latencyMs,
  });

  final ValoVisionStatus status;
  final List<ValoVisionCandidate> candidates;
  final String? finishConfidence;
  final String? modelVersion;
  final int? latencyMs;

  bool get requiresHumanChoice =>
      status == ValoVisionStatus.ambiguous || candidates.length > 1;

  factory ValoVisionScanResult.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'] as String;
    final status = switch (rawStatus) {
      'matched' => ValoVisionStatus.matched,
      'ambiguous' => ValoVisionStatus.ambiguous,
      'no_match' => ValoVisionStatus.noMatch,
      'rejected' => ValoVisionStatus.rejected,
      _ => throw FormatException('Unknown Valo.Vision status: $rawStatus'),
    };
    final rawCandidates = json['candidates'] as List<dynamic>? ?? const [];
    return ValoVisionScanResult(
      status: status,
      candidates: rawCandidates
          .whereType<Map<String, dynamic>>()
          .map(ValoVisionCandidate.fromJson)
          .toList(growable: false),
      finishConfidence: json['finish_confidence'] as String?,
      modelVersion: json['model_version'] as String?,
      latencyMs: (json['latency_ms'] as num?)?.toInt(),
    );
  }
}
