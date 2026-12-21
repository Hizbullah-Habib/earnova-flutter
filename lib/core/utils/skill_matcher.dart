class SkillMatcher {
  /// Student ki comma-separated skills aur project ki required skills
  /// ko compare kar ke 0–100% match score return karta hai.
  static int calculateMatchPercentage({
    required String studentSkillsRaw,
    required List<String> projectSkills,
  }) {
    if (projectSkills.isEmpty) return 0;

    final studentTokens = _normalize(studentSkillsRaw.split(','));
    if (studentTokens.isEmpty) return 0;

    final projectTokens = _normalize(projectSkills);
    if (projectTokens.isEmpty) return 0;

    int matched = 0;
    for (final req in projectTokens) {
      final isHit = studentTokens.any(
            (s) => s == req || s.contains(req) || req.contains(s),
      );
      if (isHit) matched++;
    }

    return ((matched / projectTokens.length) * 100).round().clamp(0, 100);
  }

  static Set<String> _normalize(Iterable<String> raw) {
    return raw
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toSet();
  }
}