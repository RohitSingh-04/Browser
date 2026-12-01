import 'package:flutter/material.dart';

class TabGroup {
  final String id;
  String name;
  int colorValue;
  final bool isSecret;
  bool isCollapsed;

  TabGroup({
    required this.id,
    required this.name,
    this.colorValue = 0xFF2196F3,
    required this.isSecret,
    this.isCollapsed = false,
  });

  Color get color => Color(colorValue);

  static const List<int> presetColors = [
    0xFF2196F3, // Blue
    0xFF4CAF50, // Green
    0xFFFF9800, // Orange
    0xFFE91E63, // Pink
    0xFF9C27B0, // Purple
    0xFF00BCD4, // Cyan
    0xFFFF5722, // Deep Orange
    0xFF607D8B, // Blue Grey
  ];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'colorValue': colorValue,
        'isSecret': isSecret,
        'isCollapsed': isCollapsed,
      };

  factory TabGroup.fromJson(Map<String, dynamic> json) => TabGroup(
        id: json['id'] as String? ?? 'group_${DateTime.now().millisecondsSinceEpoch}',
        name: json['name'] as String? ?? 'Group',
        colorValue: json['colorValue'] as int? ?? 0xFF2196F3,
        isSecret: json['isSecret'] as bool? ?? false,
        isCollapsed: json['isCollapsed'] as bool? ?? false,
      );
}
