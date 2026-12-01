import 'package:flutter/material.dart';
import '../models/vpn_server.dart';
import '../services/vpn_service.dart';

class VpnModalSheet extends StatefulWidget {
  final VpnServiceManager vpnManager;
  final Function(String)? onCheckIp;

  const VpnModalSheet({
    super.key,
    required this.vpnManager,
    this.onCheckIp,
  });

  @override
  State<VpnModalSheet> createState() => _VpnModalSheetState();
}

class _VpnModalSheetState extends State<VpnModalSheet> {
  late final TextEditingController _customProxyController;
  late bool _showCustomProxy;

  @override
  void initState() {
    super.initState();
    _customProxyController = TextEditingController(text: widget.vpnManager.customProxy);
    _showCustomProxy = widget.vpnManager.customProxy.isNotEmpty;
  }

  @override
  void dispose() {
    _customProxyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.vpnManager,
      builder: (context, _) {
        final isConnected = widget.vpnManager.isConnected;
        final isConnecting = widget.vpnManager.isConnecting;

        Color statusColor;
        String statusText;
        if (isConnected) {
          statusColor = const Color(0xFF00E676);
          statusText = 'NATIVE PROXY SHIELD ACTIVE (CONSTANT CLOAKED IP)';
        } else if (isConnecting) {
          statusColor = const Color(0xFFFFD600);
          statusText = 'CONNECTING SECURE TUNNEL...';
        } else {
          statusColor = const Color(0xFFFF5252);
          statusText = 'VPN SHIELD OFF • DIRECT CONNECTION EXPOSED';
        }

        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF0F141C),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Title bar
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isConnected
                          ? Icons.shield_rounded
                          : Icons.shield_outlined,
                      color: statusColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Stealth Network Shield',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          statusText,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: isConnected,
                    activeThumbColor: const Color(0xFF00E676),
                    onChanged: isConnecting
                        ? null
                        : (_) {
                            widget.vpnManager.toggleVpn();
                          },
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Security & Anti-ISP Protection Banner
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isConnected
                      ? const Color(0xFF00E676).withValues(alpha: 0.08)
                      : Colors.amberAccent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isConnected
                        ? const Color(0xFF00E676).withValues(alpha: 0.3)
                        : Colors.amberAccent.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isConnected ? Icons.lock_rounded : Icons.info_outline_rounded,
                      color: isConnected ? const Color(0xFF00E676) : Colors.amberAccent,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isConnected
                            ? 'Native Proxy Active via ${widget.vpnManager.currentServer.city} (${widget.vpnManager.currentServer.country}). 100% of WebView traffic routes through SOCKS5. Zero third-party web redirects, constant cloaked IP.'
                            : 'Protection disabled. Your real Indian IP and visited hostnames are visible to your ISP. Turn ON to enforce secure proxy routing.',
                        style: TextStyle(
                          color: isConnected ? Colors.white70 : Colors.amber.shade100,
                          fontSize: 11,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Metrics Card
              Container(
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildMetric(
                      label: 'Uptime',
                      value: isConnected ? widget.vpnManager.formattedUptime : '--:--',
                      icon: Icons.timer_outlined,
                      color: Colors.cyanAccent,
                    ),
                    Container(width: 1, height: 28, color: Colors.white12),
                    _buildMetric(
                      label: 'Transferred',
                      value: isConnected
                          ? widget.vpnManager.formattedDataTransferred
                          : '0 KB',
                      icon: Icons.data_usage_rounded,
                      color: const Color(0xFF00E676),
                    ),
                    Container(width: 1, height: 28, color: Colors.white12),
                    _buildMetric(
                      label: 'Cloaked Exit',
                      value: isConnected
                          ? '${widget.vpnManager.currentServer.flag} ${widget.vpnManager.currentServer.city}'
                          : 'Exposed ISP',
                      icon: Icons.public_rounded,
                      color: Colors.amberAccent,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Button: Verify Cloaked IP online
              if (widget.onCheckIp != null)
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          widget.onCheckIp!('https://whatismyipaddress.com');
                        },
                        icon: const Icon(Icons.travel_explore_rounded, size: 16),
                        label: const Text('Live IP Test'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.cyanAccent.withValues(alpha: 0.15),
                          foregroundColor: Colors.cyanAccent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: Colors.cyanAccent.withValues(alpha: 0.35)),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          widget.onCheckIp!('vault://iplocator');
                        },
                        icon: const Icon(Icons.verified_user_rounded, size: 16),
                        label: const Text('Vault Diagnostic'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00E676).withValues(alpha: 0.15),
                          foregroundColor: const Color(0xFF00E676),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: const Color(0xFF00E676).withValues(alpha: 0.35)),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  ],
                ),

              const SizedBox(height: 14),

              // Custom Proxy Collapsible Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Custom Proxy (Optional):',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _showCustomProxy = !_showCustomProxy;
                      });
                    },
                    icon: Icon(
                      _showCustomProxy ? Icons.expand_less : Icons.expand_more,
                      size: 16,
                      color: Colors.cyanAccent,
                    ),
                    label: Text(
                      _showCustomProxy ? 'Hide' : 'Configure',
                      style: const TextStyle(color: Colors.cyanAccent, fontSize: 11),
                    ),
                  ),
                ],
              ),

              if (_showCustomProxy) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                  ),
                  child: Column(
                    children: [
                      TextField(
                        controller: _customProxyController,
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                        decoration: InputDecoration(
                          hintText: 'e.g. socks5://ip:port or http://ip:port',
                          hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 11),
                          isDense: true,
                          filled: true,
                          fillColor: Colors.black26,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (widget.vpnManager.customProxy.isNotEmpty)
                            TextButton(
                              onPressed: () async {
                                _customProxyController.clear();
                                await widget.vpnManager.setCustomProxy('');
                                setState(() {});
                              },
                              child: const Text('Reset Default', style: TextStyle(color: Colors.redAccent, fontSize: 11)),
                            ),
                          ElevatedButton(
                            onPressed: () async {
                              await widget.vpnManager.setCustomProxy(_customProxyController.text.trim());
                              if (mounted) setState(() {});
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.cyanAccent,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            ),
                            child: const Text('Save & Apply', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],

              // Server Selection header
              const Text(
                'Select Verified Exit Node (Bypasses Regional Bans):',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),

              // Server list
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: VpnServer.availableServers.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final server = VpnServer.availableServers[index];
                    final isSelected = server.id == widget.vpnManager.currentServer.id;

                    return InkWell(
                      onTap: () {
                        widget.vpnManager.selectServer(server);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.blueAccent.withValues(alpha: 0.15)
                              : Colors.white.withValues(alpha: 0.03),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? Colors.blueAccent.withValues(alpha: 0.6)
                                : Colors.white.withValues(alpha: 0.06),
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(
                              server.flag,
                              style: const TextStyle(fontSize: 24),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    server.name,
                                    style: TextStyle(
                                      color: isSelected
                                          ? Colors.white
                                          : Colors.white.withValues(alpha: 0.85),
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    '${server.country} • IP: ${server.ip}',
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.4),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.speed_rounded,
                                      size: 13,
                                      color: server.pingMs < 30
                                          ? const Color(0xFF00E676)
                                          : Colors.amberAccent,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${server.pingMs} ms',
                                      style: TextStyle(
                                        color: server.pingMs < 30
                                            ? const Color(0xFF00E676)
                                            : Colors.amberAccent,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '${server.loadPercent}% load',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.35),
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                            if (isSelected) ...[
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.check_circle_rounded,
                                color: Colors.blueAccent,
                                size: 18,
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMetric({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.4),
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
