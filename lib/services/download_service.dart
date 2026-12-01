import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/download_item.dart';
import 'stealth_storage_service.dart';

class _ActiveDownloadTask {
  HttpClient? client;
  HttpClientRequest? request;
  StreamSubscription<List<int>>? subscription;
  RandomAccessFile? file;
  int lastRecordedBytes = 0;
  DateTime lastRecordedTime = DateTime.now();
  DateTime lastNotifTime = DateTime.fromMillisecondsSinceEpoch(0);
  int lastNotifPercent = -1;

  void close() {
    try {
      subscription?.cancel();
    } catch (_) {}
    try {
      file?.closeSync();
    } catch (_) {}
    try {
      client?.close(force: true);
    } catch (_) {}
    subscription = null;
    file = null;
    client = null;
    request = null;
  }
}

class DownloadService extends ChangeNotifier {
  static final DownloadService _instance = DownloadService._internal();
  factory DownloadService() => _instance;
  DownloadService._internal();

  static const MethodChannel _platformChannel =
      MethodChannel('com.example.secret_browser/vpn');

  static const String _browserUserAgent =
      'Mozilla/5.0 (Linux; Android 13; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36';

  StealthStorageService? _storage;
  final List<DownloadItem> _items = [];
  final Map<String, _ActiveDownloadTask> _activeTasks = {};
  final Map<String, String> _referers = {};

  List<DownloadItem> get items => List.unmodifiable(_items);

  int get activeDownloadsCount =>
      _items.where((i) => i.status == DownloadStatus.downloading).length;

  Future<void> init(StealthStorageService storage) async {
    _storage = storage;
    _loadHistory();
  }

  void _loadHistory() {
    if (_storage == null) return;
    final jsonStr = _storage!.getDownloadsHistoryJson();
    if (jsonStr.isEmpty) return;

    try {
      final List<dynamic> list = jsonDecode(jsonStr);
      _items.clear();
      for (final raw in list) {
        final item = DownloadItem.fromJson(raw as Map<String, dynamic>);
        if (item.status == DownloadStatus.downloading) {
          item.status = DownloadStatus.paused;
          item.speed = null;
        }
        _items.add(item);
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading download history: $e');
    }
  }

  Future<void> _saveHistory() async {
    if (_storage == null) return;
    try {
      final jsonList = _items.map((i) => i.toJson()).toList();
      await _storage!.setDownloadsHistoryJson(jsonEncode(jsonList));
    } catch (e) {
      debugPrint('Error saving download history: $e');
    }
  }

  static String sanitizeFileName(String name) {
    var clean = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
    if (clean.isEmpty) clean = 'download_${DateTime.now().millisecondsSinceEpoch}';
    return clean;
  }

  static String extractFileNameFromUrl(String url) {
    try {
      final uri = Uri.parse(url);
      if (uri.host.contains('drive.google.com') ||
          uri.host.contains('drive.usercontent.google.com')) {
        final id = uri.queryParameters['id'];
        if (id != null && id.isNotEmpty) {
          final shortId = id.length > 8 ? id.substring(0, 8) : id;
          return 'google_drive_$shortId';
        }
      }
      final segment = uri.pathSegments.lastWhere(
        (s) => s.isNotEmpty,
        orElse: () => '',
      );
      if (segment.isNotEmpty && segment.toLowerCase() != 'download' && segment.toLowerCase() != 'uc') {
        final decoded = Uri.decodeComponent(segment);
        return sanitizeFileName(decoded);
      }
    } catch (_) {}
    return 'download_${DateTime.now().millisecondsSinceEpoch}';
  }

  String _uniquePathInDir(Directory dir, String fileName) {
    String targetPath = '${dir.path}${Platform.pathSeparator}$fileName';
    int counter = 1;
    final dotIndex = fileName.lastIndexOf('.');
    final baseName = dotIndex > 0 ? fileName.substring(0, dotIndex) : fileName;
    final ext = dotIndex > 0 ? fileName.substring(dotIndex) : '';

    while (File(targetPath).existsSync()) {
      targetPath = '${dir.path}${Platform.pathSeparator}$baseName($counter)$ext';
      counter++;
    }
    return targetPath;
  }

  Future<String> _getCookiesForUrl(String url) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return '';
    try {
      final cookies = await _platformChannel.invokeMethod<String>(
        'getCookiesForUrl',
        {'url': url},
      );
      return cookies ?? '';
    } catch (_) {
      return '';
    }
  }

  Future<void> _sendProgressNotification(
    DownloadItem item,
    _ActiveDownloadTask task, {
    bool force = false,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final now = DateTime.now();
    final percent = item.totalBytes > 0 ? (item.progress * 100).round().clamp(0, 100) : 0;

    if (!force) {
      final timeDiff = now.difference(task.lastNotifTime).inMilliseconds;
      final pctDiff = (percent - task.lastNotifPercent).abs();
      if (timeDiff < 600 && pctDiff < 2) return;
    }

    task.lastNotifTime = now;
    task.lastNotifPercent = percent;

    final statusText = item.totalBytes > 0
        ? '$percent% • ${item.formattedReceivedSize} / ${item.formattedTotalSize}${item.speed != null ? ' • ${item.speed}' : ''}'
        : '${item.formattedReceivedSize}${item.speed != null ? ' • ${item.speed}' : ''}';

    try {
      await _platformChannel.invokeMethod('showDownloadProgress', {
        'id': item.id,
        'fileName': item.fileName,
        'progress': percent,
        'indeterminate': item.totalBytes <= 0,
        'statusText': statusText,
      });
    } catch (_) {}
  }

  Future<void> _sendCompleteNotification(DownloadItem item, {required bool success}) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _platformChannel.invokeMethod('showDownloadComplete', {
        'id': item.id,
        'fileName': item.fileName,
        'filePath': item.savePath,
        'success': success,
        'error': item.errorMessage,
      });
    } catch (_) {}
  }

  Future<void> _cancelNotification(String id) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _platformChannel.invokeMethod('cancelDownloadNotification', {'id': id});
    } catch (_) {}
  }

  Future<DownloadItem> startDownload(
    String url, {
    String? customFileName,
    String? customSavePath,
    String? referer,
  }) async {
    final fileName = sanitizeFileName(customFileName ?? extractFileNameFromUrl(url));
    final defaultDir = customSavePath ??
        (_storage?.getDefaultDownloadPath() ?? StealthStorageService.defaultDownloadPath);

    final dir = Directory(defaultDir);
    if (!dir.existsSync()) {
      try {
        dir.createSync(recursive: true);
      } catch (e) {
        debugPrint('Could not create directory $defaultDir: $e');
      }
    }

    final targetPath = _uniquePathInDir(dir, fileName);
    final id = 'dl_${DateTime.now().millisecondsSinceEpoch}_${_items.length}';
    final item = DownloadItem(
      id: id,
      url: url,
      fileName: File(targetPath).uri.pathSegments.last,
      savePath: targetPath,
      status: DownloadStatus.downloading,
    );

    if (referer != null && referer.isNotEmpty) {
      _referers[id] = referer;
    }

    _items.insert(0, item);
    notifyListeners();
    await _saveHistory();

    _runDownloadTask(item);
    return item;
  }

  /// Handles `data:` / `blob:` base64 payloads passed from WebView JS.
  Future<DownloadItem?> saveBase64Download({
    required String base64DataUrl,
    String? customFileName,
    String? customSavePath,
  }) async {
    try {
      String payload = base64DataUrl;
      String? mimeType;
      if (base64DataUrl.startsWith('data:')) {
        final commaIndex = base64DataUrl.indexOf(',');
        if (commaIndex == -1) return null;
        final header = base64DataUrl.substring(5, commaIndex);
        final mimePart = header.split(';').first;
        if (mimePart.isNotEmpty) mimeType = mimePart;
        payload = base64DataUrl.substring(commaIndex + 1);
      }

      final bytes = base64Decode(payload);
      var fileName = sanitizeFileName(
        (customFileName != null && customFileName.trim().isNotEmpty)
            ? customFileName.trim()
            : 'download_${DateTime.now().millisecondsSinceEpoch}${_extFromMime(mimeType)}',
      );
      if (!fileName.contains('.') && mimeType != null) {
        fileName = '$fileName${_extFromMime(mimeType)}';
      }

      final defaultDir = customSavePath ??
          (_storage?.getDefaultDownloadPath() ?? StealthStorageService.defaultDownloadPath);
      final dir = Directory(defaultDir);
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }

      final targetPath = _uniquePathInDir(dir, fileName);
      final file = File(targetPath);
      await file.writeAsBytes(bytes, flush: true);

      final id = 'dl_${DateTime.now().millisecondsSinceEpoch}_${_items.length}';
      final item = DownloadItem(
        id: id,
        url: 'blob://local',
        fileName: file.uri.pathSegments.last,
        savePath: targetPath,
        totalBytes: bytes.length,
        receivedBytes: bytes.length,
        status: DownloadStatus.completed,
      );

      _items.insert(0, item);
      notifyListeners();
      await _saveHistory();
      await _sendCompleteNotification(item, success: true);
      return item;
    } catch (e) {
      debugPrint('Failed to save blob/base64 download: $e');
      return null;
    }
  }

  void pauseDownload(String id) {
    final index = _items.indexWhere((i) => i.id == id);
    if (index == -1) return;

    final item = _items[index];
    if (item.status != DownloadStatus.downloading) return;

    final task = _activeTasks[id];
    task?.close();
    _activeTasks.remove(id);

    item.status = DownloadStatus.paused;
    item.speed = null;
    notifyListeners();
    _saveHistory();
    _cancelNotification(id);
  }

  void resumeDownload(String id) {
    final index = _items.indexWhere((i) => i.id == id);
    if (index == -1) return;

    final item = _items[index];
    if (item.status == DownloadStatus.downloading) return;

    item.status = DownloadStatus.downloading;
    item.errorMessage = null;
    notifyListeners();
    _saveHistory();

    _runDownloadTask(item);
  }

  void cancelDownload(String id, {bool deleteFile = true}) {
    final task = _activeTasks[id];
    task?.close();
    _activeTasks.remove(id);
    _referers.remove(id);

    final index = _items.indexWhere((i) => i.id == id);
    if (index != -1) {
      final item = _items[index];
      item.status = DownloadStatus.canceled;
      item.speed = null;

      if (deleteFile) {
        try {
          final file = File(item.savePath);
          if (file.existsSync()) {
            file.deleteSync();
          }
        } catch (_) {}
      }
      notifyListeners();
      _saveHistory();
      _cancelNotification(id);
    }
  }

  void deleteItem(String id, {bool deleteFile = true}) {
    cancelDownload(id, deleteFile: deleteFile);
    _items.removeWhere((i) => i.id == id);
    notifyListeners();
    _saveHistory();
  }

  void clearCompleted({bool deleteFiles = false}) {
    if (deleteFiles) {
      for (final item in _items) {
        if (item.isDone) {
          try {
            final f = File(item.savePath);
            if (f.existsSync()) f.deleteSync();
          } catch (_) {}
        }
      }
    }
    _items.removeWhere((i) => i.isDone || i.hasFailed || i.isCanceled);
    notifyListeners();
    _saveHistory();
  }

  String _extFromMime(String? mime) {
    if (mime == null) return '';
    final m = mime.toLowerCase();
    if (m.contains('pdf')) return '.pdf';
    if (m.contains('zip')) return '.zip';
    if (m.contains('android.package-archive')) return '.apk';
    if (m.contains('png')) return '.png';
    if (m.contains('jpeg') || m.contains('jpg')) return '.jpg';
    if (m.contains('webp')) return '.webp';
    if (m.contains('gif')) return '.gif';
    if (m.contains('mp4')) return '.mp4';
    if (m.contains('mpeg') || m.contains('mp3')) return '.mp3';
    if (m.contains('msword')) return '.doc';
    if (m.contains('wordprocessingml')) return '.docx';
    if (m.contains('spreadsheetml')) return '.xlsx';
    if (m.contains('presentationml')) return '.pptx';
    if (m.contains('text/plain')) return '.txt';
    if (m.contains('csv')) return '.csv';
    return '';
  }

  String? _parseGoogleDriveConfirmUrl(String html, Uri currentUri) {
    // Parse Google Drive virus-scan warning page form:
    // <form id="download-form" action="https://drive.usercontent.google.com/download" method="get">
    //   <input type="hidden" name="id" value="...">
    //   <input type="hidden" name="export" value="download">
    //   <input type="hidden" name="confirm" value="t">
    //   <input type="hidden" name="uuid" value="...">
    final formMatch = RegExp(
      r'<form[^>]+action="([^"]+)"[^>]*>([\s\S]*?)</form>',
      caseSensitive: false,
    ).firstMatch(html);

    if (formMatch != null) {
      final action = formMatch.group(1)!.replaceAll('&amp;', '&');
      final body = formMatch.group(2)!;
      final inputMatches = RegExp(
        r'<input[^>]+name="([^"]+)"[^>]*value="([^"]*)"',
        caseSensitive: false,
      ).allMatches(body);

      final params = <String, String>{};
      for (final m in inputMatches) {
        params[m.group(1)!] = m.group(2)!;
      }

      if (params.isNotEmpty) {
        final actionUri = Uri.parse(action);
        final mergedParams = Map<String, String>.from(actionUri.queryParameters)..addAll(params);
        return actionUri.replace(queryParameters: mergedParams).toString();
      }
    }

    // Fallback: direct href confirm link
    final confirmMatch = RegExp(
      r'href="([^"]*export=download[^"]*confirm=[^"]*)"',
      caseSensitive: false,
    ).firstMatch(html);
    if (confirmMatch != null) {
      final raw = confirmMatch.group(1)!.replaceAll('&amp;', '&');
      return currentUri.resolve(raw).toString();
    }
    return null;
  }

  Future<HttpClientResponse> _openFollowingRedirects(
    HttpClient client,
    _ActiveDownloadTask task,
    Uri initialUri,
    int startingBytes,
    String? referer,
  ) async {
    Uri currentUri = initialUri;
    final Map<String, String> sessionCookies = {};
    var retriedDriveConfirm = false;

    for (int hop = 0; hop < 12; hop++) {
      final request = await client.getUrl(currentUri);
      request.followRedirects = false;
      task.request = request;

      request.headers.set(HttpHeaders.userAgentHeader, _browserUserAgent);
      request.headers.set(HttpHeaders.acceptHeader, '*/*');
      if (referer != null && referer.isNotEmpty) {
        request.headers.set(HttpHeaders.refererHeader, referer);
      }

      // Attach WebView CookieManager cookies + any hop cookies
      final webCookies = await _getCookiesForUrl(currentUri.toString());
      final cookieMap = <String, String>{};
      if (webCookies.isNotEmpty) {
        for (final part in webCookies.split(';')) {
          final idx = part.indexOf('=');
          if (idx > 0) {
            cookieMap[part.substring(0, idx).trim()] = part.substring(idx + 1).trim();
          }
        }
      }
      cookieMap.addAll(sessionCookies);
      if (cookieMap.isNotEmpty) {
        final cookieHeader = cookieMap.entries.map((e) => '${e.key}=${e.value}').join('; ');
        request.headers.set(HttpHeaders.cookieHeader, cookieHeader);
      }

      if (startingBytes > 0) {
        request.headers.add(HttpHeaders.rangeHeader, 'bytes=$startingBytes-');
      }

      final response = await request.close();

      // Collect cookies set during redirects
      for (final c in response.cookies) {
        sessionCookies[c.name] = c.value;
      }

      // Handle HTTP redirects manually to preserve cross-domain Google Drive cookies
      if (response.statusCode == HttpStatus.movedPermanently ||
          response.statusCode == HttpStatus.found ||
          response.statusCode == HttpStatus.seeOther ||
          response.statusCode == HttpStatus.temporaryRedirect ||
          response.statusCode == 308) {
        final location = response.headers.value(HttpHeaders.locationHeader);
        await response.drain<void>();
        if (location != null && location.isNotEmpty) {
          currentUri = currentUri.resolve(location);
          continue;
        }
      }

      // Handle Google Drive virus-scan confirmation HTML page seamlessly
      final contentType = response.headers.contentType?.mimeType.toLowerCase() ?? '';
      if (!retriedDriveConfirm &&
          contentType.contains('text/html') &&
          (currentUri.host.contains('drive.google.com') ||
              currentUri.host.contains('drive.usercontent.google.com'))) {
        final htmlBytes = await response.fold<List<int>>([], (acc, chunk) {
          if (acc.length < 524288) acc.addAll(chunk);
          return acc;
        });
        final html = utf8.decode(htmlBytes, allowMalformed: true);
        final confirmUrl = _parseGoogleDriveConfirmUrl(html, currentUri);
        if (confirmUrl != null) {
          retriedDriveConfirm = true;
          currentUri = Uri.parse(confirmUrl);
          continue;
        } else {
          throw const HttpException(
            'File requires Google sign-in or access permission in the page first',
          );
        }
      }

      return response;
    }

    throw const HttpException('Too many redirects while downloading file');
  }

  Future<void> _runDownloadTask(DownloadItem item) async {
    final task = _ActiveDownloadTask();
    _activeTasks[item.id] = task;

    await _sendProgressNotification(item, task, force: true);

    try {
      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 25);
      task.client = client;

      final file = File(item.savePath);
      int startingBytes = 0;
      if (file.existsSync()) {
        startingBytes = file.lengthSync();
      }

      final response = await _openFollowingRedirects(
        client,
        task,
        Uri.parse(item.url),
        startingBytes,
        _referers[item.id],
      );

      final isPartial = response.statusCode == HttpStatus.partialContent;
      if (response.statusCode != HttpStatus.ok && !isPartial) {
        throw HttpException('Server returned HTTP ${response.statusCode}: ${response.reasonPhrase}');
      }

      if (isPartial) {
        item.receivedBytes = startingBytes;
        final len = response.contentLength;
        if (len > 0) {
          item.totalBytes = startingBytes + len;
        }
      } else {
        item.receivedBytes = 0;
        item.totalBytes = response.contentLength;
      }

      // Check Content-Disposition for server-suggested filename BEFORE opening target file
      final contentDisposition = response.headers.value('content-disposition');
      String? resolvedName;
      if (contentDisposition != null) {
        final utf8Match = RegExp(
          r"""filename\*\s*=\s*(?:UTF-8''|utf-8'')([^;\r\n"]+)""",
          caseSensitive: false,
        ).firstMatch(contentDisposition);
        if (utf8Match != null && utf8Match.group(1) != null) {
          resolvedName = sanitizeFileName(Uri.decodeComponent(utf8Match.group(1)!));
        } else {
          final basicMatch = RegExp(
            r"""filename\s*=\s*"?([^";\r\n]+)"?""",
            caseSensitive: false,
          ).firstMatch(contentDisposition);
          if (basicMatch != null && basicMatch.group(1) != null) {
            resolvedName = sanitizeFileName(Uri.decodeComponent(basicMatch.group(1)!));
          }
        }
      }

      if (resolvedName != null && resolvedName.isNotEmpty) {
        if (!resolvedName.contains('.')) {
          final ext = _extFromMime(response.headers.contentType?.mimeType);
          if (ext.isNotEmpty) resolvedName = '$resolvedName$ext';
        }
        if (resolvedName != item.fileName && !isPartial) {
          final newTarget = _uniquePathInDir(file.parent, resolvedName);
          if (file.existsSync() && startingBytes == 0) {
            try {
              file.deleteSync();
            } catch (_) {}
          }
          item.savePath = newTarget;
          item.fileName = File(newTarget).uri.pathSegments.last;
          notifyListeners();
        }
      } else if (!item.fileName.contains('.') && !isPartial) {
        final ext = _extFromMime(response.headers.contentType?.mimeType);
        if (ext.isNotEmpty) {
          final newTarget = _uniquePathInDir(file.parent, '${item.fileName}$ext');
          item.savePath = newTarget;
          item.fileName = File(newTarget).uri.pathSegments.last;
          notifyListeners();
        }
      }

      final targetFile = File(item.savePath);
      final raf = targetFile.openSync(mode: isPartial ? FileMode.append : FileMode.write);
      task.file = raf;

      task.lastRecordedBytes = item.receivedBytes;
      task.lastRecordedTime = DateTime.now();

      DateTime lastUiUpdate = DateTime.now();

      await _sendProgressNotification(item, task, force: true);

      task.subscription = response.listen(
        (chunk) {
          raf.writeFromSync(chunk);
          item.receivedBytes += chunk.length;

          final now = DateTime.now();
          if (now.difference(lastUiUpdate).inMilliseconds >= 400) {
            final elapsedSec = now.difference(task.lastRecordedTime).inMilliseconds / 1000.0;
            if (elapsedSec >= 0.5) {
              final bytesDiff = item.receivedBytes - task.lastRecordedBytes;
              final speedBps = bytesDiff / elapsedSec;
              item.speed = '${DownloadItem.formatBytes(speedBps.toInt())}/s';
              task.lastRecordedBytes = item.receivedBytes;
              task.lastRecordedTime = now;
            }
            lastUiUpdate = now;
            notifyListeners();
            _sendProgressNotification(item, task);
          }
        },
        onDone: () async {
          task.close();
          _activeTasks.remove(item.id);
          _referers.remove(item.id);

          item.status = DownloadStatus.completed;
          item.speed = null;
          if (item.totalBytes <= 0) {
            item.totalBytes = item.receivedBytes;
          }
          notifyListeners();
          await _saveHistory();
          await _sendCompleteNotification(item, success: true);
        },
        onError: (error) async {
          task.close();
          _activeTasks.remove(item.id);
          _referers.remove(item.id);

          item.status = DownloadStatus.failed;
          item.errorMessage = error.toString();
          item.speed = null;
          notifyListeners();
          await _saveHistory();
          await _sendCompleteNotification(item, success: false);
        },
        cancelOnError: true,
      );
    } catch (e) {
      task.close();
      _activeTasks.remove(item.id);
      _referers.remove(item.id);

      item.status = DownloadStatus.failed;
      item.errorMessage = e.toString();
      item.speed = null;
      notifyListeners();
      await _saveHistory();
      await _sendCompleteNotification(item, success: false);
    }
  }
}
