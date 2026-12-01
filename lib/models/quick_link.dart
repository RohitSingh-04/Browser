import 'package:flutter/material.dart';

class QuickLink {
  final String id;
  String title;
  String url;
  int iconCodePoint;
  String iconFontFamily;
  int colorValue;
  final bool isDefault;

  QuickLink({
    required this.id,
    required this.title,
    required this.url,
    required this.iconCodePoint,
    this.iconFontFamily = 'MaterialIcons',
    required this.colorValue,
    this.isDefault = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'url': url,
    'iconCodePoint': iconCodePoint,
    'iconFontFamily': iconFontFamily,
    'colorValue': colorValue,
    'isDefault': isDefault,
  };

  factory QuickLink.fromJson(Map<String, dynamic> json) => QuickLink(
    id: json['id'] as String,
    title: json['title'] as String,
    url: json['url'] as String,
    iconCodePoint: json['iconCodePoint'] as int? ?? Icons.language.codePoint,
    iconFontFamily: json['iconFontFamily'] as String? ?? 'MaterialIcons',
    colorValue: json['colorValue'] as int? ?? 0xFF4285F4,
    isDefault: json['isDefault'] as bool? ?? false,
  );

  static List<QuickLink> getDefaultLinks() {
    return [
      QuickLink(
        id: 'tiktok',
        title: 'TikTok',
        url: 'https://www.tiktok.com',
        iconCodePoint: Icons.music_note_rounded.codePoint,
        colorValue: 0xFF00F2FE,
        isDefault: true,
      ),
      QuickLink(
        id: 'google',
        title: 'Google',
        url: 'https://www.google.com',
        iconCodePoint: Icons.search_rounded.codePoint,
        colorValue: 0xFF4285F4,
        isDefault: true,
      ),
      QuickLink(
        id: 'duckduckgo',
        title: 'DuckDuckGo',
        url: 'https://duckduckgo.com',
        iconCodePoint: Icons.shield_moon_rounded.codePoint,
        colorValue: 0xFFDE5833,
        isDefault: true,
      ),
      QuickLink(
        id: 'youtube',
        title: 'YouTube',
        url: 'https://www.youtube.com',
        iconCodePoint: Icons.play_arrow_rounded.codePoint,
        colorValue: 0xFFFF0000,
        isDefault: true,
      ),
      QuickLink(
        id: 'instagram',
        title: 'Instagram',
        url: 'https://www.instagram.com',
        iconCodePoint: Icons.camera_alt_rounded.codePoint,
        colorValue: 0xFFE1306C,
        isDefault: true,
      ),
      QuickLink(
        id: 'x_twitter',
        title: 'X / Twitter',
        url: 'https://x.com',
        iconCodePoint: Icons.tag_rounded.codePoint,
        colorValue: 0xFF000000,
        isDefault: true,
      ),
      QuickLink(
        id: 'iplocation',
        title: 'IP Locator',
        url: 'https://iplocation.net',
        iconCodePoint: Icons.location_searching_rounded.codePoint,
        colorValue: 0xFF00E676,
        isDefault: true,
      ),
    ];
  }
}
