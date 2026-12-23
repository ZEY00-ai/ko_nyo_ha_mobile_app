import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Latar: radial glow dan watermark daun/biji kopi.
class SplashBackground extends StatelessWidget {
  const SplashBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return const Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              radius: 0.8,
              colors: [AppTheme.cartBarRose, AppTheme.splashBackground],
            ),
          ),
        ),
        CustomPaint(painter: _WatermarkPainter()),
      ],
    );
  }
}

/// Emblem, nama brand, dan pill badge.
class SplashBrand extends StatelessWidget {
  const SplashBrand({super.key, required this.stage, required this.progress});

  final int stage;
  final double progress;

  static const TextStyle _nameStyle = TextStyle(
    color: AppTheme.cartBarMaroon,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    letterSpacing: 3,
  );

  @override
  Widget build(BuildContext context) {
    // Badge mulai muncul di tahap 2 dan penuh di akhir animasi.
    final badgeOpacity = ((progress - 0.33) / 0.5).clamp(0.0, 1.0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SplashEmblem(stage: stage, progress: progress),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('KO', style: _nameStyle),
            _Reveal(
              visible: stage >= 2,
              child: const Text('NYO', style: _nameStyle),
            ),
            _Reveal(
              visible: stage >= 3,
              child: const Text('HA', style: _nameStyle),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Opacity(
          opacity: badgeOpacity,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.cartBarRose,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.pillBorderRose),
            ),
            child: const Text(
              'Indonesian Culinary & Cafe',
              style: TextStyle(
                color: AppTheme.cartBarMaroon,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Kotak maroon 104x104 dengan garis uap dan monogram K N H.
class SplashEmblem extends StatelessWidget {
  const SplashEmblem({super.key, required this.stage, required this.progress});

  final int stage;
  final double progress;

  static const TextStyle _letterStyle = TextStyle(
    color: AppTheme.pureWhite,
    fontSize: 28,
    fontWeight: FontWeight.w900,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 104,
      height: 104,
      decoration: BoxDecoration(
        color: AppTheme.cartBarMaroon,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppTheme.cartBarMaroon.withValues(alpha: 0.3),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            margin: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(23),
              border: Border.all(
                color: AppTheme.cartBarRose.withValues(alpha: 0.35),
              ),
            ),
          ),
          CustomPaint(
            painter: _SteamPainter((progress / 0.33).clamp(0.0, 1.0)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 30, 10, 8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('K', style: _letterStyle),
                  _Reveal(
                    visible: stage >= 2,
                    child: const Padding(
                      padding: EdgeInsets.only(left: 5),
                      child: Text('N', style: _letterStyle),
                    ),
                  ),
                  _Reveal(
                    visible: stage >= 3,
                    child: const Padding(
                      padding: EdgeInsets.only(left: 5),
                      child: Text('H', style: _letterStyle),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Memunculkan child dengan efek melebar, geser, dan fade.
class _Reveal extends StatelessWidget {
  const _Reveal({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      alignment: Alignment.centerLeft,
      child: visible
          ? TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 1),
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOut,
              child: child,
              builder: (context, t, child) => Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset(8 * (1 - t), 0),
                  child: child,
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}

/// Teks status, progress bar, dan versi.
class SplashFooter extends StatelessWidget {
  const SplashFooter({super.key, required this.stage});

  final int stage;

  @override
  Widget build(BuildContext context) {
    final (target, status) = switch (stage) {
      1 => (0.25, 'Memuat aplikasi...'),
      2 => (0.65, 'Menyiapkan menu terbaik untukmu...'),
      _ => (1.0, 'Selamat datang di KoNyoHa!'),
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            status,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: 140,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: target),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOut,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 4,
                borderRadius: BorderRadius.circular(4),
                backgroundColor: AppTheme.cartBarRose,
                color: AppTheme.cartBarMaroon,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'v1.0 • KoNyoHa MobileApp',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

/// Dua garis uap di bagian atas emblem (kanvas acuan 104x104).
class _SteamPainter extends CustomPainter {
  const _SteamPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    canvas.scale(size.width / 104, size.height / 104);

    final paint = Paint()
      ..color = AppTheme.pureWhite
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3;

    for (final x in const [46.0, 60.0]) {
      final path = Path()
        ..moveTo(x, 30)
        ..cubicTo(x - 6, 24, x + 4, 21, x - 1, 15);
      for (final metric in path.computeMetrics()) {
        canvas.drawPath(metric.extractPath(0, metric.length * t), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_SteamPainter oldDelegate) => oldDelegate.t != t;
}

/// Watermark daun dan biji kopi di dua pojok.
class _WatermarkPainter extends CustomPainter {
  const _WatermarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.cartBarMaroon.withValues(alpha: 0.05)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3;

    // Pojok kanan atas
    _leaf(canvas, paint, Offset(size.width - 70, 80), -0.7, 130);
    _bean(canvas, paint, Offset(size.width - 45, 180), 0.8);

    // Pojok kiri bawah
    _leaf(canvas, paint, Offset(65, size.height - 90), 0.8, 140);
    _bean(canvas, paint, Offset(125, size.height - 45), -0.9);
  }

  void _leaf(
    Canvas canvas,
    Paint paint,
    Offset center,
    double angle,
    double length,
  ) {
    final h = length / 2;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final path = Path()
      ..moveTo(0, -h)
      ..quadraticBezierTo(h * 0.9, 0, 0, h)
      ..quadraticBezierTo(-h * 0.9, 0, 0, -h)
      ..moveTo(0, -h * 0.7)
      ..lineTo(0, h * 1.2);
    canvas.drawPath(path, paint);
    canvas.restore();
  }

  void _bean(Canvas canvas, Paint paint, Offset center, double angle) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle * math.pi / 2);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 40, height: 56),
      paint,
    );
    final line = Path()
      ..moveTo(0, -28)
      ..cubicTo(-14, -8, 14, 8, 0, 28);
    canvas.drawPath(line, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WatermarkPainter oldDelegate) => false;
}