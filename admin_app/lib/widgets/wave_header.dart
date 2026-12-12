import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class WaveHeader extends StatelessWidget {
  final double height;
  const WaveHeader({super.key, required this.height});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeController.instance;
    return ClipPath(
      clipper: _WaveClipper(),
      child: Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [theme.primary, theme.secondary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: CustomPaint(
          painter: _TopographicPainter(),
        ),
      ),
    );
  }
}

class _WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();
    path.lineTo(0, size.height * 0.78);
    path.quadraticBezierTo(size.width * 0.25, size.height * 0.65, size.width * 0.52, size.height * 0.82);
    path.quadraticBezierTo(size.width * 0.80, size.height * 0.98, size.width, size.height * 0.85);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

class _TopographicPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    for (double i = 30; i < size.width; i += 45) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(size.width * 0.4, size.height * 0.4),
          width: i * 1.8,
          height: i * 1.2,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
