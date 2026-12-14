import 'package:flutter/material.dart';

import '../ble_controller.dart';
import '../commands.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets/adaptive_sheet.dart';

Future<void> showSettingsSheet(BuildContext context, BleController controller) {
  return showAdaptiveSheet<void>(
    context: context,
    builder: (_) => _SettingsSheet(controller: controller),
  );
}

class _SettingsSheet extends StatefulWidget {
  const _SettingsSheet({required this.controller});
  final BleController controller;

  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  late final Map<RobotCommand, TextEditingController> _fields = {
    for (final c in RobotCommand.values)
      c: TextEditingController(text: widget.controller.settings.symbolFor(c)),
  };
  late double _interval = widget.controller.settings.intervalMs.toDouble();

  @override
  void dispose() {
    for (final f in _fields.values) {
      f.dispose();
    }
    super.dispose();
  }

  void _save() {
    widget.controller.updateSettings(ControlSettings(
      symbols: {for (final e in _fields.entries) e.key: e.value.text},
      intervalMs: _interval.round(),
    ));
    Navigator.of(context).pop();
  }

  void _reset() {
    final d = ControlSettings.defaults();
    setState(() {
      for (final e in _fields.entries) {
        e.value.text = d.symbolFor(e.key);
      }
      _interval = d.intervalMs.toDouble();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, 28 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Einstellungen',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text('Welches Zeichen wird pro Befehl gesendet?',
                style: TextStyle(fontSize: 14, color: AppColors.textDim)),
            const SizedBox(height: 18),
            for (final j in Joint.values) ...[
              _JointRow(joint: j, fields: _fields),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                const Expanded(
                  child: Text('Wiederholung', style: TextStyle(fontSize: 15)),
                ),
                Text('alle ${_interval.round()} ms',
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.accent)),
              ],
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                overlayShape: SliderComponentShape.noOverlay,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Slider(
                  value: _interval,
                  min: 50,
                  max: 500,
                  divisions: 9,
                  label: '${_interval.round()} ms',
                  onChanged: (v) => setState(() => _interval = v),
                ),
              ),
            ),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('50 ms',
                    style: TextStyle(fontSize: 12, color: AppColors.textDim)),
                Text('500 ms',
                    style: TextStyle(fontSize: 12, color: AppColors.textDim)),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                TextButton(
                    onPressed: _reset, child: const Text('Standardwerte')),
                const Spacer(),
                FilledButton(onPressed: _save, child: const Text('Speichern')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Ein Gelenk: Name und die drei Zeichen (Richtung 1, Stopp, Richtung 2).
class _JointRow extends StatelessWidget {
  const _JointRow({required this.joint, required this.fields});
  final Joint joint;
  final Map<RobotCommand, TextEditingController> fields;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(joint.label, style: const TextStyle(fontSize: 15)),
          ),
          for (final c in [joint.first, joint.stop, joint.second]) ...[
            const SizedBox(width: 8),
            _SymbolField(command: c, controller: fields[c]!),
          ],
        ],
      ),
    );
  }
}

class _SymbolField extends StatelessWidget {
  const _SymbolField({required this.command, required this.controller});
  final RobotCommand command;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: command.label,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RotatedBox(
            quarterTurns: command.iconQuarterTurns,
            child: Icon(command.icon,
                size: 18,
                color: command.isStop ? AppColors.danger : AppColors.textDim),
          ),
          const SizedBox(width: 2),
          SizedBox(
            width: 44,
            height: 40,
            child: TextField(
              controller: controller,
              maxLength: 4,
              textAlign: TextAlign.center,
              textAlignVertical: TextAlignVertical.center,
              style: mono(size: 16),
              decoration: InputDecoration(
                counterText: '',
                isDense: true,
                filled: true,
                fillColor: AppColors.bg,
                contentPadding: EdgeInsets.zero,
                semanticCounterText: '',
                hintText: command.defaultSymbol,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide:
                      const BorderSide(color: AppColors.border, width: 1.5),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide:
                      const BorderSide(color: AppColors.accent, width: 1.5),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
