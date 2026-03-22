import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/journal_entry.dart';
import '../models/tag_model.dart';
import '../services/database_helper.dart';
import '../widgets/mood_utils.dart';
import '../widgets/tag_chip.dart';

class EntryFormScreen extends StatefulWidget {
  final JournalEntry? entry;

  const EntryFormScreen({super.key, this.entry});

  @override
  State<EntryFormScreen> createState() => _EntryFormScreenState();
}

class _EntryFormScreenState extends State<EntryFormScreen> {
  final _db = DatabaseHelper.instance;
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;

  List<TagModel> _allTags = [];
  final Set<int> _selectedTagIds = {};
  String _mood = 'happy';
  bool _isFavorite = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.entry?.title ?? '');
    _contentController = TextEditingController(text: widget.entry?.content ?? '');
    _mood = widget.entry?.mood ?? 'happy';
    _isFavorite = widget.entry?.isFavorite ?? false;
    _loadTags();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _loadTags() async {
    final tags = await _db.getAllTags();
    _selectedTagIds
      ..clear()
      ..addAll(widget.entry?.tags.map((e) => e.id!).whereType<int>() ?? []);
    if (mounted) {
      setState(() => _allTags = tags);
    }
  }

  int get _wordCount => _db.calculateWordCount(_contentController.text);

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final now = DateTime.now();
      final entry = JournalEntry(
        id: widget.entry?.id,
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
        mood: _mood,
        createdAt: widget.entry?.createdAt ?? now,
        updatedAt: now,
        isFavorite: _isFavorite,
        wordCount: _wordCount,
      );

      if (widget.entry == null) {
        await _db.insertEntry(entry, _selectedTagIds.toList());
      } else {
        await _db.updateEntry(entry, _selectedTagIds.toList());
      }

      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _delete() async {
    final id = widget.entry?.id;
    if (id == null) return;

    final confirmed = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Delete entry?'),
            content: const Text('This action cannot be undone.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
            ],
          ),
        ) ??
        false;

    if (!confirmed) return;
    await _db.deleteEntry(id);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.entry != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Edit entry' : 'New entry'),
        actions: [
          IconButton(
            onPressed: () => setState(() => _isFavorite = !_isFavorite),
            icon: Icon(_isFavorite ? Icons.favorite : Icons.favorite_border),
          ),
          if (editing)
            IconButton(
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (editing)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Created: ${DateFormat('dd.MM.yyyy HH:mm').format(widget.entry!.createdAt)}',
                  ),
                ),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (value) => value == null || value.trim().isEmpty ? 'Enter title' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _contentController,
                decoration: const InputDecoration(labelText: 'Content', alignLabelWithHint: true),
                minLines: 8,
                maxLines: 12,
                onChanged: (_) => setState(() {}),
                validator: (value) => value == null || value.trim().isEmpty ? 'Enter content' : null,
              ),
              const SizedBox(height: 12),
              Text('Word count: $_wordCount'),
              const SizedBox(height: 12),
              Text('Mood', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: moodOptions
                    .map(
                      (mood) => ChoiceChip(
                        label: Text('${moodEmoji(mood)} ${moodLabel(mood)}'),
                        selected: _mood == mood,
                        onSelected: (_) => setState(() => _mood = mood),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),
              Text('Tags', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                children: _allTags
                    .map(
                      (tag) => JournalTagChip(
                        tag: tag,
                        selected: _selectedTagIds.contains(tag.id),
                        onTap: () {
                          setState(() {
                            if (_selectedTagIds.contains(tag.id)) {
                              _selectedTagIds.remove(tag.id);
                            } else if (tag.id != null) {
                              _selectedTagIds.add(tag.id!);
                            }
                          });
                        },
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(editing ? 'Update entry' : 'Save entry'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
