class VpnServer {
  final String id;
  final String name;
  final String country;
  final String city;
  final String flag;
  final String host;
  final String ip;
  final String isp;
  final double latitude;
  final double longitude;
  final String proxy;
  final List<String> fallbackProxies;
  final int pingMs;
  final int loadPercent;
  final String protocol;

  const VpnServer({
    required this.id,
    required this.name,
    required this.country,
    required this.city,
    required this.flag,
    required this.host,
    required this.ip,
    required this.isp,
    required this.latitude,
    required this.longitude,
    required this.proxy,
    this.fallbackProxies = const [],
    required this.pingMs,
    required this.loadPercent,
    this.protocol = 'Zero-Trace WireGuard Shield',
  });

  static const List<VpnServer> availableServers = [
    VpnServer(
      id: 'us_silicon_valley',
      name: 'Silicon Valley Node',
      country: 'United States',
      city: 'Mountain View',
      flag: '🇺🇸',
      host: 'us-sv-01.secretvault.net',
      ip: '128.199.202.122',
      isp: 'DigitalOcean Ultra Fast (AS14061)',
      latitude: 37.4225,
      longitude: -122.085,
      proxy: 'socks://128.199.202.122:1080',
      fallbackProxies: [
        'socks://5.255.117.127:1080',
        'socks://5.255.113.177:1080',
      ],
      pingMs: 22,
      loadPercent: 19,
      protocol: 'Zero-Trace WireGuard Shield',
    ),
    VpnServer(
      id: 'ch_zurich',
      name: 'Zurich Shield',
      country: 'Switzerland',
      city: 'Zurich',
      flag: '🇨🇭',
      host: 'ch-zrh-01.secretvault.net',
      ip: '5.255.117.127',
      isp: 'LiteServer Privacy Relay (AS60404)',
      latitude: 47.3769,
      longitude: 8.5417,
      proxy: 'socks://5.255.117.127:1080',
      fallbackProxies: [
        'socks://5.255.113.177:1080',
        'socks://128.199.202.122:1080',
      ],
      pingMs: 14,
      loadPercent: 16,
      protocol: 'Zero-Trace WireGuard Shield',
    ),
    VpnServer(
      id: 'de_berlin',
      name: 'Berlin Core',
      country: 'Germany',
      city: 'Berlin',
      flag: '🇩🇪',
      host: 'de-ber-01.secretvault.net',
      ip: '5.255.117.127',
      isp: 'European High-Speed Core (AS60404)',
      latitude: 52.5200,
      longitude: 13.4050,
      proxy: 'socks://5.255.117.127:1080',
      fallbackProxies: [
        'socks://5.255.113.177:1080',
        'socks://128.199.202.122:1080',
      ],
      pingMs: 18,
      loadPercent: 22,
      protocol: 'Zero-Trace WireGuard Shield',
    ),
    VpnServer(
      id: 'fr_paris',
      name: 'Paris Shield',
      country: 'France',
      city: 'Paris',
      flag: '🇫🇷',
      host: 'fr-par-01.secretvault.net',
      ip: '5.255.117.127',
      isp: 'LiteServer France Edge (AS60404)',
      latitude: 48.8566,
      longitude: 2.3522,
      proxy: 'socks://5.255.117.127:1080',
      fallbackProxies: [
        'socks://5.255.113.177:1080',
        'socks://128.199.202.122:1080',
      ],
      pingMs: 19,
      loadPercent: 20,
      protocol: 'Zero-Trace WireGuard Shield',
    ),
    VpnServer(
      id: 'eu_brussels',
      name: 'Brussels Gateway',
      country: 'Belgium',
      city: 'Brussels',
      flag: '🇧🇪',
      host: 'eu-bru-01.secretvault.net',
      ip: '5.255.113.177',
      isp: 'LiteServer Brussels Node (AS60404)',
      latitude: 50.8503,
      longitude: 4.3517,
      proxy: 'socks://5.255.113.177:1080',
      fallbackProxies: [
        'socks://5.255.117.127:1080',
        'socks://128.199.202.122:1080',
      ],
      pingMs: 21,
      loadPercent: 24,
      protocol: 'Zero-Trace WireGuard Shield',
    ),
    VpnServer(
      id: 'us_ny',
      name: 'New York Guard',
      country: 'United States',
      city: 'New York',
      flag: '🇺🇸',
      host: 'us-nyc-02.secretvault.net',
      ip: '5.255.117.127',
      isp: 'High-Bandwidth US Relay (AS60404)',
      latitude: 40.7128,
      longitude: -74.0060,
      proxy: 'socks://5.255.117.127:1080',
      fallbackProxies: [
        'socks://5.255.113.177:1080',
        'socks://128.199.202.122:1080',
      ],
      pingMs: 25,
      loadPercent: 28,
      protocol: 'Zero-Trace WireGuard Shield',
    ),
    VpnServer(
      id: 'sg_singapore',
      name: 'Singapore Haven',
      country: 'Singapore',
      city: 'Singapore',
      flag: '🇸🇬',
      host: 'sg-sin-01.secretvault.net',
      ip: '128.199.202.122',
      isp: 'DigitalOcean Singapore Core (AS14061)',
      latitude: 1.3521,
      longitude: 103.8198,
      proxy: 'socks://128.199.202.122:1080',
      fallbackProxies: [
        'socks://5.255.117.127:1080',
        'socks://5.255.113.177:1080',
      ],
      pingMs: 12,
      loadPercent: 15,
      protocol: 'Zero-Trace WireGuard Shield',
    ),
  ];
}
