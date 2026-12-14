import 'dart:math';

import 'package:flutter/material.dart';

import '../commands.dart';
import '../theme.dart';
import 'hold_button.dart';

/// Steuerring für ein Gelenk: zwei Richtungstasten (oben/unten bzw.
/// links/rechts) und eine runde Stopp-Taste in der Mitte.
class JointRing extends StatelessWidget {
  const JointRing({
    super.key,
    required this.joint,
    required this.size,
    required this.active,
    required this.onPress,
    required this.onRelease,
  });

  final Joint joint;
  final double size;

  /// Gerade gesendete Richtung dieses Gelenks (oder `null`).
  final RobotCommand? active;
  final ValueChanged<RobotCommand> onPress;
  final ValueChanged<RobotCommand> onRelease;

  @override
  Widget build(BuildContext context) {
    final b = size * 0.27;
    final vertical = joint.axis == Axis.vertical;

    Widget dir(RobotCommand c, double pos) => Align(
          alignment: vertical ? Alignment(0, pos) : Alignment(pos, 0),
          child: HoldButton(
            size: b,
            icon: c.icon,
            iconQuarterTurns: c.iconQuarterTurns,
            tooltip: c.label,
            highlighted: active == c,
            onPress: () => onPress(c),
            onRelease: () => onRelease(c),
          ),
        );

    return SizedBox.square(
      dimension: size,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _RingPainter(
                highlight: active == null
                    ? null
                    : _angle(vertical, active!.role == CommandRole.first),
              ),
            ),
          ),
          dir(joint.first, -0.86),
          dir(joint.second, 0.86),
          Center(
            child: HoldButton(
              size: b * 0.9,
              icon: Icons.stop_rounded,
              iconScale: 0.46,
              tooltip: '${joint.label} Stopp',
              color: AppColors.danger,
              round: true,
              onPress: () => onPress(joint.stop),
              onRelease: () {},
            ),
          ),
        ],
      ),
    );
  }

  static double _angle(bool vertical, bool first) => vertical
      ? (first ? -pi / 2 : pi / 2)
      : (first ? pi : 0);
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.highlight});

  /// Winkel der aktiven Seite (oder `null`).
  final double? highlight;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;

    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(
          colors: [AppColors.surfaceHigh, AppColors.surface],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawCircle(
      c,
      r - 1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = AppColors.border,
    );

    final h = highlight;
    if (h != null) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r - 6),
        h - pi / 5,
        2 * pi / 5,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..color = AppColors.accent,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.highlight != highlight;
}
