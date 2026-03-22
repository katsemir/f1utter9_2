import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/journal_entry.dart';
import '../services/database_helper.dart';
import '../widgets/mood_utils.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final _db = DatabaseHelper.instance;
  DateTime _currentMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  Map<DateTime, List<JournalEntry>> _entriesByDay = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadMonth();
  }

  Future<void> _loadMonth() async {
    setState(() => _loading = true);
    final data = await _db.getEntriesForMonth(_currentMonth);
    if (!mounted) return;
    setState(() {
      _entriesByDay = data;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final days = _buildCalendarDays(_currentMonth);

    return Scaffold(
      appBar: AppBar(title: const Text('Calendar view')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          setState(() => _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1, 1));
                          _loadMonth();
                        },
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            DateFormat('MMMM yyyy').format(_currentMonth),
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          setState(() => _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 1));
                          _loadMonth();
                        },
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                        .map((day) => Expanded(child: Center(child: Text(day))))
                        .toList(),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: GridView.builder(
                      itemCount: days.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                      ),
                      itemBuilder: (context, index) {
                        final day = days[index];
                        if (day == null) return const SizedBox.shrink();
                        final key = DateTime(day.year, day.month, day.day);
                        final entries = _entriesByDay[key] ?? [];
                        final moods = entries.map((e) => e.mood).toSet().toList();

                        return InkWell(
                          onTap: entries.isEmpty
                              ? null
                              : () => showModalBottomSheet(
                                    context: context,
                                    builder: (_) => _DayEntriesSheet(day: day, entries: entries),
                                  ),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${day.day}'),
                                const Spacer(),
                                Wrap(
                                  spacing: 4,
                                  runSpacing: 4,
                                  children: moods.take(3).map((mood) {
                                    return Container(
                                      width: 9,
                                      height: 9,
                                      decoration: BoxDecoration(
                                        color: moodColor(mood),
                                        shape: BoxShape.circle,
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  List<DateTime?> _buildCalendarDays(DateTime month) {
    final firstDay = DateTime(month.year, month.month, 1);
    final lastDay = DateTime(month.year, month.month + 1, 0);
    final startWeekday = firstDay.weekday;
    final totalDays = lastDay.day;

    final cells = <DateTime?>[];
    for (var i = 1; i < startWeekday; i++) {
      cells.add(null);
    }
    for (var day = 1; day <= totalDays; day++) {
      cells.add(DateTime(month.year, month.month, day));
    }
    return cells;
  }
}

class _DayEntriesSheet extends StatelessWidget {
  final DateTime day;
  final List<JournalEntry> entries;

  const _DayEntriesSheet({required this.day, required this.entries});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(DateFormat('dd MMM yyyy').format(day), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          ...entries.map(
            (entry) => ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${moodEmoji(entry.mood)} ${entry.title}'),
              subtitle: Text(entry.content, maxLines: 2, overflow: TextOverflow.ellipsis),
              trailing: Text('${entry.wordCount}w'),
            ),
          ),
        ],
      ),
    );
  }
}
