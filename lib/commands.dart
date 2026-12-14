import 'package:flutter/material.dart';

/// Alle Befehle, die an den Roboterarm geschickt werden können.
///
/// Die Standard-Symbole lassen sich in der App unter „Einstellungen“
/// ändern – oder hier direkt im Code.
enum RobotCommand {
  forward('Vorwärts', Icons.keyboard_arrow_up_rounded, 'v'),
  backward('Rückwärts', Icons.keyboard_arrow_down_rounded, 'r'),
  left('Links', Icons.keyboard_arrow_left_rounded, 'l'),
  right('Rechts', Icons.keyboard_arrow_right_rounded, 'e'),
  stop('Stopp', Icons.stop_rounded, 's');

  const RobotCommand(this.label, this.icon, this.defaultSymbol);

  final String label;
  final IconData icon;
  final String defaultSymbol;

  static const directions = [forward, backward, left, right];
}
