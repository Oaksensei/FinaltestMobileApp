class Airesult {
  const Airesult({
    required this.label,
    required this.confidence,
    this.suggestedViolationName,
  });

  final String label;
  final double confidence;
  final String? suggestedViolationName;
}
