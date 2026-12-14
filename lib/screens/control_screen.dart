import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ble_controller.dart';
import '../commands.dart';
import '../theme.dart';
import '../widgets/adaptive_sheet.dart';
import '../widgets/direction_pad.dart';
import '../widgets/joystick.dart';
import 'device_sheet.dart';
import 'settings_sheet.dart';

class ControlScreen extends StatelessWidget {
  const ControlScreen({super.key, required this.controller});

  final BleController controller;

  static final _keys = {
    LogicalKeyboardKey.arrowUp: RobotCommand.forward,
    LogicalKeyboardKey.arrowDown: RobotCommand.backward,
    LogicalKeyboardKey.arrowLeft: RobotCommand.left,
    LogicalKeyboardKey.arrowRight: RobotCommand.right,
  };

  /// Pfeiltasten steuern, Leertaste stoppt.
  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    if (e.logicalKey == LogicalKeyboardKey.space) {
      if (e is KeyDownEvent) controller.stop();
      return KeyEventResult.handled;
    }
    final cmd = _keys[e.logicalKey];
    if (cmd == null) return KeyEventResult.ignored;
    if (e is KeyDownEvent) controller.press(cmd);
    if (e is KeyUpEvent) controller.release(only: cmd);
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
                        SizedBox(height: wide ? 24 : 16),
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

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      // Design: Handy 300 px Kreis / 68 px Tasten, Windows 380 px / 82 px.
      double joy;
      double btn;
      if (wide) {
        joy = min(380.0, min(c.maxHeight - 40, c.maxWidth * 0.42));
        btn = min(82.0, (c.maxHeight - 40) / 3.3);
      } else {
        btn = min(68.0, min(c.maxWidth * 0.175, c.maxHeight * 0.11));
        final padH = btn * 3.18 + 30;
        joy = min(300.0, min(c.maxWidth * 0.8, c.maxHeight - padH - 50));
      }
      joy = max(joy, 140.0);
      btn = max(btn, 44.0);

      final joystick = _Labeled(
        label: 'Steuerkreis',
        child: Joystick(
          size: joy,
          onDirection: (d) =>
              d == null ? controller.release() : controller.press(d),
        ),
      );
      final dpad = _Labeled(
        label: wide ? 'Richtungstasten · auch Pfeiltasten' : 'Richtungstasten',
        child: DirectionPad(
          buttonSize: btn,
          active: controller.activeCommand,
          onPress: controller.press,
          onRelease: (cmd) => controller.release(only: cmd),
          onStop: controller.stop,
        ),
      );

      if (wide) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [joystick, dpad],
        );
      }
      return Column(
        children: [
          Expanded(child: Center(child: joystick)),
          const SizedBox(height: 16),
          dpad,
        ],
      );
    });
  }
}

class _Labeled extends StatelessWidget {
  const _Labeled({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        child,
        const SizedBox(height: 10),
        Text(label.toUpperCase(), style: sectionLabel),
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
    final active = controller.activeCommand;
    final shown = active ?? controller.lastSent ?? RobotCommand.stop;
    final symbol = controller.settings.symbolFor(shown);
    final connected = controller.isConnected;
    final lit = active != null && connected;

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
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: lit ? AppColors.accent : AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              symbol,
              style: mono(
                size: 22,
                color: lit ? AppColors.bg : AppColors.text,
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
                      ? (active != null ? 'Sende: ${active.label}' : 'Bereit')
                      : 'Nicht verbunden',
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
