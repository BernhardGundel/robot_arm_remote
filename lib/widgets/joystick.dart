import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../commands.dart';
import '../theme.dart';

/// Runder Steuerkreis. Meldet die Richtung (oder `null` in der Mitte
/// bzw. beim Loslassen) über [onDirection].
class Joystick extends StatefulWidget {
  const Joystick({super.key, required this.size, required this.onDirection});

  final double size;
  final ValueChanged<RobotCommand?> onDirection;

  /// Anteil des Radius, in dem noch nichts passiert.
  static const deadZone = 0.3;

  @override
  State<Joystick> createState() => _JoystickState();
}

class _JoystickState extends State<Joystick>
    with SingleTickerProviderStateMixin {
  Offset _knob = Offset.zero; // normalisiert, Länge 0..1
  Offset _releaseFrom = Offset.zero;
  RobotCommand? _dir;
  bool _dragging = false;

  late final AnimationController _spring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  )..addListener(() {
      setState(() {
        _knob = Offset.lerp(_releaseFrom, Offset.zero,
            Curves.easeOutBack.transform(_spring.value))!;
      });
    });

  @override
  void dispose() {
    _spring.dispose();
    super.dispose();
  }

  void _update(Offset local) {
    _spring.stop();
    final r = widget.size / 2;
    var v = (local - Offset(r, r)) / r;
    if (v.distance > 1) v = v / v.distance;
    setState(() {
      _knob = v;
      _dragging = true;
    });
    _setDir(_directionFor(v));
  }

  void _release() {
    _releaseFrom = _knob;
    _dragging = false;
    _spring.forward(from: 0);
    _setDir(null);
  }

  RobotCommand? _directionFor(Offset v) {
    if (v.distance < Joystick.deadZone) return null;
    if (v.dx.abs() > v.dy.abs()) {
      return v.dx > 0 ? RobotCommand.right : RobotCommand.left;
    }
    return v.dy < 0 ? RobotCommand.forward : RobotCommand.backward;
  }

  void _setDir(RobotCommand? d) {
    if (d == _dir) return;
    setState(() => _dir = d);
    if (d != null) HapticFeedback.selectionClick();
    widget.onDirection(d);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final knob = s * 0.36;
    return SizedBox.square(
      dimension: s,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanDown: (d) => _update(d.localPosition),
        onPanUpdate: (d) => _update(d.localPosition),
        onPanEnd: (_) => _release(),
        onPanCancel: _release,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size.square(s),
              painter: _JoystickPainter(active: _dir),
            ),
            Transform.translate(
              offset: _knob * (s / 2 - knob / 2),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: knob,
                height: knob,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: _dragging
                        ? [AppColors.accent, AppColors.accentDeep]
                        : [const Color(0xFF3A4352), const Color(0xFF262D38)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (_dragging ? AppColors.accent : Colors.black)
                          .withValues(alpha: _dragging ? 0.45 : 0.5),
                      blurRadius: _dragging ? 28 : 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Center(
                  child: Container(
                    width: knob * 0.34,
                    height: knob * 0.34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JoystickPainter extends CustomPainter {
  _JoystickPainter({required this.active});

  final RobotCommand? active;

  static double _angle(RobotCommand c) => switch (c) {
        RobotCommand.forward => -pi / 2,
        RobotCommand.right => 0,
        RobotCommand.backward => pi / 2,
        RobotCommand.left => pi,
        RobotCommand.stop => 0,
      };

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;

    // Grundfläche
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

    // Totzone
    canvas.drawCircle(
      c,
      r * Joystick.deadZone,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.05),
    );

    // Aktiver Sektor
    final a = active;
    if (a != null) {
      final rect = Rect.fromCircle(center: c, radius: r - 7);
      canvas.drawArc(
        rect,
        _angle(a) - pi / 5,
        2 * pi / 5,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round
          ..color = AppColors.accent,
      );
    }

    // Richtungs-Pfeile
    for (final d in RobotCommand.directions) {
      final ang = _angle(d);
      final dir = Offset(cos(ang), sin(ang));
      final perp = Offset(-sin(ang), cos(ang));
      final tip = c + dir * (r * 0.86);
      final base = c + dir * (r * 0.78);
      final w = perp * (r * 0.07);
      final path = Path()
        ..moveTo((base + w).dx, (base + w).dy)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo((base - w).dx, (base - w).dy);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = d == active
              ? AppColors.accent
              : AppColors.textDim.withValues(alpha: 0.5),
      );
    }
  }

  @override
  bool shouldRepaint(_JoystickPainter old) => old.active != active;
}
