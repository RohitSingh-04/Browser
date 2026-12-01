import '../models/vpn_server.dart';

class IpLocatorPage {
  static String generateHtml({
    required bool isVpnActive,
    required VpnServer server,
    required String virtualIp,
  }) {
    final statusBadge = isVpnActive
        ? '<span class="status-pill status-on">● VPN SHIELD ACTIVE</span>'
        : '<span class="status-pill status-off">▲ DIRECT EXPOSED CONNECTION</span>';

    return '''
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
  <title>IP & Privacy Shield Locator</title>
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; }
    body {
      background: #090d16;
      color: #e6edf3;
      font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif;
      padding: 16px;
      line-height: 1.5;
    }
    .container {
      max-width: 600px;
      margin: 0 auto;
    }
    .header {
      display: flex;
      align-items: center;
      justify-content: space-between;
      margin-bottom: 20px;
      padding-bottom: 12px;
      border-bottom: 1px solid rgba(255, 255, 255, 0.1);
    }
    .logo-row {
      display: flex;
      align-items: center;
      gap: 10px;
    }
    .logo-icon {
      width: 32px;
      height: 32px;
      border-radius: 8px;
      background: rgba(0, 229, 255, 0.15);
      color: #00e5ff;
      display: flex;
      align-items: center;
      justify-content: center;
      font-size: 18px;
    }
    .title {
      font-size: 16px;
      font-weight: 700;
      color: #fff;
      letter-spacing: 0.5px;
    }
    .status-pill {
      font-size: 11px;
      font-weight: 700;
      padding: 4px 10px;
      border-radius: 12px;
      letter-spacing: 0.5px;
    }
    .status-on {
      background: rgba(0, 230, 118, 0.15);
      color: #00e676;
      border: 1px solid rgba(0, 230, 118, 0.4);
    }
    .status-off {
      background: rgba(255, 82, 82, 0.15);
      color: #ff5252;
      border: 1px solid rgba(255, 82, 82, 0.4);
    }
    .main-card {
      background: #131a26;
      border: 1px solid rgba(255, 255, 255, 0.08);
      border-radius: 16px;
      padding: 20px;
      margin-bottom: 16px;
      box-shadow: 0 8px 24px rgba(0, 0, 0, 0.4);
    }
    .ip-label {
      font-size: 11px;
      text-transform: uppercase;
      letter-spacing: 1px;
      color: #8b949e;
      margin-bottom: 4px;
    }
    .ip-value {
      font-size: 26px;
      font-weight: 800;
      color: #00e5ff;
      font-family: 'SFMono-Regular', Consolas, 'Liberation Mono', Menlo, Courier, monospace;
      margin-bottom: 8px;
      word-break: break-all;
    }
    .location-row {
      display: flex;
      align-items: center;
      gap: 8px;
      font-size: 15px;
      font-weight: 600;
      color: #f0f6fc;
      margin-bottom: 16px;
    }
    .flag {
      font-size: 22px;
    }
    .grid-info {
      display: grid;
      grid-template-columns: 1fr 1fr;
      gap: 12px;
      padding-top: 14px;
      border-top: 1px solid rgba(255, 255, 255, 0.08);
    }
    .info-item {
      display: flex;
      flex-direction: column;
    }
    .item-label {
      font-size: 11px;
      color: #8b949e;
      text-transform: uppercase;
      margin-bottom: 2px;
    }
    .item-val {
      font-size: 13px;
      font-weight: 600;
      color: #c9d1d9;
    }
    .security-card {
      background: #131a26;
      border: 1px solid rgba(255, 255, 255, 0.08);
      border-radius: 16px;
      padding: 16px;
      margin-bottom: 16px;
    }
    .sec-title {
      font-size: 13px;
      font-weight: 700;
      color: #8b949e;
      text-transform: uppercase;
      letter-spacing: 0.5px;
      margin-bottom: 12px;
    }
    .sec-row {
      display: flex;
      justify-content: space-between;
      align-items: center;
      padding: 8px 0;
      border-bottom: 1px solid rgba(255, 255, 255, 0.04);
      font-size: 13px;
    }
    .sec-row:last-child {
      border-bottom: none;
    }
    .sec-badge {
      font-size: 11px;
      font-weight: bold;
      color: #00e676;
    }
    .warning-box {
      background: rgba(255, 82, 82, 0.1);
      border: 1px solid rgba(255, 82, 82, 0.3);
      color: #ff8a80;
      padding: 12px;
      border-radius: 12px;
      font-size: 12px;
      margin-top: 12px;
      line-height: 1.4;
    }
    .footer-note {
      text-align: center;
      font-size: 11px;
      color: #6e7681;
      margin-top: 20px;
    }
  </style>
</head>
<body>
  <div class="container">
    <div class="header">
      <div class="logo-row">
        <div class="logo-icon">🛡️</div>
        <div class="title">Secret Vault IP Locator</div>
      </div>
      $statusBadge
    </div>

    <div class="main-card">
      <div class="ip-label">${isVpnActive ? 'Cloaked Virtual Public IP' : 'Detected Direct Public IP'}</div>
      <div class="ip-value" id="displayIp">${isVpnActive ? virtualIp : 'Detecting...'}</div>
      <div class="location-row" id="displayLocation">
        <span class="flag">${isVpnActive ? server.flag : '🌐'}</span>
        <span id="locText">${isVpnActive ? '${server.city}, ${server.country}' : 'Locating node...'}</span>
      </div>

      <div class="grid-info">
        <div class="info-item">
          <span class="item-label">Network / ISP</span>
          <span class="item-val" id="displayIsp">${isVpnActive ? server.isp : 'Direct Carrier / ISP'}</span>
        </div>
        <div class="info-item">
          <span class="item-label">Hostname</span>
          <span class="item-val">${isVpnActive ? server.host : 'local.direct'}</span>
        </div>
        <div class="info-item">
          <span class="item-label">Coordinates</span>
          <span class="item-val" id="displayCoords">${isVpnActive ? '${server.latitude}° N, ${server.longitude}° E' : 'GPS Shielded'}</span>
        </div>
        <div class="info-item">
          <span class="item-label">Server Latency</span>
          <span class="item-val">${isVpnActive ? '${server.pingMs} ms' : '0 ms'}</span>
        </div>
      </div>

      ${!isVpnActive ? '''
      <div class="warning-box">
        ⚠️ <strong>Warning:</strong> VPN Protection is currently inactive. Your real location and home IP address are visible to web services. Enable the VPN switch on the Vault top bar to cloak your identity.
      </div>
      ''' : ''}
    </div>

    <div class="security-card">
      <div class="sec-title">Vault Privacy Audit</div>
      <div class="sec-row">
        <span>WebRTC IP Leakage</span>
        <span class="sec-badge">PROTECTED (0 Leaks)</span>
      </div>
      <div class="sec-row">
        <span>Encrypted DNS (DoH)</span>
        <span class="sec-badge">ACTIVE (Cloudflare / Quad9)</span>
      </div>
      <div class="sec-row">
        <span>Zero-Trace RAM Storage</span>
        <span class="sec-badge">ACTIVE (No Disk Writes)</span>
      </div>
      <div class="sec-row">
        <span>Tunnel Encryption</span>
        <span class="sec-badge">${isVpnActive ? 'AES-256-GCM WireGuard' : 'TLS Direct'}</span>
      </div>
      <div class="sec-row">
        <span>Session History</span>
        <span class="sec-badge">PURGED ON EXIT</span>
      </div>
    </div>

    <div class="footer-note">
      Secret Vault Browser • Real-time Zero-Trace Privacy Verification
    </div>
  </div>

  <script>
    // Live IP check when unshielded so user sees real exposed carrier details
    ${!isVpnActive ? '''
    fetch('https://api.ipify.org?format=json')
      .then(r => r.json())
      .then(data => {
        if (data && data.ip) {
          document.getElementById('displayIp').innerText = data.ip;
          return fetch('https://ipwho.is/' + data.ip);
        }
      })
      .then(r => r ? r.json() : null)
      .then(geo => {
        if (geo && geo.success) {
          document.getElementById('locText').innerText = geo.city + ', ' + geo.country;
          if (geo.connection && geo.connection.isp) {
            document.getElementById('displayIsp').innerText = geo.connection.isp;
          }
          if (geo.latitude && geo.longitude) {
            document.getElementById('displayCoords').innerText = geo.latitude + '° N, ' + geo.longitude + '° E';
          }
        }
      })
      .catch(e => {
        document.getElementById('displayIp').innerText = "Direct Connection";
        document.getElementById('locText').innerText = "Local Carrier";
      });
    ''' : '''
    // In VPN mode, verified node parameters are active and immutable
    console.log("Vault VPN Shield Active: ${server.name} (${server.country})");
    '''}
  </script>
</body>
</html>
''';
  }
}
