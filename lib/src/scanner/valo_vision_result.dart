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

  static String? _optionalString(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;

  factory ValoVisionCandidate.fromJson(Map<String, dynamic> json) {
    final rawCard = json['card'];
    final card = rawCard is Map
        ? Map<String, dynamic>.from(rawCard)
        : json;
    final rawId = card['card_id'] ?? card['id'];
    final cardId = rawId is num ? rawId.toInt() : int.tryParse(rawId?.toString() ?? '');
    final name = _optionalString(card['name']) ??
        _optionalString(card['name_en']);
    if (cardId == null || cardId <= 0 || name == null) {
      throw const FormatException('Valo.Vision candidate has no valid card ID or name.');
    }

    final rawEdition = card['edition'] ?? card['set'];
    final edition = rawEdition is Map
        ? _optionalString(rawEdition['name'] ?? rawEdition['title'])
        : _optionalString(rawEdition);

    return ValoVisionCandidate(
      cardId: cardId,
      name: name,
      nameEnglish: _optionalString(card['name_en']),
      number: _optionalString(card['number']),
      language: _optionalString(card['language']),
      edition: edition,
      imageUrl: _optionalString(card['image_url']),
      score: json['score'] is num ? (json['score'] as num).toDouble() : null,
      rank: json['rank'] is num ? (json['rank'] as num).toInt() : null,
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
    final rawStatus = json['status'];
    if (rawStatus is! String) {
      throw const FormatException('Valo.Vision response has no valid status.');
    }
    final status = switch (rawStatus) {
      'matched' => ValoVisionStatus.matched,
      'ambiguous' => ValoVisionStatus.ambiguous,
      'no_match' => ValoVisionStatus.noMatch,
      'rejected' => ValoVisionStatus.rejected,
      _ => throw FormatException('Unknown Valo.Vision status: $rawStatus'),
    };
    final rawCandidates = json['candidates'];
    final candidates = <ValoVisionCandidate>[];
    if (rawCandidates is List) {
      for (final raw in rawCandidates) {
        if (raw is! Map) continue;
        try {
          candidates.add(ValoVisionCandidate.fromJson(Map<String, dynamic>.from(raw)));
        } on FormatException {
          // Ignore an invalid candidate without discarding valid scan matches.
        }
      }
    }
    return ValoVisionScanResult(
      status: status,
      candidates: List.unmodifiable(candidates),
      finishConfidence: ValoVisionCandidate._optionalString(json['finish_confidence']),
      modelVersion: ValoVisionCandidate._optionalString(json['model_version']),
      latencyMs: json['latency_ms'] is num
          ? (json['latency_ms'] as num).toInt()
          : null,
    );
  }
}
