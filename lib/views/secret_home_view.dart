import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/quick_link.dart';
import '../services/vpn_service.dart';
import '../services/stealth_storage_service.dart';
import 'add_edit_link_dialog.dart';
import 'stealth_passcode_dialog.dart';
import 'vpn_modal.dart';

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

class _SecretHomeViewState extends State<SecretHomeView> {
  late List<QuickLink> _links;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _links = widget.storage.getPersonalizedLinks();
  }

  @override
  void dispose() {
    _searchController.dispose();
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
      builder: (_) => VpnModalSheet(vpnManager: widget.vpnManager),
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

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 1. Personalized Earth Wallpaper Background
        Positioned.fill(
          child: Image.asset(
            'assets/images/earth.jpg',
            fit: BoxFit.cover,
            alignment: Alignment.center,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.0, -0.2),
                    radius: 1.2,
                    colors: [
                      Color(0xFF0F2027),
                      Color(0xFF203A43),
                      Color(0xFF2C5364),
                      Color(0xFF02060D),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Dark Vignette & Sci-Fi Overlay for Contrast
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.72),
                  Colors.black.withOpacity(0.45),
                  Colors.black.withOpacity(0.85),
                ],
              ),
            ),
          ),
        ),

        // 2. Interactive Foreground Content
        SafeArea(
          child: Column(
            children: [
              // Top Bar: VPN Quick Controls & Stealth Panic Lock
              _buildTopVpnBar(),

              // Scrollable personalized content
              Expanded(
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
                              backgroundColor: Colors.cyanAccent.withOpacity(0.12),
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

                      // Vault Control Pills (Change passcode, VPN server, Nuke)
                      _buildControlPills(),

                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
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
                color: const Color(0xFF0D1117).withOpacity(0.65),
                border: Border(
                  bottom: BorderSide(color: Colors.white.withOpacity(0.12)),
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
                        color: vpnColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: vpnColor.withOpacity(0.4)),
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
                                  color: vpnColor.withOpacity(0.8),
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
                    activeColor: const Color(0xFF00E676),
                    activeTrackColor: const Color(0xFF00E676).withOpacity(0.3),
                    inactiveThumbColor: Colors.white54,
                    inactiveTrackColor: Colors.white10,
                    onChanged: isConnecting
                        ? null
                        : (val) {
                            widget.vpnManager.toggleVpn();
                          },
                  ),

                  const Spacer(),

                  // Selected Server Pill
                  InkWell(
                    onTap: _openVpnSheet,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withOpacity(0.1)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.vpnManager.currentServer.flag,
                            style: const TextStyle(fontSize: 14),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            widget.vpnManager.currentServer.country,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(width: 10),

                  // Stealth Panic Lock button
                  Tooltip(
                    message: 'Panic Lock to Decoy Browser',
                    child: InkWell(
                      onTap: widget.onLockVault,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
                        ),
                        child: const Icon(
                          Icons.lock_outline_rounded,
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
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.cyanAccent.withOpacity(0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.cyanAccent.withOpacity(0.3)),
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
        const SizedBox(height: 10),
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
            color: Colors.white.withOpacity(0.65),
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
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF161B22).withOpacity(0.75),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.cyanAccent.withOpacity(0.35), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.cyanAccent.withOpacity(0.15),
                blurRadius: 20,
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
              hintStyle: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 14),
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
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _links.length + 1, // +1 for the "Add Link" button tile
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 0.95,
      ),
      itemBuilder: (context, index) {
        if (index == _links.length) {
          // "+ Add Link" Tile
          return InkWell(
            onTap: _addNewLink,
            borderRadius: BorderRadius.circular(18),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.cyanAccent.withOpacity(0.3),
                      style: BorderStyle.solid,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.cyanAccent.withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          color: Colors.cyanAccent,
                          size: 24,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Add Link',
                        style: TextStyle(
                          color: Colors.cyanAccent,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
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
          borderRadius: BorderRadius.circular(18),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF161B22).withOpacity(0.7),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.12),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: tileColor.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: tileColor.withOpacity(0.6)),
                          ),
                          child: Icon(
                            IconData(link.iconCodePoint, fontFamily: link.iconFontFamily),
                            color: tileColor,
                            size: 24,
                          ),
                        ),
                        Positioned(
                          right: -14,
                          top: -12,
                          child: PopupMenuButton<String>(
                            padding: EdgeInsets.zero,
                            icon: Icon(
                              Icons.more_vert,
                              color: Colors.white.withOpacity(0.4),
                              size: 16,
                            ),
                            color: const Color(0xFF161B22),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            onSelected: (val) {
                              if (val == 'edit') _editLink(index);
                              if (val == 'delete') _deleteLink(index);
                            },
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: 'edit',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit, color: Colors.blueAccent, size: 16),
                                    SizedBox(width: 8),
                                    Text('Edit', style: TextStyle(color: Colors.white, fontSize: 13)),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(Icons.delete, color: Colors.redAccent, size: 16),
                                    SizedBox(width: 8),
                                    Text('Delete', style: TextStyle(color: Colors.white, fontSize: 13)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      link.title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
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
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildActionPill(
          icon: Icons.key_rounded,
          label: 'Passcode',
          color: Colors.amberAccent,
          onTap: _openPasscodeDialog,
        ),
        const SizedBox(width: 12),
        _buildActionPill(
          icon: Icons.vpn_lock_rounded,
          label: 'VPN Servers',
          color: Colors.cyanAccent,
          onTap: _openVpnSheet,
        ),
        const SizedBox(width: 12),
        _buildActionPill(
          icon: Icons.delete_sweep_rounded,
          label: 'Nuke RAM',
          color: Colors.redAccent,
          onTap: widget.onNukeSession,
        ),
      ],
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
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.35)),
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
