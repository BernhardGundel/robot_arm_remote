# Roboterarm-Fernbedienung (Flutter · Android & Windows)

<p align="center">
  <img src="docs/screenshot-windows.png" alt="Windows-Ansicht mit vier Steuerringen nebeneinander" width="640">
  &nbsp;
  <img src="docs/screenshot-handy.png" alt="Handy-Ansicht mit vier Steuerringen im 2×2-Raster" width="174">
</p>

Steuert einen Roboterarm per **Bluetooth Low Energy** oder **klassischem
Bluetooth** (Serial Port Profile). Für jedes Gelenk gibt es einen Steuerring:
Solange eine Taste gedrückt ist, wird ihr Zeichen kontinuierlich gesendet
(Standard: alle 100 ms). Beim Loslassen – oder beim Tippen auf die Mitte des
Rings – wird einmal das **Stopp**-Zeichen des Rings gesendet. Mehrere Ringe
lassen sich gleichzeitig bedienen; die Zeichen kommen dann zusammen an
(z. B. `ae` für Arm 1 hoch + Drehen links).

| Ring    | Taste 1       | Mitte     | Taste 2         |
|---------|---------------|-----------|-----------------|
| Arm 1   | hoch `a`      | Stopp `x` | runter `b`      |
| Arm 2   | hoch `c`      | Stopp `x` | runter `d`      |
| Drehen  | links `e`     | Stopp `x` | rechts `f`      |
| Greifen | zu `g`        | Stopp `x` | auf `h`         |

Unter Windows (oder am Handy mit Tastatur): **Q/A** Arm 1, **W/S** Arm 2,
**←/→** Drehen, **E/D** Greifen, **Leertaste** stoppt alles.

Die Zeichen und das Sende-Intervall lassen sich in der App unter
**Einstellungen** (Regler-Symbol oben rechts) ändern; die Standardwerte stehen
in `lib/commands.dart`.

## Download

Fertige Builds gibt es unter **Releases**:

- `Roboterarm-<Version>.apk` – auf dem Handy öffnen und installieren
  („Installation aus unbekannten Quellen“ erlauben).
- `Roboterarm-<Version>-Windows.zip` – entpacken, `robot_arm_remote.exe` starten.

## Neue Version veröffentlichen

Ein Tag mit `v` davor startet den automatischen Build (GitHub Actions,
`.github/workflows/release.yml`). Nach ca. 10 Minuten hängen APK und
Windows-ZIP am neuen Release:

```bash
git tag v1.1.0
git push origin v1.1.0
```

Die APK wird mit dem eigenen Schlüssel aus den Repository-Secrets
(`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`,
`ANDROID_KEY_PASSWORD`) signiert, damit Updates sich über die installierte
Version installieren lassen. Lokal liest der Build `android/key.properties`
(nicht im Repository); fehlt sie, wird mit dem Debug-Schlüssel signiert.

## Selbst bauen

```bash
flutter pub get
```

### Android
```bash
flutter run            # Handy per USB angeschlossen
flutter build apk      # APK unter build/app/outputs/flutter-apk/
```

### Windows
Voraussetzung: **Visual Studio 2022** (nicht VS Code) mit der Workload
„Desktopentwicklung mit C++“ und Windows 10 (Version 1709 oder neuer) oder
Windows 11. Der PC braucht einen Bluetooth-Adapter, der **Bluetooth LE**
(ab Bluetooth 4.0) kann.

```bash
flutter run -d windows
flutter build windows  # Ergebnis in build/windows/x64/runner/Release/
```
Zum Weitergeben den kompletten `Release`-Ordner kopieren (nicht nur die .exe).

Fenstertitel und Startgröße: in `windows/runner/main.cpp` die Zeile
```cpp
if (!window.Create(L"robot_arm_remote", origin, size)) {
```
ändern zu
```cpp
if (!window.Create(L"Roboterarm", origin, size)) {
```
Die Startgröße steht direkt darüber (`Win32Window::Size size(1280, 720);`).

Ein BLE-Modul muss unter Windows **nicht** vorher in den
Bluetooth-Einstellungen gekoppelt werden – die App findet es selbst.
Ein klassisches Modul (HC-05/06) dagegen **vorher koppeln**
(Einstellungen › Bluetooth › Gerät hinzufügen, PIN meist `1234` oder `0000`).

## Welche Bluetooth-Hardware passt?

Die App sucht gleichzeitig nach BLE- und klassischen Bluetooth-Geräten. In der
Geräteliste steht bei jedem Eintrag „BLE“ oder „Bluetooth“.

### Klassisches Bluetooth (SPP)

- **HC-05, HC-06**, ESP32 mit `BluetoothSerial`, andere SPP-Module
- Bereits gekoppelte Geräte erscheinen sofort in der Liste.
- Am Handy kann auch ein ungekoppeltes Modul gewählt werden; Android fragt
  dann nach der PIN. Unter Windows bitte vorher koppeln (siehe oben).
- Ein ESP32 kann in der Liste zweimal auftauchen (BLE und Bluetooth) –
  nimm den Eintrag passend zu deinem Sketch.

### Bluetooth Low Energy

Erkannt werden automatisch:

- **HM-10, HC-08, JDY-08/09/10, AT-09** – Service `FFE0`, Characteristic `FFE1`
- **ESP32 / nRF52 / Arduino Nano 33 BLE** mit *Nordic UART Service*
  (`6E400001-…`, RX `6E400002-…`)
- Module mit Service `FFF0` / Characteristic `FFF2`

Eigene UUIDs trägst du in `lib/ble_controller.dart` in `BleUuids` ein.

## Auf der Platine empfangen (Beispiel Arduino + HM-10)

```cpp
#include <SoftwareSerial.h>
SoftwareSerial bt(10, 11);  // RX, TX

void setup() { bt.begin(9600); }

void loop() {
  if (bt.available()) {
    switch (bt.read()) {
      case 'a': /* Arm 1 hoch    */ break;
      case 'b': /* Arm 1 runter  */ break;
      case 'c': /* Arm 2 hoch    */ break;
      case 'd': /* Arm 2 runter  */ break;
      case 'e': /* Drehen links  */ break;
      case 'f': /* Drehen rechts */ break;
      case 'g': /* Greifer zu    */ break;
      case 'h': /* Greifer auf   */ break;
      case 'x': /* Stopp         */ break;
    }
  }
}
```
Haben alle Ringe dasselbe Stopp-Zeichen (`x`), weiß die Platine nicht, welcher
Ring losgelassen wurde – sie sollte dann alles anhalten, was in den letzten
~300 ms kein Zeichen bekommen hat. Wer einzelne Gelenke gezielt stoppen will,
gibt jedem Ring in den Einstellungen ein eigenes Stopp-Zeichen (z. B. `w`,
`y`, `z`, `x`).
Tipp: Wenn länger als ~300 ms kein Zeichen ankommt, sollte die Platine selbst
anhalten – so bleibt der Arm auch bei Verbindungsabbruch stehen.

## Aufbau

```
lib/
  main.dart                   App-Start
  commands.dart               Befehle + Standard-Zeichen
  settings.dart               Einstellungen (gespeichert)
  ble_controller.dart         Bluetooth, Verbinden, kontinuierliches Senden
  theme.dart                  Farben & Schriften aus dem Design
  widgets/joint_ring.dart     Steuerring je Gelenk
  widgets/hold_button.dart    Taste, die beim Halten sendet
  widgets/adaptive_sheet.dart Bottom-Sheet (Handy) bzw. Dialog (Windows)
  screens/                    Hauptbildschirm, Geräteauswahl, Einstellungen
```

## Lizenz

[MIT](LICENSE)
