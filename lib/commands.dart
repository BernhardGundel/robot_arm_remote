import 'package:flutter/material.dart';

/// Die vier Gelenke des Roboterarms – je ein Steuerring in der App.
enum Joint {
  arm1('Arm 1', Axis.vertical),
  arm2('Arm 2', Axis.vertical),
  rotate('Drehen', Axis.horizontal),
  grip('Greifen', Axis.vertical);

  const Joint(this.label, this.axis);

  final String label;

  /// Anordnung der beiden Tasten im Ring (oben/unten oder links/rechts).
  final Axis axis;

  /// Obere bzw. linke Taste.
  RobotCommand get first =>
      RobotCommand.values.firstWhere((c) => c.joint == this && c.role == CommandRole.first);

  /// Untere bzw. rechte Taste.
  RobotCommand get second =>
      RobotCommand.values.firstWhere((c) => c.joint == this && c.role == CommandRole.second);

  /// Mitte des Rings.
  RobotCommand get stop =>
      RobotCommand.values.firstWhere((c) => c.joint == this && c.role == CommandRole.stop);
}

enum CommandRole { first, second, stop }

/// Alle Befehle, die an den Roboterarm geschickt werden können.
///
/// Die Standard-Zeichen lassen sich in der App unter „Einstellungen“
/// ändern – oder hier direkt im Code.
enum RobotCommand {
  arm1Up(Joint.arm1, CommandRole.first, 'hoch', 'a'),
  arm1Down(Joint.arm1, CommandRole.second, 'runter', 'b'),
  arm1Stop(Joint.arm1, CommandRole.stop, 'Stopp', 'x'),
  arm2Up(Joint.arm2, CommandRole.first, 'hoch', 'c'),
  arm2Down(Joint.arm2, CommandRole.second, 'runter', 'd'),
  arm2Stop(Joint.arm2, CommandRole.stop, 'Stopp', 'x'),
  rotateLeft(Joint.rotate, CommandRole.first, 'links', 'e'),
  rotateRight(Joint.rotate, CommandRole.second, 'rechts', 'f'),
  rotateStop(Joint.rotate, CommandRole.stop, 'Stopp', 'x'),
  gripClose(Joint.grip, CommandRole.first, 'zu', 'g'),
  gripOpen(Joint.grip, CommandRole.second, 'auf', 'h'),
  gripStop(Joint.grip, CommandRole.stop, 'Stopp', 'x');

  const RobotCommand(this.joint, this.role, this.action, this.defaultSymbol);

  final Joint joint;
  final CommandRole role;
  final String action;
  final String defaultSymbol;

  bool get isStop => role == CommandRole.stop;

  /// z. B. „Arm 1 hoch“.
  String get label => '${joint.label} $action';

  IconData get icon => switch (this) {
        arm1Up || arm2Up => Icons.keyboard_arrow_up_rounded,
        arm1Down || arm2Down => Icons.keyboard_arrow_down_rounded,
        rotateLeft => Icons.rotate_left_rounded,
        rotateRight => Icons.rotate_right_rounded,
        // Pfeile zur Mitte bzw. nach außen – wie Greiferbacken.
        gripClose => Icons.compress_rounded,
        gripOpen => Icons.expand_rounded,
        arm1Stop || arm2Stop || rotateStop || gripStop => Icons.stop_rounded,
      };

  /// Die Greifer-Symbole werden quer gedreht, damit die Backen
  /// seitlich auf- und zugehen.
  int get iconQuarterTurns => joint == Joint.grip && !isStop ? 1 : 0;
}
