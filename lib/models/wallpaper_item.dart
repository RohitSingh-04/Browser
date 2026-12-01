class WallpaperItem {
  final String id;
  String title;
  String subtitle;
  String path;
  final bool isDefault;

  WallpaperItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.path,
    this.isDefault = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'subtitle': subtitle,
    'path': path,
    'isDefault': isDefault,
  };

  factory WallpaperItem.fromJson(Map<String, dynamic> json) => WallpaperItem(
    id: json['id'] as String? ?? 'wp_${DateTime.now().millisecondsSinceEpoch}',
    title: json['title'] as String? ?? 'Wallpaper',
    subtitle: json['subtitle'] as String? ?? '',
    path: json['path'] as String? ?? '',
    isDefault: json['isDefault'] as bool? ?? false,
  );

  static List<WallpaperItem> getDefaultWallpapers() {
    return [
      WallpaperItem(
        id: 'earth_classic',
        title: 'Earth Classic',
        subtitle: 'Apollo 17 Blue Marble',
        path: 'assets/images/earth.jpg',
        isDefault: true,
      ),
      WallpaperItem(
        id: 'earth_night',
        title: 'Earth Night Lights',
        subtitle: 'Orbit city glow',
        path: 'assets/images/earth_night.jpg',
        isDefault: true,
      ),
      WallpaperItem(
        id: 'deep_space',
        title: 'Deep Space',
        subtitle: 'Cosmic starfield',
        path: 'assets/images/deep_space.jpg',
        isDefault: true,
      ),
      WallpaperItem(
        id: 'cyber_grid',
        title: 'Cyber Grid',
        subtitle: 'Minimal dark carbon',
        path: 'cyber_grid',
        isDefault: true,
      ),
    ];
  }
}
