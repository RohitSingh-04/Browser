import 'dart:async';
import 'dart:convert';
import 'dart:io';

class DnsDiagnosticResult {
  final bool hasRawIpInternet;
  final bool canResolveViaDoH;
  final List<String> resolvedIps;
  final String? errorMessage;

  DnsDiagnosticResult({
    required this.hasRawIpInternet,
    required this.canResolveViaDoH,
    required this.resolvedIps,
    this.errorMessage,
  });
}

class DnsResolverService {
  /// Test whether device has active internet access using raw IP literals (bypasses device DNS)
  static Future<bool> testRawIpInternet() async {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 4);

    try {
      // 1.1.1.1 is Cloudflare's public IP
      final request = await client.getUrl(Uri.parse('http://1.1.1.1'));
      final response = await request.close().timeout(const Duration(seconds: 4));
      return response.statusCode >= 200 && response.statusCode < 400;
    } catch (_) {
      try {
        // Fallback to Google public DNS IP 8.8.8.8
        final request = await client.getUrl(Uri.parse('http://8.8.8.8'));
        final response = await request.close().timeout(const Duration(seconds: 4));
        return response.statusCode >= 200 && response.statusCode < 400;
      } catch (_) {
        return false;
      }
    } finally {
      client.close();
    }
  }

  /// Resolve a hostname using DNS-over-HTTPS (DoH) over raw IP endpoints
  static Future<List<String>> resolveHostViaDoH(String host) async {
    final cleanHost = host.trim().toLowerCase();
    if (cleanHost.isEmpty) return [];

    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 5);
    // Ignore certificate mismatch when querying by raw IP
    client.badCertificateCallback = (cert, host, port) => true;

    try {
      // Query Cloudflare DoH via direct IP 1.1.1.1
      final uri = Uri.parse('https://1.1.1.1/dns-query?name=$cleanHost&type=A');
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/dns-json');
      final response = await request.close().timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final body = await response.transform(utf8.decoder).join();
        final json = jsonDecode(body) as Map<String, dynamic>;
        final answers = json['Answer'] as List<dynamic>?;
        if (answers != null && answers.isNotEmpty) {
          final ips = <String>[];
          for (final a in answers) {
            if (a is Map<String, dynamic> && a['type'] == 1 && a['data'] != null) {
              ips.add(a['data'] as String);
            }
          }
          if (ips.isNotEmpty) return ips;
        }
      }
    } catch (_) {
      // Fallback to Google DoH via raw IP 8.8.8.8
      try {
        final uri = Uri.parse('https://8.8.8.8/resolve?name=$cleanHost&type=A');
        final request = await client.getUrl(uri);
        final response = await request.close().timeout(const Duration(seconds: 5));
        if (response.statusCode == 200) {
          final body = await response.transform(utf8.decoder).join();
          final json = jsonDecode(body) as Map<String, dynamic>;
          final answers = json['Answer'] as List<dynamic>?;
          if (answers != null && answers.isNotEmpty) {
            final ips = <String>[];
            for (final a in answers) {
              if (a is Map<String, dynamic> && a['type'] == 1 && a['data'] != null) {
                ips.add(a['data'] as String);
              }
            }
            if (ips.isNotEmpty) return ips;
          }
        }
      } catch (_) {}
    } finally {
      client.close();
    }

    return [];
  }

  /// Run complete diagnostic for ERR_NAME_NOT_RESOLVED
  static Future<DnsDiagnosticResult> diagnoseDnsIssue(String urlOrHost) async {
    String host = urlOrHost;
    try {
      if (urlOrHost.contains('://')) {
        host = Uri.parse(urlOrHost).host;
      }
    } catch (_) {}

    final rawIpOk = await testRawIpInternet();
    final ips = await resolveHostViaDoH(host);

    return DnsDiagnosticResult(
      hasRawIpInternet: rawIpOk,
      canResolveViaDoH: ips.isNotEmpty,
      resolvedIps: ips,
    );
  }
}
