import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final fg = dark ? const Color(0xFFF2F4FF) : AppColors.ink;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(
                color: dark ? AppColors.darkBg : const Color(0xFFF7F9FD),
              ),
            ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 28,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(30),
                      child: Image.asset(
                        'assets/icon/app_icon.png',
                        width: 116,
                        height: 116,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Shaun',
                      style: TextStyle(
                        fontFamily: AppTheme.fontDisplay,
                        color: fg,
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.8,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'VERIFIED CLIMATE ACTION',
                      style: TextStyle(
                        fontFamily: AppTheme.fontBody,
                        color: dark ? AppColors.mint : AppColors.mintInk,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.6,
                      ),
                    ),
                    const SizedBox(height: 34),
                    SizedBox(
                      width: 210,
                      height: 168,
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) => CustomPaint(
                          painter: _TreeCO2Painter(
                            progress: _controller.value,
                            dark: dark,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        final bob =
                            0.5 +
                            0.5 * math.sin(_controller.value * math.pi * 2);
                        return Opacity(
                          opacity: 0.45 + bob * 0.55,
                          child: _LoaderDots(
                            dark: dark,
                            active: (_controller.value * 3).floor() % 3,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Growing your verified impact',
                      style: TextStyle(
                        fontFamily: AppTheme.fontBody,
                        color: dark ? const Color(0xFF9AA3C0) : AppColors.muted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoaderDots extends StatelessWidget {
  const _LoaderDots({required this.dark, required this.active});

  final bool dark;
  final int active;

  @override
  Widget build(BuildContext context) {
    final base = dark ? AppColors.mint : AppColors.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            margin: const EdgeInsets.symmetric(horizontal: 3.5),
            width: i == active ? 22 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: base.withValues(alpha: i == active ? 1 : 0.35),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
      ],
    );
  }
}

class _TreeCO2Painter extends CustomPainter {
  _TreeCO2Painter({required this.progress, required this.dark});

  final double progress;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress * math.pi * 2;
    final groundY = size.height - 16;
    final centerX = size.width / 2;

    final ground = Paint()
      ..color = (dark ? Colors.white : AppColors.ink).withValues(alpha: 0.08)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(18, groundY),
      Offset(size.width - 18, groundY),
      ground,
    );

    final growth = 0.9 + 0.1 * math.sin(t);
    final trunk = Paint()
      ..color = dark ? const Color(0xFF9F7A54) : const Color(0xFF8A6242)
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    final trunkTop = Offset(centerX, groundY - 52 * growth);
    canvas.drawLine(Offset(centerX, groundY - 2), trunkTop, trunk);

    final branch = Paint()
      ..color = dark ? const Color(0xFF9F7A54) : const Color(0xFF8A6242)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(centerX, groundY - 26),
      Offset(centerX - 20, groundY - 40),
      branch,
    );
    canvas.drawLine(
      Offset(centerX, groundY - 33),
      Offset(centerX + 21, groundY - 48),
      branch,
    );

    final canopyCenter = Offset(centerX, groundY - 66 * growth);
    final leafColors = dark
        ? [
            const Color(0xFF2DD4BF),
            const Color(0xFF22D3EE),
            const Color(0xFF34D399),
            const Color(0xFF6EE7B7),
          ]
        : [
            const Color(0xFF0D9488),
            const Color(0xFF0E7490),
            const Color(0xFF059669),
            const Color(0xFF10B981),
          ];
    final canopy = [
      (Offset(-26, 6), 26.0),
      (Offset(24, 4), 24.0),
      (Offset(-4, -18), 31.0),
      (Offset(-14, 20), 20.0),
      (Offset(14, 18), 19.0),
    ];
    for (var i = 0; i < canopy.length; i++) {
      final (offset, radius) = canopy[i];
      final pulse = 1 + 0.03 * math.sin(t + i);
      final paint = Paint()
        ..color = leafColors[i % leafColors.length].withValues(alpha: 0.95);
      canvas.drawCircle(
        canopyCenter + offset * growth,
        radius * growth * pulse,
        paint,
      );
    }

    final highlight = Paint()
      ..color = Colors.white.withValues(alpha: dark ? 0.10 : 0.16);
    canvas.drawCircle(canopyCenter + const Offset(-10, -14), 12, highlight);

    const particles = [(-46.0, 0.0), (44.0, 0.35), (-24.0, 0.62), (32.0, 0.82)];
    for (var i = 0; i < particles.length; i++) {
      final (startX, phase) = particles[i];
      final p = (progress + phase) % 1.0;
      final ease = Curves.easeInOut.transform(p);
      final x = centerX + startX * (1 - ease * 0.5);
      final y = groundY - 8 - ease * (58 * growth);
      final fade = p < 0.12
          ? p / 0.12
          : p > 0.75
          ? (1 - p) / 0.25
          : 1.0;
      final color = dark ? AppColors.mint : AppColors.mintInk;
      final paint = Paint()
        ..color = color.withValues(alpha: 0.55 * fade.clamp(0.0, 1.0));
      canvas.drawCircle(Offset(x, y), 8.5, paint);
      _text(
        canvas,
        'CO2',
        Offset(x, y),
        color.withValues(alpha: 0.95 * fade.clamp(0.0, 1.0)),
        6.5,
      );
    }

    final ringAlpha = (0.35 + 0.25 * math.sin(t)).clamp(0.0, 1.0);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = (dark ? AppColors.mint : AppColors.primary).withValues(
        alpha: ringAlpha * 0.35,
      );
    canvas.drawCircle(canopyCenter, 46 * growth + 4 * math.sin(t), ring);
  }

  void _text(
    Canvas canvas,
    String text,
    Offset center,
    Color color,
    double size,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_TreeCO2Painter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.dark != dark;
}
