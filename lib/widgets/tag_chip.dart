import 'package:flutter/material.dart';

import '../models/tag_model.dart';

class JournalTagChip extends StatelessWidget {
  final TagModel tag;
  final bool selected;
  final VoidCallback? onTap;

  const JournalTagChip({
    super.key,
    required this.tag,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6, bottom: 6),
      child: FilterChip(
        label: Text(tag.name),
        selected: selected,
        onSelected: onTap == null ? null : (_) => onTap!.call(),
        avatar: CircleAvatar(backgroundColor: tag.displayColor, radius: 8),
      ),
    );
  }
}
