import 'package:material_ui/material_ui.dart';

/// Stored icon value for the custom CS2 badge (not an emoji).
const habitIconCs2 = 'cs2';

const _cs2Dark = Color(0xFF2B2F36);
const _cs2Orange = Color(0xFFE8A33D);

/// Plain-text form of a habit icon, for String-only labels (menus, dropdowns).
/// The CS2 badge cannot be a String, so it becomes the text 'CS2'.
String habitIconText(String icon) => icon == habitIconCs2 ? 'CS2' : icon;

/// Renders a habit icon: an emoji as Text at [size] (font size), or the custom
/// CS2 badge sized [size] x [size].
class HabitIcon extends StatelessWidget {
  const HabitIcon({super.key, required this.icon, this.size = 28});

  final String icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (icon == habitIconCs2) {
      return _Cs2Badge(size: size);
    }
    return Text(
      icon,
      style: TextStyle(fontSize: size, height: 1.1),
      textScaler: TextScaler.noScaling,
    );
  }
}

/// Dark rounded square with an orange crosshair and bold "CS2" label.
class _Cs2Badge extends StatelessWidget {
  const _Cs2Badge({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _cs2Dark,
          borderRadius: BorderRadius.circular(size * 0.25),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(size: Size.square(size), painter: _CrosshairPainter()),
            Positioned(
              left: 0,
              right: 0,
              bottom: size * 0.08,
              child: Text(
                'CS2',
                textAlign: TextAlign.center,
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  color: _cs2Orange,
                  fontSize: size * 0.27,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thin orange circle with four short ticks (N, S, E, W), in the upper part of the badge.
class _CrosshairPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final center = Offset(s / 2, s * 0.38);
    final radius = s * 0.2;
    final stroke = Paint()
      ..color = _cs2Orange
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.05
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, stroke);

    final inner = radius + s * 0.04;
    final outer = radius + s * 0.15;
    canvas.drawLine(center.translate(0, -inner), center.translate(0, -outer), stroke);
    canvas.drawLine(center.translate(0, inner), center.translate(0, outer), stroke);
    canvas.drawLine(center.translate(-inner, 0), center.translate(-outer, 0), stroke);
    canvas.drawLine(center.translate(inner, 0), center.translate(outer, 0), stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
