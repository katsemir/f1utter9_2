class AppStats {
  final int totalEntries;
  final Map<String, int> moodBreakdown;
  final Map<String, int> entriesPerMonth;
  final List<Map<String, dynamic>> mostUsedTags;
  final int writingStreak;

  const AppStats({
    required this.totalEntries,
    required this.moodBreakdown,
    required this.entriesPerMonth,
    required this.mostUsedTags,
    required this.writingStreak,
  });
}
