import 'package:shared_preferences/shared_preferences.dart';

import 'commands.dart';

/// Einstellbare Werte: welches Symbol pro Befehl gesendet wird
/// und wie oft (in Millisekunden) es wiederholt wird.
class ControlSettings {
  const ControlSettings({required this.symbols, required this.intervalMs});

  final Map<RobotCommand, String> symbols;
  final int intervalMs;

  factory ControlSettings.defaults() => ControlSettings(
        symbols: {for (final c in RobotCommand.values) c: c.defaultSymbol},
        intervalMs: 100,
      );

  String symbolFor(RobotCommand c) {
    final s = symbols[c];
    return (s == null || s.isEmpty) ? c.defaultSymbol : s;
  }

  ControlSettings copyWith({Map<RobotCommand, String>? symbols, int? intervalMs}) =>
      ControlSettings(
        symbols: symbols ?? this.symbols,
        intervalMs: intervalMs ?? this.intervalMs,
      );

  static Future<ControlSettings> load() async {
    final d = ControlSettings.defaults();
    try {
      final p = await SharedPreferences.getInstance();
      return ControlSettings(
        symbols: {
          for (final c in RobotCommand.values)
            c: p.getString('symbol_${c.name}') ?? c.defaultSymbol,
        },
        intervalMs: p.getInt('interval_ms') ?? d.intervalMs,
      );
    } catch (_) {
      return d;
    }
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    for (final c in RobotCommand.values) {
      await p.setString('symbol_${c.name}', symbolFor(c));
    }
    await p.setInt('interval_ms', intervalMs);
  }
}
