import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ble_controller.dart';
import '../commands.dart';
import '../theme.dart';
import '../widgets/adaptive_sheet.dart';
import '../widgets/joint_ring.dart';
import 'device_sheet.dart';
import 'settings_sheet.dart';

class ControlScreen extends StatelessWidget {
  const ControlScreen({super.key, required this.controller});

  final BleController controller;

  /// Tastatur (Windows): je Gelenk zwei Tasten, Leertaste stoppt alles.
  static final _keys = {
    LogicalKeyboardKey.keyQ: RobotCommand.arm1Up,
    LogicalKeyboardKey.keyA: RobotCommand.arm1Down,
    LogicalKeyboardKey.keyW: RobotCommand.arm2Up,
    LogicalKeyboardKey.keyS: RobotCommand.arm2Down,
    LogicalKeyboardKey.arrowLeft: RobotCommand.rotateLeft,
    LogicalKeyboardKey.arrowRight: RobotCommand.rotateRight,
    LogicalKeyboardKey.keyE: RobotCommand.gripClose,
    LogicalKeyboardKey.keyD: RobotCommand.gripOpen,
  };

  static const keyboardHint =
      'Tastatur: Q/A Arm 1 · W/S Arm 2 · ←/→ Drehen · E/D Greifen · Leertaste Stopp';

  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    if (e.logicalKey == LogicalKeyboardKey.space) {
      if (e is KeyDownEvent) controller.stopAll();
      return KeyEventResult.handled;
    }
    final cmd = _keys[e.logicalKey];
    if (cmd == null) return KeyEventResult.ignored;
    if (e is KeyDownEvent) controller.press(cmd);
    if (e is KeyUpEvent) controller.release(cmd);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: true,
      onKeyEvent: _onKey,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => Scaffold(
          body: SafeArea(
            child: LayoutBuilder(builder: (context, c) {
              final wide = c.maxWidth > c.maxHeight * 1.15 &&
                  c.maxWidth > desktopBreakpoint;
              return Padding(
                padding: wide
                    ? const EdgeInsets.fromLTRB(24, 24, 24, 28)
                    : const EdgeInsets.all(20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1120),
                    child: Column(
                      children: [
                        _Header(controller: controller, wide: wide),
                        if (controller.errorMessage != null)
                          _ErrorBanner(
                            message: controller.errorMessage!,
                            onClose: controller.clearError,
                          ),
                        Expanded(
                          child: _Controls(controller: controller, wide: wide),
                        ),
                        if (wide) ...[
                          Text(keyboardHint.toUpperCase(), style: sectionLabel),
                          const SizedBox(height: 16),
                        ] else
                          const SizedBox(height: 16),
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 520),
                            child: _StatusBar(controller: controller),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ Kopf

class _Header extends StatelessWidget {
  const _Header({required this.controller, required this.wide});
  final BleController controller;
  final bool wide;

  Future<void> _onConnectTap(BuildContext context) async {
    switch (controller.state) {
      case LinkState.connected:
        await controller.disconnect();
      case LinkState.connecting:
        break;
      case LinkState.scanning:
      case LinkState.disconnected:
        await showDeviceSheet(context, controller);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (controller.state) {
      LinkState.connected => ('Verbunden', AppColors.success),
      LinkState.connecting => ('Verbinde …', AppColors.warning),
      LinkState.scanning => ('Suche …', AppColors.warning),
      LinkState.disconnected => ('Verbinden', AppColors.textDim),
    };
    final linked = controller.isConnected ||
        controller.state == LinkState.connecting;
    final subtitle = linked ? controller.deviceName : 'Keine Verbindung';
    final h = wide ? 44.0 : 40.0;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Roboterarm',
                style: TextStyle(
                  fontSize: wide ? 26 : 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 13, color: AppColors.textDim),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Material(
          color: color.withValues(alpha: 0.12),
          shape: StadiumBorder(
              side: BorderSide(color: color.withValues(alpha: 0.4))),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => _onConnectTap(context),
            child: SizedBox(
              height: h,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: wide ? 16 : 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      controller.isConnected
                          ? Icons.bluetooth_connected_rounded
                          : linked || controller.state == LinkState.scanning
                              ? Icons.bluetooth_searching_rounded
                              : Icons.bluetooth_rounded,
                      size: 18,
                      color: color,
                    ),
                    const SizedBox(width: 6),
                    Text(label,
                        style: TextStyle(
                            color: color,
                            fontSize: 14,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Material(
          color: wide ? AppColors.surface : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: wide
                ? const BorderSide(color: AppColors.border)
                : BorderSide.none,
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => showSettingsSheet(context, controller),
            child: const SizedBox.square(
              dimension: 44,
              child: Tooltip(
                message: 'Einstellungen',
                child: Icon(Icons.tune_rounded,
                    size: 22, color: AppColors.textDim),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onClose});
  final String message;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: AppColors.danger, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: const TextStyle(fontSize: 13)),
          ),
          IconButton(
            tooltip: 'Schließen',
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded,
                size: 18, color: AppColors.textDim),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------ Steuerung

class _Controls extends StatelessWidget {
  const _Controls({required this.controller, required this.wide});
  final BleController controller;
  final bool wide;

  /// Platz unter jedem Ring für Name und Zeichen.
  static const _labelH = 44.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      // Windows/quer: 4 Ringe nebeneinander, Handy: 2 × 2.
      final cols = wide ? 4 : 2;
      final rows = wide ? 1 : 2;
      const gap = 16.0;
      var ring = min(
        (c.maxWidth - gap * (cols + 1)) / cols,
        (c.maxHeight - gap * (rows - 1)) / rows - _labelH,
      );
      ring = ring.clamp(120.0, wide ? 260.0 : 220.0);

      Widget cell(Joint j) => _LabeledRing(
            joint: j,
            size: ring,
            controller: controller,
          );

      if (wide) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [for (final j in Joint.values) cell(j)],
        );
      }
      return Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [cell(Joint.arm1), cell(Joint.arm2)],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [cell(Joint.rotate), cell(Joint.grip)],
          ),
        ],
      );
    });
  }
}

class _LabeledRing extends StatelessWidget {
  const _LabeledRing({
    required this.joint,
    required this.size,
    required this.controller,
  });
  final Joint joint;
  final double size;
  final BleController controller;

  @override
  Widget build(BuildContext context) {
    final s = controller.settings;
    final symbols = [joint.first, joint.stop, joint.second]
        .map(s.symbolFor)
        .join(' · ');
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        JointRing(
          joint: joint,
          size: size,
          active: controller.activeFor(joint),
          onPress: controller.press,
          onRelease: controller.release,
        ),
        const SizedBox(height: 8),
        Text(joint.label.toUpperCase(), style: sectionLabel),
        const SizedBox(height: 2),
        Text(symbols,
            style: mono(
                size: 11, weight: FontWeight.w400, color: AppColors.textDim)),
      ],
    );
  }
}

// ------------------------------------------------------------ Statusleiste

String _formatCount(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.controller});
  final BleController controller;

  @override
  Widget build(BuildContext context) {
    final active = controller.activeCommands;
    final shown = active.isNotEmpty
        ? active
        : controller.lastSent.isNotEmpty
            ? controller.lastSent
            : [RobotCommand.arm1Stop];
    final symbol =
        shown.map(controller.settings.symbolFor).toSet().join();
    final connected = controller.isConnected;
    final lit = active.isNotEmpty && connected;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 48,
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: lit ? AppColors.accent : AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                symbol,
                style: mono(
                  size: 22,
                  color: lit ? AppColors.bg : AppColors.text,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  connected
                      ? (active.isNotEmpty
                          ? 'Sende: ${active.map((c) => c.label).join(' + ')}'
                          : 'Bereit')
                      : 'Nicht verbunden',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  connected
                      ? 'alle ${controller.settings.intervalMs} ms · '
                          '${_formatCount(controller.sentCount)} gesendet'
                      : 'Tippe oben auf „Verbinden“',
                  style:
                      const TextStyle(color: AppColors.textDim, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
