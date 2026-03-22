import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/journal_entry.dart';
import '../models/tag_model.dart';
import '../services/database_helper.dart';
import '../widgets/entry_card.dart';
import '../widgets/mood_utils.dart';
import 'entry_form_screen.dart';

class TimelineScreen extends StatefulWidget {
  final Future<void> Function() onCreatePressed;

  const TimelineScreen({super.key, required this.onCreatePressed});

  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  final _db = DatabaseHelper.instance;
  final _searchController = TextEditingController();

  Map<DateTime, List<JournalEntry>> _groupedEntries = {};
  List<TagModel> _tags = [];
  bool _loading = true;
  String? _selectedMood;
  int? _selectedTagId;
  bool _favoritesOnly = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final tags = await _db.getAllTags();
      final entries = await _db.getEntriesGroupedByDate(
        searchQuery: _searchController.text,
        mood: _selectedMood,
        tagId: _selectedTagId,
        favoritesOnly: _favoritesOnly,
      );
      if (mounted) {
        setState(() {
          _tags = tags;
          _groupedEntries = entries;
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _openEntry([JournalEntry? entry]) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => EntryFormScreen(entry: entry)),
    );
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Journal timeline')),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: 'Search by title or content',
                      suffixIcon: IconButton(
                        onPressed: () {
                          _searchController.clear();
                          _loadData();
                        },
                        icon: const Icon(Icons.clear),
                      ),
                    ),
                    onChanged: (_) => _loadData(),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        FilterChip(
                          label: const Text('Favorites'),
                          selected: _favoritesOnly,
                          onSelected: (value) {
                            setState(() => _favoritesOnly = value);
                            _loadData();
                          },
                        ),
                        const SizedBox(width: 8),
                        DropdownButton<String?>(
                          value: _selectedMood,
                          hint: const Text('Mood'),
                          items: [
                            const DropdownMenuItem<String?>(value: null, child: Text('All moods')),
                            ...moodOptions.map(
                              (m) => DropdownMenuItem(value: m, child: Text('${moodEmoji(m)} ${moodLabel(m)}')),
                            ),
                          ],
                          onChanged: (value) {
                            setState(() => _selectedMood = value);
                            _loadData();
                          },
                        ),
                        const SizedBox(width: 12),
                        DropdownButton<int?>(
                          value: _selectedTagId,
                          hint: const Text('Tag'),
                          items: [
                            const DropdownMenuItem<int?>(value: null, child: Text('All tags')),
                            ..._tags.map((tag) => DropdownMenuItem<int?>(value: tag.id, child: Text(tag.name))),
                          ],
                          onChanged: (value) {
                            setState(() => _selectedTagId = value);
                            _loadData();
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _groupedEntries.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 140),
                            Center(child: Text('No entries found')),
                          ],
                        )
                      : ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          children: _groupedEntries.entries.map((group) {
                            final date = group.key;
                            final entries = group.value;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  child: Text(
                                    DateFormat('dd MMM yyyy, EEEE').format(date),
                                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                ),
                                ...entries.map(
                                  (entry) => EntryCard(
                                    entry: entry,
                                    onTap: () => _openEntry(entry),
                                    onFavoriteToggle: () async {
                                      await _db.toggleFavorite(entry);
                                      _loadData();
                                    },
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
