import 'package:flutter/material.dart';

import '../ble_controller.dart';
import '../theme.dart';
import '../widgets/adaptive_sheet.dart';

/// Geräteliste: Bottom-Sheet auf Android, Dialog unter Windows.
Future<void> showDeviceSheet(BuildContext context, BleController controller) {
  controller.startScan();
  return showAdaptiveSheet<void>(
    context: context,
    builder: (_) => _DeviceSheet(controller: controller),
  ).whenComplete(() {
    if (controller.state == LinkState.scanning) controller.stopScan();
  });
}

class _DeviceSheet extends StatelessWidget {
  const _DeviceSheet({required this.controller});
  final BleController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final scanning = controller.state == LinkState.scanning;
        final devices = controller.devices;
        final subtitle = scanning
            ? 'Suche nach Bluetooth-Geräten …'
            : devices.isEmpty
                ? 'Keine Geräte gefunden'
                : '${devices.length} ${devices.length == 1 ? 'Gerät' : 'Geräte'} gefunden';

        return ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.75),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Gerät auswählen',
                              style: TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 2),
                          Text(subtitle,
                              style: const TextStyle(
                                  fontSize: 13, color: AppColors.textDim)),
                        ],
                      ),
                    ),
                    if (scanning)
                      const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.accent,
                          backgroundColor: AppColors.border,
                        ),
                      )
                    else
                      IconButton(
                        tooltip: 'Erneut suchen',
                        onPressed: controller.startScan,
                        icon: const Icon(Icons.refresh_rounded,
                            color: AppColors.accent),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                if (devices.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Text(
                      scanning
                          ? 'Gleich geht’s los …'
                          : 'Ist die Platine eingeschaltet und in Reichweite?',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textDim),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: devices.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final d = devices[i];
                        final kind = switch (d.kind) {
                          LinkKind.ble => 'BLE',
                          LinkKind.classic =>
                            d.paired ? 'Bluetooth · gekoppelt' : 'Bluetooth',
                        };
                        return _DeviceTile(
                          name: d.displayName,
                          id: '$kind · ${d.id}',
                          onTap: () {
                            Navigator.of(context).pop();
                            controller.connect(d);
                          },
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 16),
                const Text(
                  'BLE-Module (z. B. HM-10) und klassisches Bluetooth '
                  '(z. B. HC-05). HC-05/06 am besten vorher in den '
                  'Bluetooth-Einstellungen koppeln (PIN meist 1234).',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.textDim),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({required this.name, required this.id, required this.onTap});
  final String name;
  final String id;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.memory_rounded,
                      size: 20, color: AppColors.accent),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(id,
                          overflow: TextOverflow.ellipsis,
                          style: mono(
                              size: 12,
                              weight: FontWeight.w400,
                              color: AppColors.textDim)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: AppColors.textDim),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
