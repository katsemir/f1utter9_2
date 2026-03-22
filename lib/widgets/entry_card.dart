import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/journal_entry.dart';
import 'mood_utils.dart';
import 'tag_chip.dart';

class EntryCard extends StatelessWidget {
  final JournalEntry entry;
  final VoidCallback onTap;
  final VoidCallback onFavoriteToggle;

  const EntryCard({
    super.key,
    required this.entry,
    required this.onTap,
    required this.onFavoriteToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(moodEmoji(entry.mood), style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(entry.title,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                        Text(DateFormat('HH:mm').format(entry.createdAt)),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: onFavoriteToggle,
                    icon: Icon(entry.isFavorite ? Icons.favorite : Icons.favorite_border),
                    color: entry.isFavorite ? Colors.red : null,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                entry.content,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Wrap(children: entry.tags.map((tag) => JournalTagChip(tag: tag)).toList()),
              Row(
                children: [
                  Text('Words: ${entry.wordCount}'),
                  const Spacer(),
                  Text(moodLabel(entry.mood), style: TextStyle(color: moodColor(entry.mood))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
