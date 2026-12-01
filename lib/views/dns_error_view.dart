import 'package:flutter/material.dart';
import '../services/vpn_service.dart';

class DnsErrorView extends StatelessWidget {
  final String failedUrl;
  final bool isSecretProfile;
  final VpnServiceManager? vpnManager;
  final VoidCallback onRetry;
  final VoidCallback onGoHome;

  const DnsErrorView({
    super.key,
    required this.failedUrl,
    required this.isSecretProfile,
    this.vpnManager,
    required this.onRetry,
    required this.onGoHome,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = isSecretProfile;
    final bg = isDark ? const Color(0xFF0D1117) : const Color(0xFFF8F9FA);
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final subColor = isDark ? Colors.white60 : const Color(0xFF64748B);
    final accentColor = isDark ? Colors.cyanAccent : const Color(0xFF2563EB);

    return Container(
      color: bg,
      width: double.infinity,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Playful / Technical Offline Logo
                SizedBox(
                  width: 140,
                  height: 140,
                  child: CustomPaint(
                    painter: _OfflineBotPainter(
                      accentColor: accentColor,
                      isDark: isDark,
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                Text(
                  'No Internet',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.4,
                  ),
                ),

                const SizedBox(height: 8),

                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '0xOFFLINE • PACKETS LOST IN SPACE',
                    style: TextStyle(
                      color: accentColor,
                      fontSize: 11,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  'Looks like the server unplugged its Ethernet cable.\nCheck your Wi-Fi or mobile data and try again.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: subColor,
                    fontSize: 13.5,
                    height: 1.45,
                  ),
                ),

                const SizedBox(height: 28),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Retry', style: TextStyle(fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accentColor,
                        foregroundColor: isDark ? Colors.black : Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: onGoHome,
                      icon: const Icon(Icons.home_rounded, size: 18),
                      label: const Text('Home', style: TextStyle(fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: textColor,
                        side: BorderSide(
                          color: isDark ? Colors.white24 : Colors.grey.shade300,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Custom vector-painted technical "Offline Bot & Unplugged Cable" illustration.
class _OfflineBotPainter extends CustomPainter {
  final Color accentColor;
  final bool isDark;

  _OfflineBotPainter({required this.accentColor, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    // Outer subtle dashed/ring halo
    final bgCircle = Paint()
      ..color = accentColor.withValues(alpha: isDark ? 0.09 : 0.08)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(cx, cy), 62, bgCircle);

    final ringPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(Offset(cx, cy), 62, ringPaint);

    // Antenna
    final linePaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx, cy - 30), Offset(cx, cy - 48), linePaint);

    // Antenna broken spark
    final sparkPaint = Paint()
      ..color = Colors.amberAccent
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(cx, cy - 51), 4.5, sparkPaint);

    // Spark zig-zag waves (broken signal)
    final wavePaint = Paint()
      ..color = Colors.amberAccent.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx - 12, cy - 53), Offset(cx - 19, cy - 58), wavePaint);
    canvas.drawLine(Offset(cx + 12, cy - 53), Offset(cx + 19, cy - 58), wavePaint);

    // Bot head rounded rect
    final headRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy + 2), width: 74, height: 58),
      const Radius.circular(16),
    );
    final headFill = Paint()
      ..color = isDark ? const Color(0xFF161B22) : Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawRRect(headRect, headFill);
    canvas.drawRRect(headRect, linePaint);

    // Bot "X  X" eyes
    final eyePaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    // Left X eye
    canvas.drawLine(Offset(cx - 21, cy - 10), Offset(cx - 11, cy), eyePaint);
    canvas.drawLine(Offset(cx - 11, cy - 10), Offset(cx - 21, cy), eyePaint);

    // Right X eye
    canvas.drawLine(Offset(cx + 11, cy - 10), Offset(cx + 21, cy), eyePaint);
    canvas.drawLine(Offset(cx + 21, cy - 10), Offset(cx + 11, cy), eyePaint);

    // Wavy / flat technical mouth
    final mouthPaint = Paint()
      ..color = isDark ? Colors.white60 : const Color(0xFF475569)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    final mouthPath = Path()
      ..moveTo(cx - 16, cy + 15)
      ..lineTo(cx - 8, cy + 11)
      ..lineTo(cx, cy + 16)
      ..lineTo(cx + 8, cy + 11)
      ..lineTo(cx + 16, cy + 15);
    canvas.drawPath(mouthPath, mouthPaint);

    // Unplugged cable tail at bottom
    canvas.drawLine(Offset(cx - 18, cy + 31), Offset(cx - 18, cy + 44), linePaint);
    canvas.drawLine(Offset(cx + 18, cy + 31), Offset(cx + 18, cy + 44), linePaint);
    canvas.drawLine(Offset(cx - 26, cy + 44), Offset(cx - 10, cy + 44), wavePaint);
    canvas.drawLine(Offset(cx + 10, cy + 44), Offset(cx + 26, cy + 44), wavePaint);
  }

  @override
  bool shouldRepaint(covariant _OfflineBotPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor || oldDelegate.isDark != isDark;
}
