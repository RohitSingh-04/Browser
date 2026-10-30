import 'package:flutter/material.dart';
import '../models/vpn_server.dart';
import '../services/vpn_service.dart';

class VpnModalSheet extends StatelessWidget {
  final VpnServiceManager vpnManager;

  const VpnModalSheet({super.key, required this.vpnManager});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: vpnManager,
      builder: (context, _) {
        final isConnected = vpnManager.isConnected;
        final isConnecting = vpnManager.isConnecting;

        Color statusColor;
        String statusText;
        if (isConnected) {
          statusColor = const Color(0xFF00E676);
          statusText = 'VPN TUNNEL ACTIVE';
        } else if (isConnecting) {
          statusColor = const Color(0xFFFFD600);
          statusText = 'CONNECTING SECURE TUNNEL...';
        } else {
          statusColor = const Color(0xFFFF5252);
          statusText = 'VPN DISCONNECTED';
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
                    color: Colors.white.withOpacity(0.2),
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
                      color: statusColor.withOpacity(0.15),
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
                          'Stealth VPN Shield',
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
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Master Switch
                  Transform.scale(
                    scale: 0.9,
                    child: Switch(
                      value: isConnected,
                      activeColor: const Color(0xFF00E676),
                      activeTrackColor:
                          const Color(0xFF00E676).withOpacity(0.35),
                      inactiveThumbColor: Colors.white60,
                      inactiveTrackColor: Colors.white10,
                      onChanged: isConnecting
                          ? null
                          : (val) {
                              vpnManager.toggleVpn();
                            },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Metrics Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.04),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.08)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildMetric(
                      label: 'Virtual IP',
                      value: isConnected
                          ? vpnManager.currentVirtualIp
                          : 'Hidden',
                      icon: Icons.public_rounded,
                      color: Colors.cyanAccent,
                    ),
                    Container(
                      width: 1,
                      height: 38,
                      color: Colors.white.withOpacity(0.1),
                    ),
                    _buildMetric(
                      label: 'Uptime',
                      value: isConnected ? vpnManager.formattedUptime : '--:--',
                      icon: Icons.timer_outlined,
                      color: Colors.amberAccent,
                    ),
                    Container(
                      width: 1,
                      height: 38,
                      color: Colors.white.withOpacity(0.1),
                    ),
                    _buildMetric(
                      label: 'Transferred',
                      value: isConnected
                          ? vpnManager.formattedDataTransferred
                          : '0 KB',
                      icon: Icons.data_usage_rounded,
                      color: const Color(0xFF00E676),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Server Selection Title
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Available Private Gateways',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'AES-256 / DoH',
                    style: TextStyle(
                      color: Colors.cyanAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Server List
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 250),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: VpnServer.availableServers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final server = VpnServer.availableServers[index];
                    final isSelected =
                        server.id == vpnManager.currentServer.id;

                    return InkWell(
                      onTap: () {
                        vpnManager.selectServer(server);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.blueAccent.withOpacity(0.15)
                              : Colors.white.withOpacity(0.03),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? Colors.blueAccent.withOpacity(0.6)
                                : Colors.white.withOpacity(0.06),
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
                                          : Colors.white.withOpacity(0.85),
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    '${server.country} • ${server.protocol}',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.4),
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
                                    color: Colors.white.withOpacity(0.35),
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
            color: Colors.white.withOpacity(0.4),
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
