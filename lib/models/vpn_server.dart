class VpnServer {
  final String id;
  final String name;
  final String country;
  final String flag;
  final String host;
  final String ip;
  final int pingMs;
  final int loadPercent;
  final String protocol;

  const VpnServer({
    required this.id,
    required this.name,
    required this.country,
    required this.flag,
    required this.host,
    required this.ip,
    required this.pingMs,
    required this.loadPercent,
    this.protocol = 'WireGuard / Stealth DoH',
  });

  static const List<VpnServer> availableServers = [
    VpnServer(
      id: 'ch_zurich',
      name: 'Zurich Vault',
      country: 'Switzerland',
      flag: '🇨🇭',
      host: 'ch-zrh-01.secretvault.net',
      ip: '194.126.177.10',
      pingMs: 14,
      loadPercent: 22,
    ),
    VpnServer(
      id: 'is_reykjavik',
      name: 'Reykjavik Haven',
      country: 'Iceland',
      flag: '🇮🇸',
      host: 'is-rey-01.secretvault.net',
      ip: '185.112.146.5',
      pingMs: 28,
      loadPercent: 18,
    ),
    VpnServer(
      id: 'de_frankfurt',
      name: 'Frankfurt Core',
      country: 'Germany',
      flag: '🇩🇪',
      host: 'de-fra-02.secretvault.net',
      ip: '149.154.157.8',
      pingMs: 19,
      loadPercent: 35,
    ),
    VpnServer(
      id: 'jp_tokyo',
      name: 'Tokyo Cyber Node',
      country: 'Japan',
      flag: '🇯🇵',
      host: 'jp-tyo-03.secretvault.net',
      ip: '103.102.166.42',
      pingMs: 65,
      loadPercent: 41,
    ),
    VpnServer(
      id: 'us_ny',
      name: 'New York Guard',
      country: 'United States',
      flag: '🇺🇸',
      host: 'us-nyc-01.secretvault.net',
      ip: '198.51.100.89',
      pingMs: 44,
      loadPercent: 50,
    ),
    VpnServer(
      id: 'sg_singapore',
      name: 'Singapore Island Node',
      country: 'Singapore',
      flag: '🇸🇬',
      host: 'sg-sin-01.secretvault.net',
      ip: '139.180.200.12',
      pingMs: 52,
      loadPercent: 29,
    ),
  ];
}
