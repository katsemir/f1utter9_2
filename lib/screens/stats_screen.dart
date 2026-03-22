import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/app_stats.dart';
import '../services/database_helper.dart';
import '../widgets/mood_utils.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  final _db = DatabaseHelper.instance;
  AppStats? _stats;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() => _loading = true);
    final stats = await _db.getStatistics();
    if (!mounted) return;
    setState(() {
      _stats = stats;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Statistics')),
      body: _loading || _stats == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadStats,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(child: _StatCard(title: 'Total entries', value: '${_stats!.totalEntries}')),
                      const SizedBox(width: 12),
                      Expanded(child: _StatCard(title: 'Writing streak', value: '${_stats!.writingStreak} days')),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Mood breakdown', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  ..._stats!.moodBreakdown.entries.map(
                    (entry) => ListTile(
                      leading: Text(moodEmoji(entry.key), style: const TextStyle(fontSize: 22)),
                      title: Text(moodLabel(entry.key)),
                      trailing: Text('${entry.value}'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Entries per month', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  ..._stats!.entriesPerMonth.entries.map(
                    (entry) => ListTile(
                      title: Text(_formatMonth(entry.key)),
                      trailing: Text('${entry.value}'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Most used tags', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  if (_stats!.mostUsedTags.isEmpty)
                    const Text('No tags used yet')
                  else
                    ..._stats!.mostUsedTags.map(
                      (tag) => ListTile(
                        leading: CircleAvatar(backgroundColor: _colorFromHex(tag['color'] as String)),
                        title: Text(tag['name'] as String),
                        trailing: Text('${tag['count']}'),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  String _formatMonth(String key) {
    final date = DateTime.parse('$key-01');
    return DateFormat('MMMM yyyy').format(date);
  }

  Color _colorFromHex(String hex) {
    final normalized = hex.replaceFirst('#', '');
    return Color(int.parse('FF$normalized', radix: 16));
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;

  const _StatCard({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(title, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
