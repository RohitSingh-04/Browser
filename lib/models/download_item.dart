enum DownloadStatus {
  downloading,
  paused,
  completed,
  failed,
  canceled,
}

class DownloadItem {
  final String id;
  final String url;
  String fileName;
  String savePath;
  int totalBytes;
  int receivedBytes;
  DownloadStatus status;
  String? errorMessage;
  final DateTime createdAt;
  String? speed;

  DownloadItem({
    required this.id,
    required this.url,
    required this.fileName,
    required this.savePath,
    this.totalBytes = -1,
    this.receivedBytes = 0,
    this.status = DownloadStatus.downloading,
    this.errorMessage,
    DateTime? createdAt,
    this.speed,
  }) : createdAt = createdAt ?? DateTime.now();

  double get progress {
    if (totalBytes <= 0) return 0.0;
    return (receivedBytes / totalBytes).clamp(0.0, 1.0);
  }

  bool get isDone => status == DownloadStatus.completed;
  bool get isPaused => status == DownloadStatus.paused;
  bool get isDownloading => status == DownloadStatus.downloading;
  bool get hasFailed => status == DownloadStatus.failed;
  bool get isCanceled => status == DownloadStatus.canceled;

  String get formattedTotalSize {
    if (totalBytes <= 0) return 'Unknown size';
    return formatBytes(totalBytes);
  }

  String get formattedReceivedSize {
    return formatBytes(receivedBytes);
  }

  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const suffixes = ['B', 'KB', 'MB', 'GB', 'TB'];
    int i = 0;
    double d = bytes.toDouble();
    while (d >= 1024 && i < suffixes.length - 1) {
      d /= 1024;
      i++;
    }
    return '${d.toStringAsFixed(d >= 10 || i == 0 ? 0 : 1)} ${suffixes[i]}';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'url': url,
    'fileName': fileName,
    'savePath': savePath,
    'totalBytes': totalBytes,
    'receivedBytes': receivedBytes,
    'status': status.name,
    'errorMessage': errorMessage,
    'createdAt': createdAt.toIso8601String(),
  };

  factory DownloadItem.fromJson(Map<String, dynamic> json) => DownloadItem(
    id: json['id'] as String,
    url: json['url'] as String,
    fileName: json['fileName'] as String? ?? 'file',
    savePath: json['savePath'] as String? ?? '',
    totalBytes: json['totalBytes'] as int? ?? -1,
    receivedBytes: json['receivedBytes'] as int? ?? 0,
    status: DownloadStatus.values.firstWhere(
      (e) => e.name == json['status'],
      orElse: () => DownloadStatus.failed,
    ),
    errorMessage: json['errorMessage'] as String?,
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
  );
}
