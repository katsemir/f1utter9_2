import 'package:flutter/material.dart';

import '../models/tag_model.dart';
import '../services/database_helper.dart';

class TagsScreen extends StatefulWidget {
  const TagsScreen({super.key});

  @override
  State<TagsScreen> createState() => _TagsScreenState();
}

class _TagsScreenState extends State<TagsScreen> {
  final _db = DatabaseHelper.instance;
  List<TagModel> _tags = [];
  bool _loading = true;

  static const _colors = [
    '#EF4444',
    '#F97316',
    '#EAB308',
    '#22C55E',
    '#06B6D4',
    '#3B82F6',
    '#8B5CF6',
    '#EC4899',
    '#6B7280',
  ];

  @override
  void initState() {
    super.initState();
    _loadTags();
  }

  Future<void> _loadTags() async {
    setState(() => _loading = true);
    final tags = await _db.getAllTags();
    if (!mounted) return;
    setState(() {
      _tags = tags;
      _loading = false;
    });
  }

  Future<void> _showTagDialog([TagModel? tag]) async {
    final nameController = TextEditingController(text: tag?.name ?? '');
    String selectedColor = tag?.color ?? _colors.first;

    await showDialog<void>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: Text(tag == null ? 'Create tag' : 'Edit tag'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Tag name'),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _colors.map((hex) {
                    final color = Color(int.parse('FF${hex.replaceFirst('#', '')}', radix: 16));
                    final selected = selectedColor == hex;
                    return InkWell(
                      onTap: () => setModalState(() => selectedColor = hex),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: selected ? Border.all(color: Colors.black, width: 3) : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                try {
                  if (tag == null) {
                    await _db.insertTag(
                      TagModel(name: name, color: selectedColor, createdAt: DateTime.now()),
                    );
                  } else {
                    await _db.updateTag(tag.copyWith(name: name, color: selectedColor));
                  }
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  await _loadTags();
                } catch (e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteTag(TagModel tag) async {
    if (tag.id == null) return;
    await _db.deleteTag(tag.id!);
    await _loadTags();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tags management'),
        actions: [
          IconButton(onPressed: () => _showTagDialog(), icon: const Icon(Icons.add)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              itemCount: _tags.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final tag = _tags[index];
                return ListTile(
                  leading: CircleAvatar(backgroundColor: tag.displayColor),
                  title: Text(tag.name),
                  subtitle: Text('Usage count: ${tag.usageCount}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(onPressed: () => _showTagDialog(tag), icon: const Icon(Icons.edit_outlined)),
                      IconButton(onPressed: () => _deleteTag(tag), icon: const Icon(Icons.delete_outline)),
                    ],
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showTagDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
