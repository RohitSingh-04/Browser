import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/quick_link.dart';
import '../models/vpn_server.dart';
import '../models/wallpaper_item.dart';
import '../services/vpn_service.dart';
import '../services/stealth_storage_service.dart';
import 'add_edit_link_dialog.dart';
import 'stealth_passcode_dialog.dart';
import 'vpn_modal.dart';
import 'wallpaper_dialog.dart';

class CosmicParticle {
  Offset position;
  Offset velocity;
  Color color;
  double radius;
  double alpha;
  final double decay;

  CosmicParticle({
    required this.position,
    required this.velocity,
    required this.color,
    required this.radius,
    required this.alpha,
    required this.decay,
  });
}

class CosmicRipple {
  Offset center;
  double radius;
  double maxRadius;
  double alpha;
  Color color;

  CosmicRipple({
    required this.center,
    required this.radius,
    required this.maxRadius,
    required this.alpha,
    required this.color,
  });
}

class CosmicPainter extends CustomPainter {
  final List<CosmicParticle> particles;
  final List<CosmicRipple> ripples;

  CosmicPainter({required this.particles, required this.ripples});

  @override
  void paint(Canvas canvas, Size size) {
    for (final r in ripples) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = r.color.withValues(alpha: r.alpha.clamp(0.0, 1.0));
      canvas.drawCircle(r.center, r.radius, paint);
    }

    for (final p in particles) {
      final paint = Paint()
        ..style = PaintingStyle.fill
        ..color = p.color.withValues(alpha: p.alpha.clamp(0.0, 1.0));
      canvas.drawCircle(p.position, p.radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CosmicPainter oldDelegate) => true;
}

class SecretHomeView extends StatefulWidget {
  final VpnServiceManager vpnManager;
  final StealthStorageService storage;
  final Function(String) onSearchOrNavigate;
  final VoidCallback onLockVault;
  final VoidCallback onNukeSession;

  const SecretHomeView({
    super.key,
    required this.vpnManager,
    required this.storage,
    required this.onSearchOrNavigate,
    required this.onLockVault,
    required this.onNukeSession,
  });

  @override
  State<SecretHomeView> createState() => _SecretHomeViewState();
}

class _SecretHomeViewState extends State<SecretHomeView> with TickerProviderStateMixin {
  late List<QuickLink> _links;
  final TextEditingController _searchController = TextEditingController();
  final TransformationController _wallpaperTransformController = TransformationController();
  bool _isZenWallpaperMode = false;

  // Camera & Zoom Animation
  late AnimationController _zoomAnimController;
  late Animation<Matrix4> _zoomAnimation;

  // Radar reticle pulse animation
  late AnimationController _pulseAnimController;

  // Interactive Stardust Particle system
  late AnimationController _particleAnimController;
  final List<CosmicParticle> _particles = [];
  final List<CosmicRipple> _ripples = [];
  bool _enableStardust = true;
  int _pointerThrottle = 0;

  // Active VPN target lock
  Offset? _targetReticlePosition;
  bool _isReticleVisible = false;

  // Localized circular zoom lens (200px radius) for home wallpaper touch & hover
  late AnimationController _touchZoomAnimController;
  late Animation<double> _touchZoomAnimation;
  Offset? _lensPos;

  @override
  void initState() {
    super.initState();
    _links = widget.storage.getPersonalizedLinks();

    _touchZoomAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    _touchZoomAnimation = CurvedAnimation(
      parent: _touchZoomAnimController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    _zoomAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    )..addListener(() {
        _wallpaperTransformController.value = _zoomAnimation.value;
      });
    _zoomAnimation = Matrix4Tween(
      begin: Matrix4.identity(),
      end: Matrix4.identity(),
    ).animate(_zoomAnimController);

    _pulseAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    _particleAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 16),
    )..addListener(_updateParticles);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _wallpaperTransformController.dispose();
    _zoomAnimController.dispose();
    _pulseAnimController.dispose();
    _particleAnimController.dispose();
    _touchZoomAnimController.dispose();
    super.dispose();
  }

  void _saveLinks() {
    widget.storage.savePersonalizedLinks(_links);
    setState(() {});
  }

  void _addNewLink() {
    showDialog(
      context: context,
      builder: (context) => AddEditLinkDialog(
        onSave: (newLink) {
          _links.add(newLink);
          _saveLinks();
        },
      ),
    );
  }

  void _editLink(int index) {
    showDialog(
      context: context,
      builder: (context) => AddEditLinkDialog(
        linkToEdit: _links[index],
        onSave: (updated) {
          _links[index] = updated;
          _saveLinks();
        },
      ),
    );
  }

  void _deleteLink(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF161B22),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Shortcut?', style: TextStyle(color: Colors.white)),
        content: Text(
          'Remove "${_links[index].title}" from your personalized bookmarks?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _links.removeAt(index);
              });
              _saveLinks();
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _openVpnSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => VpnModalSheet(
        vpnManager: widget.vpnManager,
        onCheckIp: (url) {
          widget.onSearchOrNavigate(url);
        },
      ),
    );
  }

  void _openPasscodeDialog() {
    showDialog(
      context: context,
      builder: (context) => StealthPasscodeDialog(
        storage: widget.storage,
        onPasscodeChanged: () {},
      ),
    );
  }

  void _openWallpaperDialog() {
    showDialog(
      context: context,
      builder: (context) => WallpaperSettingsDialog(
        storage: widget.storage,
        onWallpaperChanged: () {
          _resetZoom();
          setState(() {});
        },
      ),
    );
  }

  void _animateTransformTo(Matrix4 targetMatrix, {Duration duration = const Duration(milliseconds: 450)}) {
    _zoomAnimation = Matrix4Tween(
      begin: _wallpaperTransformController.value,
      end: targetMatrix,
    ).animate(CurvedAnimation(
      parent: _zoomAnimController,
      curve: Curves.easeOutCubic,
    ));
    _zoomAnimController.duration = duration;
    _zoomAnimController.reset();
    _zoomAnimController.forward();
  }

  void _resetZoom() {
    _animateTransformTo(Matrix4.identity());
    setState(() {
      _isReticleVisible = false;
    });
  }

  Offset _getNodeFocalPoint(Size viewportSize, VpnServer server, String wallpaperPath) {
    final width = viewportSize.width;
    final height = viewportSize.height;

    if (wallpaperPath == 'assets/images/earth.jpg') {
      // Apollo 17 Earth Globe: Geometrically calibrated spherical node points
      switch (server.id) {
        case 'us_silicon_valley':
          return Offset(width * 0.28, height * 0.38);
        case 'us_ny':
          return Offset(width * 0.35, height * 0.37);
        case 'ch_zurich':
          return Offset(width * 0.50, height * 0.32);
        case 'de_berlin':
          return Offset(width * 0.53, height * 0.30);
        case 'fr_paris':
          return Offset(width * 0.47, height * 0.33);
        case 'eu_brussels':
          return Offset(width * 0.49, height * 0.31);
        case 'sg_singapore':
          return Offset(width * 0.74, height * 0.52);
        default:
          return Offset(width * 0.50, height * 0.36);
      }
    } else if (wallpaperPath == 'assets/images/earth_night.jpg') {
      // Earth Night Lights: Major city light clusters & continental power grids
      switch (server.id) {
        case 'us_silicon_valley':
          return Offset(width * 0.24, height * 0.42);
        case 'us_ny':
          return Offset(width * 0.32, height * 0.40);
        case 'ch_zurich':
          return Offset(width * 0.52, height * 0.38);
        case 'de_berlin':
          return Offset(width * 0.56, height * 0.35);
        case 'fr_paris':
          return Offset(width * 0.49, height * 0.38);
        case 'eu_brussels':
          return Offset(width * 0.51, height * 0.36);
        case 'sg_singapore':
          return Offset(width * 0.78, height * 0.56);
        default:
          return Offset(width * 0.50, height * 0.42);
      }
    } else if (wallpaperPath == 'assets/images/deep_space.jpg') {
      // Deep Space: Cosmic Relays & Observatories across nebulae & starfields
      switch (server.id) {
        case 'ch_zurich':
          return Offset(width * 0.52, height * 0.46);
        case 'us_silicon_valley':
          return Offset(width * 0.28, height * 0.26);
        case 'de_berlin':
          return Offset(width * 0.72, height * 0.32);
        case 'fr_paris':
          return Offset(width * 0.36, height * 0.64);
        case 'eu_brussels':
          return Offset(width * 0.32, height * 0.46);
        case 'us_ny':
          return Offset(width * 0.44, height * 0.28);
        case 'sg_singapore':
          return Offset(width * 0.74, height * 0.68);
        default:
          return Offset(width * 0.50, height * 0.45);
      }
    } else if (wallpaperPath == 'cyber_grid') {
      // Cyber Grid: Matrix Nexus Junctions
      switch (server.id) {
        case 'ch_zurich':
          return Offset(width * 0.50, height * 0.42);
        case 'us_silicon_valley':
          return Offset(width * 0.25, height * 0.32);
        case 'de_berlin':
          return Offset(width * 0.75, height * 0.32);
        case 'fr_paris':
          return Offset(width * 0.35, height * 0.58);
        case 'eu_brussels':
          return Offset(width * 0.65, height * 0.58);
        case 'us_ny':
          return Offset(width * 0.28, height * 0.48);
        case 'sg_singapore':
          return Offset(width * 0.50, height * 0.70);
        default:
          return Offset(width * 0.50, height * 0.45);
      }
    } else {
      // Custom wallpaper / URL: Dynamically distributed geometric nodes
      final hash = server.id.hashCode.abs();
      final angle = (hash % 360) * (math.pi / 180.0);
      final radiusX = width * 0.26;
      final radiusY = height * 0.22;
      return Offset(
        (width / 2.0) + math.cos(angle) * radiusX,
        (height / 2.0) + math.sin(angle) * radiusY,
      );
    }
  }

  String _getNodeSubLabel(VpnServer server, String wallpaperPath) {
    if (wallpaperPath == 'assets/images/earth.jpg') {
      return '${server.city} [ACTIVE NODE]';
    } else if (wallpaperPath == 'assets/images/earth_night.jpg') {
      return '${server.city} [NIGHT GRID]';
    } else if (wallpaperPath == 'assets/images/deep_space.jpg') {
      switch (server.id) {
        case 'ch_zurich':
          return 'Zurich • Orion Relay';
        case 'us_silicon_valley':
          return 'SV • Pleiades Cluster';
        case 'de_berlin':
          return 'Berlin • Kepler Link';
        case 'fr_paris':
          return 'Paris • Andromeda Void';
        case 'eu_brussels':
          return 'Brussels • Centauri Array';
        case 'us_ny':
          return 'NY • Hubble Outpost';
        case 'sg_singapore':
          return 'SG • Cygnus Gateway';
        default:
          return '${server.city} • Space Relay';
      }
    } else if (wallpaperPath == 'cyber_grid') {
      switch (server.id) {
        case 'ch_zurich':
          return 'Zurich • Matrix Core';
        case 'us_silicon_valley':
          return 'SV • Silicon Hub 02';
        case 'de_berlin':
          return 'Berlin • Digital Core';
        case 'fr_paris':
          return 'Paris • Bastion 04';
        case 'eu_brussels':
          return 'Brussels • Crossway 05';
        case 'us_ny':
          return 'NY • Quantum Nexus';
        case 'sg_singapore':
          return 'SG • Cyber Gateway';
        default:
          return '${server.city} • Matrix Nexus';
      }
    } else {
      return '${server.city} • Privacy Shield';
    }
  }

  void _focusVpnNode(Size viewportSize) {
    final server = widget.vpnManager.currentServer;
    final currentWallpaper = widget.storage.getWallpaperPath();

    final focalPoint = _getNodeFocalPoint(viewportSize, server, currentWallpaper);
    final focalX = focalPoint.dx;
    final focalY = focalPoint.dy;

    const targetScale = 2.8;
    final tx = (viewportSize.width / 2.0) - (focalX * targetScale);
    final ty = (viewportSize.height / 2.0) - (focalY * targetScale);

    final minTx = viewportSize.width * (1.0 - targetScale);
    final minTy = viewportSize.height * (1.0 - targetScale);
    final clampedTx = tx.clamp(minTx, 0.0);
    final clampedTy = ty.clamp(minTy, 0.0);

    final target = Matrix4.identity()
      ..translate(clampedTx, clampedTy)
      ..scale(targetScale);

    _animateTransformTo(target, duration: const Duration(milliseconds: 650));
    setState(() {
      _targetReticlePosition = Offset(focalX, focalY);
      _isReticleVisible = true;
    });
  }

  void _handleDoubleTapZoom(TapDownDetails details) {
    final currentScale = _wallpaperTransformController.value.getMaxScaleOnAxis();
    if (currentScale > 1.25) {
      _resetZoom();
    } else {
      const targetScale = 2.8;
      final focal = details.localPosition;
      final x = -focal.dx * (targetScale - 1);
      final y = -focal.dy * (targetScale - 1);
      final target = Matrix4.identity()
        ..translate(x, y)
        ..scale(targetScale);
      _animateTransformTo(target);
    }
  }

  void _handlePointerDown(Offset pos) {
    if (!_enableStardust || !_isZenWallpaperMode) return;
    _spawnParticles(pos, count: 8);
    _spawnRipple(pos);
  }

  void _handlePointerMove(Offset pos) {
    if (!_enableStardust || !_isZenWallpaperMode) return;
    _pointerThrottle++;
    if (_pointerThrottle % 4 == 0) {
      _spawnParticles(pos, count: 2);
    }
  }

  void _spawnParticles(Offset pos, {int count = 6}) {
    final random = math.Random();
    final colors = [
      Colors.cyanAccent,
      Colors.lightBlueAccent,
      const Color(0xFF00E676),
      Colors.amberAccent,
      Colors.white,
    ];

    for (int i = 0; i < count; i++) {
      final angle = random.nextDouble() * 2 * math.pi;
      final speed = 0.8 + random.nextDouble() * 2.5;
      _particles.add(
        CosmicParticle(
          position: pos,
          velocity: Offset(math.cos(angle) * speed, math.sin(angle) * speed),
          color: colors[random.nextInt(colors.length)],
          radius: 1.5 + random.nextDouble() * 2.2,
          alpha: 0.9,
          decay: 0.02 + random.nextDouble() * 0.03,
        ),
      );
    }

    if (!_particleAnimController.isAnimating) {
      _particleAnimController.repeat();
    }
  }

  void _spawnRipple(Offset pos) {
    final random = math.Random();
    _ripples.add(
      CosmicRipple(
        center: pos,
        radius: 4.0,
        maxRadius: 35.0 + random.nextDouble() * 20.0,
        alpha: 0.85,
        color: Colors.cyanAccent,
      ),
    );

    if (!_particleAnimController.isAnimating) {
      _particleAnimController.repeat();
    }
  }

  void _updateParticles() {
    if (_particles.isEmpty && _ripples.isEmpty) {
      if (_particleAnimController.isAnimating) {
        _particleAnimController.stop();
      }
      return;
    }

    for (final p in _particles) {
      p.position += p.velocity;
      p.alpha -= p.decay;
    }
    _particles.removeWhere((p) => p.alpha <= 0.0);

    for (final r in _ripples) {
      r.radius += 2.2;
      r.alpha -= 0.035;
    }
    _ripples.removeWhere((r) => r.alpha <= 0.0 || r.radius >= r.maxRadius);

    setState(() {});
  }

  Widget _buildSatelliteReticle() {
    final server = widget.vpnManager.currentServer;
    return AnimatedBuilder(
      animation: _pulseAnimController,
      builder: (context, _) {
        final pulseValue = _pulseAnimController.value;
        return SizedBox(
          width: 80,
          height: 80,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // Outer radar pulse ring
              Container(
                width: 20 + (pulseValue * 55),
                height: 20 + (pulseValue * 55),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.cyanAccent.withValues(alpha: (1.0 - pulseValue) * 0.75),
                    width: 1.5,
                  ),
                ),
              ),
              // Inner radar center
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.cyanAccent.withValues(alpha: 0.2),
                  border: Border.all(color: Colors.cyanAccent, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.cyanAccent.withValues(alpha: 0.6),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(Icons.my_location_rounded, color: Colors.cyanAccent, size: 14),
                ),
              ),
              // Floating Node Label Card
              Positioned(
                top: 48,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0D1117).withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.6)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.8),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(server.flag, style: const TextStyle(fontSize: 12)),
                      const SizedBox(width: 4),
                      Text(
                        _getNodeSubLabel(server, widget.storage.getWallpaperPath()),
                        style: const TextStyle(
                          color: Colors.cyanAccent,
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildZenTelemetryHud() {
    return AnimatedBuilder(
      animation: _wallpaperTransformController,
      builder: (context, _) {
        final currentScale = _wallpaperTransformController.value.getMaxScaleOnAxis();
        final server = widget.vpnManager.currentServer;

        return ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF0D1117).withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Colors.cyanAccent.withValues(alpha: 0.35),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.cyanAccent.withValues(alpha: 0.1),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.cyanAccent.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.satellite_alt_rounded,
                      color: Colors.cyanAccent,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(server.flag, style: const TextStyle(fontSize: 13)),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '${server.city.toUpperCase()} ORBIT',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'LAT: ${server.latitude.toStringAsFixed(2)}° • LNG: ${server.longitude.toStringAsFixed(2)}° • ZOOM: ${currentScale.toStringAsFixed(1)}x',
                          style: const TextStyle(
                            color: Colors.cyanAccent,
                            fontSize: 9.5,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      setState(() {
                        _enableStardust = !_enableStardust;
                        if (!_enableStardust) {
                          _particles.clear();
                          _ripples.clear();
                        }
                      });
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        color: _enableStardust
                            ? Colors.cyanAccent.withValues(alpha: 0.2)
                            : Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _enableStardust
                              ? Colors.cyanAccent.withValues(alpha: 0.6)
                              : Colors.white24,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            color: _enableStardust ? Colors.cyanAccent : Colors.white54,
                            size: 13,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _enableStardust ? 'STARDUST ON' : 'STARDUST OFF',
                            style: TextStyle(
                              color: _enableStardust ? Colors.cyanAccent : Colors.white54,
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildZenBottomBar() {
    final String currentPath = widget.storage.getWallpaperPath();
    final List<WallpaperItem> wallpapers = widget.storage.getWallpapers();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Atmosphere Switcher Carousel (dynamically rendered from saved wallpapers)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: wallpapers.map((wp) {
              IconData icon = Icons.image_rounded;
              if (wp.path == 'assets/images/earth.jpg') {
                icon = Icons.wb_sunny_rounded;
              } else if (wp.path == 'assets/images/earth_night.jpg') {
                icon = Icons.nights_stay_rounded;
              } else if (wp.path == 'assets/images/deep_space.jpg') {
                icon = Icons.flare_rounded;
              } else if (wp.path == 'cyber_grid') {
                icon = Icons.grid_view_rounded;
              }
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _buildAtmospherePill(
                  title: wp.title,
                  path: wp.path,
                  icon: icon,
                  isSelected: currentPath == wp.path,
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 12),

        // Action Buttons Row (Reset Zoom, Focus VPN Node, Exit Full View)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton.icon(
              onPressed: _resetZoom,
              icon: const Icon(Icons.restart_alt_rounded, size: 16),
              label: const Text('Reset View'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF161B22).withValues(alpha: 0.85),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                ),
              ),
            ),
            const SizedBox(width: 8),

            ElevatedButton.icon(
              onPressed: () {
                final size = MediaQuery.of(context).size;
                _focusVpnNode(size);
              },
              icon: const Icon(Icons.gps_fixed_rounded, size: 16, color: Colors.cyanAccent),
              label: const Text('Focus VPN Node'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F1E2E).withValues(alpha: 0.9),
                foregroundColor: Colors.cyanAccent,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: Colors.cyanAccent, width: 1.2),
                ),
                shadowColor: Colors.cyanAccent.withValues(alpha: 0.35),
                elevation: 4,
              ),
            ),
            const SizedBox(width: 8),

            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _isZenWallpaperMode = false;
                  _isReticleVisible = false;
                });
              },
              icon: const Icon(Icons.close_rounded, size: 16),
              label: const Text('Exit'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.18),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAtmospherePill({
    required String title,
    required String path,
    required IconData icon,
    required bool isSelected,
  }) {
    return InkWell(
      onTap: () async {
        await widget.storage.setWallpaperPath(path);
        _resetZoom();
        setState(() {});
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.cyanAccent.withValues(alpha: 0.22)
              : const Color(0xFF161B22).withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? Colors.cyanAccent
                : Colors.white.withValues(alpha: 0.15),
            width: isSelected ? 1.5 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.cyanAccent.withValues(alpha: 0.35),
                    blurRadius: 8,
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? Colors.cyanAccent : Colors.white70,
            ),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.cyanAccent : Colors.white70,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRawWallpaper({required double width, required double height}) {
    final path = widget.storage.getWallpaperPath();
    if (path == 'cyber_grid') {
      return Container(
        width: width,
        height: height,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0F2027), Color(0xFF203A43), Color(0xFF2C5364)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      );
    } else if (path.startsWith('http://') || path.startsWith('https://')) {
      return Image.network(
        path,
        width: width,
        height: height,
        fit: BoxFit.cover,
        alignment: Alignment.center,
        errorBuilder: (context, error, stackTrace) => Image.asset(
          'assets/images/earth.jpg',
          width: width,
          height: height,
          fit: BoxFit.cover,
        ),
      );
    } else if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        width: width,
        height: height,
        fit: BoxFit.cover,
        alignment: Alignment.center,
        errorBuilder: (context, error, stackTrace) => Image.asset(
          'assets/images/earth.jpg',
          width: width,
          height: height,
          fit: BoxFit.cover,
        ),
      );
    } else {
      // Local device file path
      try {
        final file = File(path);
        if (file.existsSync()) {
          return Image.file(
            file,
            width: width,
            height: height,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            errorBuilder: (context, error, stackTrace) => Image.asset(
              'assets/images/earth.jpg',
              width: width,
              height: height,
              fit: BoxFit.cover,
            ),
          );
        }
      } catch (_) {}
      return Image.asset(
        'assets/images/earth.jpg',
        width: width,
        height: height,
        fit: BoxFit.cover,
      );
    }
  }

  Widget _buildWallpaperBackground() {
    final overlay = widget.storage.getWallpaperOverlay();
    final blur = widget.storage.getWallpaperBlur();
    final lensRadius = widget.storage.getZoomRadius();

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenW = constraints.maxWidth;
        final screenH = constraints.maxHeight;

        if (_isZenWallpaperMode) {
          return Stack(
            fit: StackFit.expand,
            children: [
              Listener(
                onPointerDown: (e) => _handlePointerDown(e.localPosition),
                onPointerMove: (e) => _handlePointerMove(e.localPosition),
                child: GestureDetector(
                  onDoubleTapDown: _handleDoubleTapZoom,
                  child: InteractiveViewer(
                    transformationController: _wallpaperTransformController,
                    minScale: 1.0,
                    maxScale: 6.0,
                    panEnabled: true,
                    scaleEnabled: true,
                    clipBehavior: Clip.none,
                    child: SizedBox.expand(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _buildRawWallpaper(width: screenW, height: screenH),
                          if (_isReticleVisible && _targetReticlePosition != null)
                            Positioned(
                              left: _targetReticlePosition!.dx - 40,
                              top: _targetReticlePosition!.dy - 40,
                              child: _buildSatelliteReticle(),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (blur > 0.1)
                BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                  child: Container(color: Colors.transparent),
                ),
              IgnorePointer(
                child: Container(
                  color: Colors.black.withValues(alpha: overlay * 0.25),
                ),
              ),
              if (_enableStardust && (_particles.isNotEmpty || _ripples.isNotEmpty))
                IgnorePointer(
                  child: CustomPaint(
                    painter: CosmicPainter(
                      particles: _particles,
                      ripples: _ripples,
                    ),
                  ),
                ),
            ],
          );
        } else {
          // Localized circular zoom lens: only the circle of radius lensRadius (default 200px) is magnified.
          // The rest of the wallpaper is completely untouched at 1.0x scale.
          // IMPORTANT: The magnifying lens is rendered ON TOP of the dark overlay so that the
          // zoomed image inside is 100% transparent and crystal-clear with zero tint (NO blue or black tint)!
          final double zoomScale = widget.storage.getZoomPercentage() / 100.0;

          return Listener(
            onPointerDown: (e) {
              setState(() {
                _lensPos = e.localPosition;
              });
              _touchZoomAnimController.forward();
              _handlePointerDown(e.localPosition);
            },
            onPointerMove: (e) {
              setState(() {
                _lensPos = e.localPosition;
              });
              _handlePointerMove(e.localPosition);
            },
            onPointerUp: (_) {
              _touchZoomAnimController.reverse();
            },
            onPointerCancel: (_) {
              _touchZoomAnimController.reverse();
            },
            child: MouseRegion(
              onHover: (e) {
                setState(() {
                  _lensPos = e.localPosition;
                });
                _touchZoomAnimController.forward();
              },
              onExit: (_) {
                _touchZoomAnimController.reverse();
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Layer 1: Base unscaled wallpaper (1.0x)
                  SizedBox.expand(
                    child: _buildRawWallpaper(width: screenW, height: screenH),
                  ),

                  // Layer 2: Wallpaper blur if configured
                  if (blur > 0.1)
                    BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                      child: Container(color: Colors.transparent),
                    ),

                  // Layer 3: Wallpaper darkness overlay (behind the lens so lens stays transparent!)
                  IgnorePointer(
                    child: Container(
                      color: Colors.black.withValues(alpha: overlay),
                    ),
                  ),

                  // Layer 4: Cosmic stardust & ripples
                  if (_enableStardust && (_particles.isNotEmpty || _ripples.isNotEmpty))
                    IgnorePointer(
                      child: CustomPaint(
                        painter: CosmicPainter(
                          particles: _particles,
                          ripples: _ripples,
                        ),
                      ),
                    ),

                  // Layer 5: Crystal-Clear Transparent Magnifying Lens (Rendered on top with NO black tint!)
                  AnimatedBuilder(
                    animation: _touchZoomAnimation,
                    builder: (context, _) {
                      final animVal = _touchZoomAnimation.value;
                      if (animVal <= 0.005 || _lensPos == null) {
                        return const SizedBox.shrink();
                      }

                      final pos = _lensPos!;
                      final r = lensRadius * (0.8 + 0.2 * animVal);

                      return Stack(
                        children: [
                          Positioned(
                            left: pos.dx - r,
                            top: pos.dy - r,
                            width: r * 2,
                            height: r * 2,
                            child: Opacity(
                              opacity: animVal.clamp(0.0, 1.0),
                              child: Stack(
                                children: [
                                  // Clipped circular magnified viewport - 100% transparent and bright!
                                  ClipOval(
                                    child: Stack(
                                      children: [
                                        Positioned(
                                          left: r - pos.dx * zoomScale,
                                          top: r - pos.dy * zoomScale,
                                          width: screenW * zoomScale,
                                          height: screenH * zoomScale,
                                          child: IgnorePointer(
                                            child: _buildRawWallpaper(
                                              width: screenW * zoomScale,
                                              height: screenH * zoomScale,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Clean, neutral crystal-clear lens ring border (Zero blue tint, pure glass optical magnification)
                                  IgnorePointer(
                                    child: Container(
                                      width: r * 2,
                                      height: r * 2,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white.withValues(alpha: 0.9),
                                          width: 1.8,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.35),
                                            blurRadius: 8,
                                            spreadRadius: 0.5,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  // Center precision reticle cross (subtle neutral white, no color tint)
                                  IgnorePointer(
                                    child: Center(
                                      child: Container(
                                        width: 10,
                                        height: 10,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Colors.white.withValues(alpha: 0.7),
                                            width: 1.0,
                                          ),
                                          color: Colors.transparent,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isZenWallpaperMode,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isZenWallpaperMode) {
          setState(() {
            _isZenWallpaperMode = false;
            _isReticleVisible = false;
          });
        }
      },
      child: Stack(
        children: [
          // 1. Personalized Secret Profile Background (Interactive Focal Pinch & Tap Zoom & Particles)
          Positioned.fill(
            child: _buildWallpaperBackground(),
          ),

          // 2. Interactive Foreground Content OR Fullscreen Wallpaper Explorer
          SafeArea(
            child: Column(
              children: [
                // Top Bar: VPN Quick Controls & Stealth Panic Lock
                _buildTopVpnBar(),

                if (_isZenWallpaperMode)
                  Expanded(
                    child: Stack(
                      children: [
                        // Top Telemetry HUD
                        Positioned(
                          top: 10,
                          left: 16,
                          right: 16,
                          child: _buildZenTelemetryHud(),
                        ),

                        // Bottom Atmosphere Switcher & Floating Actions
                        Positioned(
                          bottom: 16,
                          left: 16,
                          right: 16,
                          child: _buildZenBottomBar(),
                        ),
                      ],
                    ),
                  )
                else
                  // Scrollable personalized content
                  Expanded(
                    child: Listener(
                      onPointerDown: (e) {
                        setState(() {
                          _lensPos = e.localPosition;
                        });
                        _touchZoomAnimController.forward();
                      },
                      onPointerMove: (e) {
                        setState(() {
                          _lensPos = e.localPosition;
                        });
                      },
                      onPointerUp: (_) {
                        _touchZoomAnimController.reverse();
                      },
                      onPointerCancel: (_) {
                        _touchZoomAnimController.reverse();
                      },
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SizedBox(height: 10),

                          // Vault Emblem & Status
                          _buildVaultHeader(),

                          const SizedBox(height: 24),

                          // Private Search Bar
                          _buildSearchBar(),

                          const SizedBox(height: 28),

                        // Personalized Weblinks Section Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.bookmarks_rounded, color: Colors.cyanAccent, size: 18),
                                SizedBox(width: 8),
                                Text(
                                  'Personalized Weblinks',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                            TextButton.icon(
                              onPressed: _addNewLink,
                              icon: const Icon(Icons.add_circle_outline, color: Colors.cyanAccent, size: 18),
                              label: const Text(
                                'Add Link',
                                style: TextStyle(
                                  color: Colors.cyanAccent,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: TextButton.styleFrom(
                                backgroundColor: Colors.cyanAccent.withValues(alpha: 0.12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        // Weblinks Grid
                        _buildLinksGrid(),

                        const SizedBox(height: 32),

                        // Vault Control Pills (Change passcode, VPN server, Wallpaper, Nuke)
                        _buildControlPills(),

                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

  Widget _buildTopVpnBar() {
    return AnimatedBuilder(
      animation: widget.vpnManager,
      builder: (context, _) {
        final isConnected = widget.vpnManager.isConnected;
        final isConnecting = widget.vpnManager.isConnecting;

        Color vpnColor = isConnected
            ? const Color(0xFF00E676)
            : (isConnecting ? const Color(0xFFFFD600) : const Color(0xFFFF5252));

        return ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF0D1117).withValues(alpha: 0.65),
                border: Border(
                  bottom: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
                ),
              ),
              child: Row(
                children: [
                  // VPN Status Indicator & Toggle
                  InkWell(
                    onTap: _openVpnSheet,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: vpnColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: vpnColor.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: vpnColor,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: vpnColor.withValues(alpha: 0.8),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isConnected
                                ? 'VPN ON'
                                : (isConnecting ? 'CONNECTING...' : 'VPN OFF'),
                            style: TextStyle(
                              color: vpnColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.arrow_drop_down, color: vpnColor, size: 18),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  // Quick switch toggle
                  Switch(
                    value: isConnected,
                    activeThumbColor: const Color(0xFF00E676),
                    activeTrackColor: const Color(0xFF00E676).withValues(alpha: 0.3),
                    inactiveThumbColor: Colors.white54,
                    inactiveTrackColor: Colors.white10,
                    onChanged: isConnecting
                        ? null
                        : (val) {
                            widget.vpnManager.toggleVpn();
                          },
                  ),

                  const Spacer(),

                  // Selected Server Pill (VPN Chooser)
                  InkWell(
                    onTap: _openVpnSheet,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.vpnManager.currentServer.flag,
                            style: const TextStyle(fontSize: 14),
                          ),
                          const SizedBox(width: 6),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 85),
                            child: Text(
                              widget.vpnManager.currentServer.country,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  // Clear RAM & Lock button on Navbar
                  Tooltip(
                    message: 'Clear RAM & Lock to Decoy Browser',
                    child: InkWell(
                      onTap: () {
                        widget.onNukeSession();
                        widget.onLockVault();
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.redAccent.withValues(alpha: 0.5)),
                        ),
                        child: const Icon(
                          Icons.delete_sweep_rounded,
                          color: Colors.redAccent,
                          size: 19,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildVaultHeader() {
    return Column(
      children: [
        InkWell(
          onTap: () {
            setState(() {
              _isZenWallpaperMode = true;
            });
          },
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.cyanAccent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.3)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.vpn_lock_rounded, color: Colors.cyanAccent, size: 14),
                SizedBox(width: 6),
                Text(
                  'SECRET VAULT INSTANCE',
                  style: TextStyle(
                    color: Colors.cyanAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Zero-Trace Stealth Browser',
          style: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.4,
            shadows: [
              Shadow(
                color: Colors.black,
                blurRadius: 10,
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'RAM Isolation • Ephemeral Sessions • Zero Disk History',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.75),
            fontSize: 12,
            shadows: const [
              Shadow(color: Colors.black, blurRadius: 8),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    final uiOpacity = widget.storage.getUiOpacity();
    final isTransparent = widget.storage.isUiTransparent();

    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: isTransparent ? 4.0 : 16.0,
          sigmaY: isTransparent ? 4.0 : 16.0,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF161B22).withValues(alpha: isTransparent ? 0.0 : uiOpacity),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: isTransparent
                  ? Colors.cyanAccent.withValues(alpha: 0.5)
                  : Colors.cyanAccent.withValues(alpha: 0.35),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.cyanAccent.withValues(alpha: isTransparent ? 0.1 : 0.15),
                blurRadius: isTransparent ? 12 : 20,
              ),
            ],
          ),
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            style: const TextStyle(color: Colors.white),
            onSubmitted: (query) {
              if (query.trim().isNotEmpty) {
                widget.onSearchOrNavigate(query.trim());
              }
            },
            decoration: InputDecoration(
              hintText: 'Search privately or enter URL...',
              hintStyle: TextStyle(
                color: Colors.white.withValues(alpha: isTransparent ? 0.6 : 0.4),
                fontSize: 14,
              ),
              prefixIcon: const Icon(Icons.search_rounded, color: Colors.cyanAccent),
              suffixIcon: IconButton(
                icon: const Icon(Icons.arrow_forward_rounded, color: Colors.cyanAccent),
                onPressed: () {
                  if (_searchController.text.trim().isNotEmpty) {
                    widget.onSearchOrNavigate(_searchController.text.trim());
                  }
                },
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLinksGrid() {
    final uiOpacity = widget.storage.getUiOpacity();
    final isTransparent = widget.storage.isUiTransparent();

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _links.length + 1,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        crossAxisSpacing: 8,
        mainAxisSpacing: 14,
        childAspectRatio: 0.74,
      ),
      itemBuilder: (context, index) {
        if (index == _links.length) {
          // "+ Add" Tile
          return InkWell(
            onTap: _addNewLink,
            borderRadius: BorderRadius.circular(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isTransparent
                        ? Colors.transparent
                        : Colors.white.withValues(alpha: uiOpacity * 0.15),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.cyanAccent.withValues(alpha: isTransparent ? 0.75 : 0.45),
                      width: isTransparent ? 1.8 : 1.2,
                    ),
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.cyanAccent,
                    size: 22,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Add',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.cyanAccent,
                    fontWeight: FontWeight.w600,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          );
        }

        final link = _links[index];
        final tileColor = Color(link.colorValue);

        return InkWell(
          onTap: () => widget.onSearchOrNavigate(link.url),
          onLongPress: () {
            _showLinkOptions(index);
          },
          borderRadius: BorderRadius.circular(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isTransparent
                      ? Colors.transparent
                      : const Color(0xFF161B22).withValues(alpha: uiOpacity),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isTransparent
                        ? tileColor.withValues(alpha: 0.85)
                        : tileColor.withValues(alpha: 0.55),
                    width: isTransparent ? 1.8 : 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: tileColor.withValues(alpha: isTransparent ? 0.35 : 0.25),
                      blurRadius: isTransparent ? 10 : 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(
                  IconData(link.iconCodePoint, fontFamily: link.iconFontFamily),
                  color: tileColor,
                  size: 22,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                link.title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  shadows: [
                    Shadow(color: Colors.black, blurRadius: 4),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showLinkOptions(int index) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF161B22),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_rounded, color: Colors.blueAccent),
              title: const Text('Edit Shortcut', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _editLink(index);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_rounded, color: Colors.redAccent),
              title: const Text('Delete Shortcut', style: TextStyle(color: Colors.redAccent)),
              onTap: () {
                Navigator.pop(context);
                _deleteLink(index);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlPills() {
    final isTransparent = widget.storage.isUiTransparent();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildActionPill(
            icon: Icons.touch_app_rounded,
            label: 'Interact with Wallpaper',
            color: Colors.lightBlueAccent,
            onTap: () {
              setState(() {
                _isZenWallpaperMode = true;
              });
            },
          ),
          const SizedBox(width: 8),
          _buildActionPill(
            icon: isTransparent ? Icons.opacity_rounded : Icons.blur_on_rounded,
            label: isTransparent ? 'Glass: Clear' : 'Glass: Frosted',
            color: isTransparent ? const Color(0xFF00E676) : Colors.tealAccent,
            onTap: () async {
              await widget.storage.toggleUiTransparency();
              setState(() {});
            },
          ),
          const SizedBox(width: 8),
          _buildActionPill(
            icon: Icons.wallpaper_rounded,
            label: 'Wallpaper',
            color: Colors.purpleAccent,
            onTap: _openWallpaperDialog,
          ),
          const SizedBox(width: 8),
          _buildActionPill(
            icon: Icons.key_rounded,
            label: 'Passcode',
            color: Colors.amberAccent,
            onTap: _openPasscodeDialog,
          ),
          const SizedBox(width: 8),
          _buildActionPill(
            icon: Icons.vpn_lock_rounded,
            label: 'VPN Servers',
            color: Colors.cyanAccent,
            onTap: _openVpnSheet,
          ),
          const SizedBox(width: 8),
          _buildActionPill(
            icon: Icons.delete_sweep_rounded,
            label: 'Nuke RAM',
            color: Colors.redAccent,
            onTap: widget.onNukeSession,
          ),
        ],
      ),
    );
  }

  Widget _buildActionPill({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
