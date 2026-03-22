import 'package:flutter/material.dart';

class TagModel {
  final int? id;
  final String name;
  final String color;
  final DateTime createdAt;
  final int usageCount;

  const TagModel({
    this.id,
    required this.name,
    required this.color,
    required this.createdAt,
    this.usageCount = 0,
  });

  Color get displayColor {
    final hex = color.replaceFirst('#', '');
    final normalized = hex.length == 6 ? 'FF$hex' : hex;
    return Color(int.parse(normalized, radix: 16));
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'color': color,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory TagModel.fromMap(Map<String, dynamic> map) {
    return TagModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      color: map['color'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      usageCount: (map['usage_count'] as int?) ?? 0,
    );
  }

  TagModel copyWith({
    int? id,
    String? name,
    String? color,
    DateTime? createdAt,
    int? usageCount,
  }) {
    return TagModel(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      createdAt: createdAt ?? this.createdAt,
      usageCount: usageCount ?? this.usageCount,
    );
  }
}
