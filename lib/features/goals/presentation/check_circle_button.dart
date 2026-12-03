import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// Round check button: terracotta fill with an animated tick when [done].
/// Shared by the goal and habit check-ins.
class CheckCircleButton extends StatelessWidget {
  const CheckCircleButton({
    super.key,
    required this.done,
    required this.tooltip,
    required this.onTap,
    this.size = 34,
  });

  final bool done;
  final String tooltip;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final p = context.palette;
    final borderColor = done ? p.accent : scheme.outline;

    return Semantics(
      button: true,
      checked: done,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? p.accent : Colors.transparent,
                border: Border.all(color: borderColor, width: 2),
              ),
              child: Center(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: done ? 1 : 0,
                  child: Icon(Icons.check_rounded, size: size * 0.53, color: p.onAccent),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
