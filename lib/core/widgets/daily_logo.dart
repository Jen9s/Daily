import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The Daily mark: a cream calendar card with a terracotta header and a cocoa check,
/// resting on a tilted sand card. Drawn in code so it stays crisp at any size.
class DailyMark extends StatelessWidget {
  const DailyMark({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _MarkPainter(dark: Theme.of(context).brightness == Brightness.dark)),
    );
  }
}

/// Mark + "Daily" wordmark, as in the brand logo.
class DailyLogo extends StatelessWidget {
  const DailyLogo({super.key, this.height = 30});

  final double height;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DailyMark(size: height * 1.15),
        SizedBox(width: height * 0.3),
        Text(
          'Daily',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: height * 0.9,
                fontWeight: FontWeight.w800,
                color: color,
                height: 1,
                letterSpacing: -0.3,
              ),
        ),
      ],
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    const terra = DailyColors.terracotta;
    const terraDark = Color(0xFFC98260);
    final cream = dark ? const Color(0xFFF3E7DB) : const Color(0xFFFBF5EE);
    final sand = dark ? const Color(0xFF6B5A4D) : const Color(0xFFEFDCCB);
    const cocoa = DailyColors.cocoa;

    // Back card, tilted.
    canvas.save();
    canvas.translate(s * 0.56, s * 0.58);
    canvas.rotate(8 * math.pi / 180);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(-s * 0.36, -s * 0.34, s * 0.72, s * 0.68), Radius.circular(s * 0.12)),
      Paint()..color = sand,
    );
    canvas.restore();

    // Front card.
    final front = RRect.fromRectAndRadius(Rect.fromLTWH(s * 0.10, s * 0.18, s * 0.70, s * 0.66), Radius.circular(s * 0.12));
    canvas.drawRRect(front.shift(Offset(s * 0.012, s * 0.02)), Paint()..color = const Color(0x28514740));
    canvas.drawRRect(front, Paint()..color = cream);

    // Header band clipped to the card.
    canvas.save();
    canvas.clipRRect(front);
    canvas.drawRect(Rect.fromLTWH(front.left, front.top, front.width, front.height * 0.26), Paint()..color = terra);
    canvas.restore();

    // Rings.
    final ringW = s * 0.07, ringH = s * 0.15;
    for (final rx in [front.left + front.width * 0.28, front.left + front.width * 0.72]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(rx - ringW / 2, front.top - s * 0.07, ringW, ringH), Radius.circular(ringW / 2)),
        Paint()..color = terraDark,
      );
    }

    // Check.
    final check = Path()
      ..moveTo(front.left + front.width * 0.26, front.top + front.height * 0.60)
      ..lineTo(front.left + front.width * 0.44, front.top + front.height * 0.76)
      ..lineTo(front.left + front.width * 0.76, front.top + front.height * 0.44);
    canvas.drawPath(
      check,
      Paint()
        ..color = cocoa
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.085
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.dark != dark;
}
