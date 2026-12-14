import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../commands.dart';
import '../theme.dart';

/// 3×3-Tastenkreuz wie im Design: vier Richtungen, runde Stopp-Taste
/// in der Mitte. Eine Richtung bleibt aktiv, solange sie gedrückt wird.
class DirectionPad extends StatelessWidget {
  const DirectionPad({
    super.key,
    required this.buttonSize,
    required this.active,
    required this.onPress,
    required this.onRelease,
    required this.onStop,
  });

  /// Kantenlänge einer Taste (Design: 68 px am Handy, 82 px unter Windows).
  final double buttonSize;
  final RobotCommand? active;
  final ValueChanged<RobotCommand> onPress;
  final ValueChanged<RobotCommand> onRelease;
  final VoidCallback onStop;

  /// Gesamtbreite für eine gegebene Tastengröße.
  static double widthFor(double buttonSize) => buttonSize * 3 + buttonSize * 0.09 * 2;

  @override
  Widget build(BuildContext context) {
    final b = buttonSize;
    final gap = b * 0.09;
    final empty = SizedBox.square(dimension: b);

    Widget dir(RobotCommand c) => HoldButton(
          size: b,
          icon: c.icon,
          tooltip: c.label,
          highlighted: active == c,
          onPress: () => onPress(c),
          onRelease: () => onRelease(c),
        );

    Widget row(Widget a, Widget m, Widget z) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [a, SizedBox(width: gap), m, SizedBox(width: gap), z],
        );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row(empty, dir(RobotCommand.forward), empty),
        SizedBox(height: gap),
        row(
          dir(RobotCommand.left),
          HoldButton(
            size: b,
            icon: Icons.stop_rounded,
            iconScale: 0.46,
            tooltip: 'Stopp',
            color: AppColors.danger,
            round: true,
            onPress: onStop,
            onRelease: () {},
          ),
          dir(RobotCommand.right),
        ),
        SizedBox(height: gap),
        row(empty, dir(RobotCommand.backward), empty),
      ],
    );
  }
}

class HoldButton extends StatefulWidget {
  const HoldButton({
    super.key,
    required this.size,
    required this.icon,
    required this.onPress,
    required this.onRelease,
    this.tooltip,
    this.highlighted = false,
    this.color = AppColors.accent,
    this.round = false,
    this.iconScale = 0.5,
  });

  final double size;
  final IconData icon;
  final VoidCallback onPress;
  final VoidCallback onRelease;
  final String? tooltip;
  final bool highlighted;
  final Color color;
  final bool round;
  final double iconScale;

  @override
  State<HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<HoldButton> {
  bool _down = false;

  void _press() {
    setState(() => _down = true);
    HapticFeedback.lightImpact();
    widget.onPress();
  }

  void _up() {
    if (!_down) return;
    setState(() => _down = false);
    widget.onRelease();
  }

  @override
  Widget build(BuildContext context) {
    final on = _down || widget.highlighted;
    final s = widget.size;
    final isStop = widget.color == AppColors.danger;

    final Color fill;
    final Color stroke;
    final Color iconColor;
    if (on) {
      fill = widget.color;
      stroke = widget.color;
      iconColor = AppColors.bg;
    } else if (isStop) {
      fill = widget.color.withValues(alpha: 0.14);
      stroke = widget.color.withValues(alpha: 0.45);
      iconColor = widget.color;
    } else {
      fill = AppColors.surfaceHigh;
      stroke = AppColors.border;
      iconColor = AppColors.text;
    }

    return Semantics(
      button: true,
      label: widget.tooltip,
      child: Listener(
        onPointerDown: (_) => _press(),
        onPointerUp: (_) => _up(),
        onPointerCancel: (_) => _up(),
        child: AnimatedScale(
          scale: _down ? 0.92 : 1,
          duration: const Duration(milliseconds: 90),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: s,
            height: s,
            decoration: BoxDecoration(
              color: fill,
              shape: widget.round ? BoxShape.circle : BoxShape.rectangle,
              borderRadius:
                  widget.round ? null : BorderRadius.circular(s * 0.29),
              border: Border.all(color: stroke, width: 1.5),
              boxShadow: on
                  ? [
                      BoxShadow(
                        color: widget.color.withValues(alpha: 0.4),
                        blurRadius: 22,
                      ),
                    ]
                  : const [],
            ),
            child: Icon(widget.icon, size: s * widget.iconScale, color: iconColor),
          ),
        ),
      ),
    );
  }
}
