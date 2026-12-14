import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:flutter_classic_bluetooth/flutter_classic_bluetooth.dart';
import 'package:universal_ble/universal_ble.dart';

import 'commands.dart';
import 'settings.dart';

/// Bekannte BLE-„Serial“-Kanäle gängiger Module.
class BleUuids {
  static String normalize(String uuid) {
    final u = uuid.toLowerCase().trim();
    if (u.length == 4) return '0000$u-0000-1000-8000-00805f9b34fb';
    if (u.length == 8) return '$u-0000-1000-8000-00805f9b34fb';
    return u;
  }

  // HM-10, HC-08, JDY-08/09/10, AT-09, CC2541-Module
  static const hm10Service = '0000ffe0-0000-1000-8000-00805f9b34fb';
  static const hm10Char = '0000ffe1-0000-1000-8000-00805f9b34fb';

  // Nordic UART Service (ESP32, nRF52, Arduino Nano 33 BLE, …)
  static const nusService = '6e400001-b5a3-f393-e0a9-e50e24dcca9e';
  static const nusRx = '6e400002-b5a3-f393-e0a9-e50e24dcca9e';

  // Einige chinesische Module (z. B. „BT05“, MLT-BT05)
  static const fff0Service = '0000fff0-0000-1000-8000-00805f9b34fb';
  static const fff2Char = '0000fff2-0000-1000-8000-00805f9b34fb';

  /// (Service, Characteristic) – in dieser Reihenfolge wird gesucht.
  static const uartPairs = <(String, String)>[
    (hm10Service, hm10Char),
    (nusService, nusRx),
    (fff0Service, fff2Char),
  ];

  /// Generische Services, die nie zum Senden benutzt werden.
  static const _ignored = {
    '00001800-0000-1000-8000-00805f9b34fb',
    '00001801-0000-1000-8000-00805f9b34fb',
  };
}

enum LinkState { disconnected, scanning, connecting, connected }

/// BLE (HM-10, ESP32 mit Nordic UART, …) oder klassisches Bluetooth mit
/// Serial Port Profile (HC-05, HC-06, ESP32 mit „BluetoothSerial“, …).
enum LinkKind { ble, classic }

/// Ein gefundenes Gerät – egal über welche Bluetooth-Art.
class FoundDevice {
  FoundDevice.ble(BleDevice d)
      : kind = LinkKind.ble,
        id = d.deviceId,
        name = d.name,
        paired = false,
        _ble = d;

  FoundDevice.classic(BtcDevice d)
      : kind = LinkKind.classic,
        id = d.address,
        name = d.alias ?? d.name,
        paired = d.bondState == BtcBondState.bonded,
        _ble = null;

  final LinkKind kind;
  final String id;
  final String? name;

  /// Nur klassisch: Gerät ist bereits gekoppelt.
  final bool paired;
  final BleDevice? _ble;

  String get key => '${kind.name}:$id';
  bool get hasName => name != null && name!.isNotEmpty;
  String get displayName => hasName ? name! : 'Unbenanntes Gerät';
}

class _UserFacing implements Exception {
  const _UserFacing(this.message);
  final String message;
}

/// Verwaltet die Bluetooth-Verbindung (BLE oder klassisch) und das
/// kontinuierliche Senden.
class BleController extends ChangeNotifier {
  BleController(this._settings);

  ControlSettings _settings;
  ControlSettings get settings => _settings;

  LinkState _state = LinkState.disconnected;
  LinkState get state => _state;
  bool get isConnected => _state == LinkState.connected;

  final _classic = FlutterClassicBluetooth();

  final Map<String, FoundDevice> _found = {};
  List<FoundDevice> get devices {
    final list = _found.values.toList();
    list.sort((a, b) {
      if (a.hasName != b.hasName) return a.hasName ? -1 : 1;
      final byName =
          (a.name ?? '').toLowerCase().compareTo((b.name ?? '').toLowerCase());
      return byName != 0 ? byName : a.kind.index - b.kind.index;
    });
    return list;
  }

  FoundDevice? _device;
  FoundDevice? get device => _device;
  String get deviceName => _device?.displayName ?? 'Unbenanntes Gerät';

  // BLE-Verbindung
  BleCharacteristic? _char;
  bool _withResponse = false;

  // Klassische Verbindung (RFCOMM/SPP)
  BtcConnection? _serial;
  StreamSubscription<Uint8List>? _serialIn;
  StreamSubscription<BtcConnectionState>? _serialState;

  bool get _hasLink => _char != null || _serial != null;

  /// Aktive Richtung je Gelenk – mehrere Gelenke gleichzeitig sind möglich.
  final Map<Joint, RobotCommand> _active = {};
  List<RobotCommand> get activeCommands =>
      [for (final j in Joint.values) if (_active[j] case final c?) c];
  RobotCommand? activeFor(Joint j) => _active[j];

  List<RobotCommand> _lastSent = const [];
  List<RobotCommand> get lastSent => _lastSent;
  int _sentCount = 0;
  int get sentCount => _sentCount;

  String? _error;
  String? get errorMessage => _error;
  void clearError() {
    _error = null;
    notifyListeners();
  }

  StreamSubscription<BleDevice>? _scanSub;
  StreamSubscription<BtcDevice>? _classicScanSub;
  StreamSubscription<bool>? _connSub;
  Timer? _scanTimeout;
  Timer? _repeat;
  bool _writing = false;
  final List<RobotCommand> _queuedStops = [];
  List<RobotCommand>? _queuedMove;

  // ---------------------------------------------------------------- Scan

  /// Sucht gleichzeitig nach BLE-Geräten und klassischen Bluetooth-Geräten.
  Future<void> startScan() async {
    if (_state == LinkState.connecting || isConnected) return;
    _error = null;
    _found.clear();
    _state = LinkState.scanning;
    notifyListeners();

    // Beide Arten unabhängig starten – es reicht, wenn eine klappt.
    final errors = await Future.wait([_startBleScan(), _startClassicScan()]);
    if (_state != LinkState.scanning) return;
    if (errors.every((e) => e != null)) {
      await stopScan();
      _error = errors.first;
      notifyListeners();
      return;
    }

    // Nach 12 s automatisch stoppen (spart Akku).
    _scanTimeout?.cancel();
    _scanTimeout = Timer(const Duration(seconds: 12), () {
      if (_state == LinkState.scanning) stopScan();
    });
  }

  /// Gibt `null` zurück, wenn die Suche läuft, sonst eine Fehlermeldung.
  Future<String?> _startBleScan() async {
    try {
      final avail = await UniversalBle.getBluetoothAvailabilityState();
      if (avail == AvailabilityState.unsupported) {
        throw const _UserFacing(
            'Dieses Gerät unterstützt kein Bluetooth Low Energy.');
      }
      if (avail == AvailabilityState.poweredOff) {
        throw const _UserFacing(
            'Bluetooth ist ausgeschaltet. Bitte in den Einstellungen einschalten.');
      }
      // Android: fragt nach Berechtigungen. Windows: kehrt sofort zurück.
      await UniversalBle.requestPermissions(withAndroidFineLocation: false);

      await _scanSub?.cancel();
      _scanSub = UniversalBle.scanStream.listen(_onBleResult);
      await UniversalBle.startScan();
      return null;
    } catch (e) {
      return e is _UserFacing ? e.message : 'Suche fehlgeschlagen: $e';
    }
  }

  /// Gibt `null` zurück, wenn die Suche läuft, sonst eine Fehlermeldung.
  Future<String?> _startClassicScan() async {
    try {
      if (!await _classic.isSupported()) {
        throw const _UserFacing('Dieses Gerät unterstützt kein Bluetooth.');
      }
      if (!await _classic.isEnabled()) {
        throw const _UserFacing(
            'Bluetooth ist ausgeschaltet. Bitte in den Einstellungen einschalten.');
      }
      // Bereits gekoppelte Geräte (z. B. HC-05) sofort anzeigen.
      for (final d in await _classic.getPairedDevices()) {
        _onClassicResult(d);
      }
      await _classicScanSub?.cancel();
      _classicScanSub = _classic.discoveryResults.listen(_onClassicResult);
      await _classic.startDiscovery();
      return null;
    } catch (e) {
      return switch (e) {
        _UserFacing(:final message) => message,
        BtcException(:final message) => 'Suche fehlgeschlagen: $message',
        _ => 'Suche fehlgeschlagen: $e',
      };
    }
  }

  void _onBleResult(BleDevice d) => _addFound(FoundDevice.ble(d));

  void _onClassicResult(BtcDevice d) {
    // Reine BLE-Geräte kommen schon über die BLE-Suche.
    if (d.type == BtcDeviceType.le) return;
    _addFound(FoundDevice.classic(d));
  }

  void _addFound(FoundDevice d) {
    if (_state != LinkState.scanning) return;
    final old = _found[d.key];
    // Namen behalten, falls ein späteres Ergebnis keinen mitliefert.
    if (old != null && old.hasName && !d.hasName) return;
    _found[d.key] = d;
    notifyListeners();
  }

  Future<void> stopScan() async {
    _scanTimeout?.cancel();
    if (_state == LinkState.scanning) {
      _state = LinkState.disconnected;
      notifyListeners();
    }
    await _stopRadios();
  }

  Future<void> _stopRadios() async {
    await _classicScanSub?.cancel();
    _classicScanSub = null;
    try {
      await UniversalBle.stopScan();
    } catch (_) {}
    try {
      await _classic.stopDiscovery();
    } catch (_) {}
  }

  // ---------------------------------------------------------- Verbinden

  Future<void> connect(FoundDevice d) async {
    if (_state == LinkState.connecting || isConnected) return;
    _scanTimeout?.cancel();
    await _stopRadios();

    _device = d;
    _error = null;
    _state = LinkState.connecting;
    notifyListeners();

    try {
      switch (d.kind) {
        case LinkKind.ble:
          await _connectBle(d._ble!);
        case LinkKind.classic:
          await _connectClassic(d.id);
      }
      _state = LinkState.connected;
      _startRepeat();
      notifyListeners();
    } catch (e) {
      final serial = _serial;
      _teardown();
      _state = LinkState.disconnected;
      _error = switch (e) {
        _UserFacing(:final message) => message,
        TimeoutException() || BtcTimeoutException() =>
          'Zeitüberschreitung beim Verbinden mit „$deviceName“.',
        BtcException(:final message) => 'Verbindung fehlgeschlagen: $message',
        _ => 'Verbindung fehlgeschlagen: $e',
      };
      notifyListeners();
      await _closeLink(d, serial);
    }
  }

  Future<void> _connectBle(BleDevice d) async {
    await d.connect().timeout(const Duration(seconds: 15));
    final services = await d.discoverServices();
    final c = _pickCharacteristic(services);
    if (c == null) {
      throw const _UserFacing(
          'Kein Sende-Kanal gefunden. Erwartet wird ein BLE-UART-Modul (z. B. HM-10 oder ESP32 mit Nordic UART).');
    }
    _char = c;
    _withResponse =
        !c.properties.contains(CharacteristicProperty.writeWithoutResponse);
    _connSub = d.connectionStream.listen(_onConnectionChanged);
  }

  /// Klassisches Bluetooth über das Serial Port Profile (SPP).
  Future<void> _connectClassic(String address) async {
    final conn = await _classic.connect(
      address: address,
      timeout: const Duration(seconds: 15),
    );
    _serial = conn;
    // Eingehende Daten werden nicht gebraucht; das Ende des Streams zeigt
    // aber zuverlässig einen Verbindungsabbruch an.
    _serialIn = conn.input.listen(
      (_) {},
      onDone: () => _onConnectionChanged(false),
      onError: (_) => _onConnectionChanged(false),
    );
    _serialState = conn.stateStream.listen((s) {
      if (s == BtcConnectionState.disconnected) _onConnectionChanged(false);
    });
  }

  BleCharacteristic? _pickCharacteristic(List<BleService> services) {
    for (final (svc, chr) in BleUuids.uartPairs) {
      for (final s in services) {
        if (BleUuids.normalize(s.uuid) != svc) continue;
        for (final c in s.characteristics) {
          if (BleUuids.normalize(c.uuid) == chr) return c;
        }
      }
    }
    // Fallback: erste beschreibbare Characteristic eines eigenen Services.
    for (final s in services) {
      if (BleUuids._ignored.contains(BleUuids.normalize(s.uuid))) continue;
      for (final c in s.characteristics) {
        if (c.properties.contains(CharacteristicProperty.writeWithoutResponse) ||
            c.properties.contains(CharacteristicProperty.write)) {
          return c;
        }
      }
    }
    return null;
  }

  void _onConnectionChanged(bool connected) {
    if (!connected && isConnected) {
      final serial = _serial;
      _teardown();
      _state = LinkState.disconnected;
      _error = 'Verbindung zu „$deviceName“ verloren.';
      notifyListeners();
      unawaited(_closeLink(null, serial));
    }
  }

  Future<void> disconnect() async {
    final d = _device;
    _active.clear();
    if (isConnected) {
      await _send(_allStops);
    }
    final serial = _serial;
    _teardown();
    _state = LinkState.disconnected;
    notifyListeners();
    await _closeLink(d, serial);
  }

  Future<void> _closeLink(FoundDevice? d, BtcConnection? serial) async {
    if (serial != null) {
      try {
        await serial.close();
      } catch (_) {}
      serial.dispose();
    }
    try {
      await d?._ble?.disconnect();
    } catch (_) {}
  }

  void _teardown() {
    _repeat?.cancel();
    _repeat = null;
    _connSub?.cancel();
    _connSub = null;
    _char = null;
    _serialIn?.cancel();
    _serialIn = null;
    _serialState?.cancel();
    _serialState = null;
    _serial = null;
    _writing = false;
    _queuedStops.clear();
    _queuedMove = null;
    _active.clear();
  }

  // ------------------------------------------------------------- Senden

  static final _allStops = [for (final j in Joint.values) j.stop];

  /// Richtung aktivieren – wird danach kontinuierlich gesendet, bis das
  /// Gelenk losgelassen oder gestoppt wird. Ein Stopp-Befehl stoppt sein
  /// Gelenk.
  void press(RobotCommand cmd) {
    if (cmd.isStop) {
      stopJoint(cmd.joint);
      return;
    }
    if (_active[cmd.joint] == cmd) return;
    _active[cmd.joint] = cmd;
    notifyListeners();
    _send([cmd]);
  }

  /// Taste losgelassen: stoppt das Gelenk, wenn genau diese Richtung
  /// noch aktiv ist.
  void release(RobotCommand cmd) {
    if (_active[cmd.joint] != cmd) return;
    stopJoint(cmd.joint);
  }

  /// Sendet einmal das Stopp-Zeichen des Gelenks.
  void stopJoint(Joint j) {
    _active.remove(j);
    notifyListeners();
    _send([j.stop]);
  }

  /// Stoppt alle Gelenke (Leertaste).
  void stopAll() {
    _active.clear();
    notifyListeners();
    _send(_allStops);
  }

  void _startRepeat() {
    _repeat?.cancel();
    _repeat = Timer.periodic(
      Duration(milliseconds: _settings.intervalMs),
      (_) {
        if (_active.isNotEmpty) _send(activeCommands);
      },
    );
  }

  /// Schickt die Zeichen der Befehle in einem Paket (z. B. „ae“, wenn
  /// Arm 1 und Drehen gleichzeitig laufen). Gleiche Zeichen nur einmal.
  Future<void> _send(List<RobotCommand> cmds) async {
    if (!_hasLink || !isConnected || cmds.isEmpty) return;
    if (_writing) {
      // Stopps gehen nie verloren; von Bewegungen zählt nur die neueste.
      if (cmds.first.isStop) {
        _queuedStops.addAll(cmds);
      } else {
        _queuedMove = cmds;
      }
      return;
    }
    _writing = true;
    try {
      final payload = cmds.map(_settings.symbolFor).toSet().join();
      final bytes = Uint8List.fromList(utf8.encode(payload));
      final c = _char;
      final serial = _serial;
      if (c != null) {
        await c.write(bytes, withResponse: _withResponse);
      } else if (serial != null) {
        await serial.output.add(bytes);
      }
      _lastSent = cmds;
      _sentCount++;
      notifyListeners();
    } catch (e) {
      if (isConnected) {
        _error = 'Senden fehlgeschlagen: $e';
        notifyListeners();
      }
    } finally {
      _writing = false;
      // Erst die Stopps, dann nur Bewegungen, die noch aktiv sind.
      final next = [
        ..._queuedStops,
        ...?_queuedMove?.where((c) => _active[c.joint] == c),
      ];
      _queuedStops.clear();
      _queuedMove = null;
      if (next.isNotEmpty) unawaited(_send(next));
    }
  }

  // -------------------------------------------------------- Einstellungen

  Future<void> updateSettings(ControlSettings s) async {
    _settings = s;
    if (isConnected) _startRepeat();
    notifyListeners();
    try {
      await s.save();
    } catch (_) {}
  }

  @override
  void dispose() {
    _scanTimeout?.cancel();
    _scanSub?.cancel();
    _classicScanSub?.cancel();
    final serial = _serial;
    _teardown();
    unawaited(_closeLink(null, serial));
    super.dispose();
  }
}
