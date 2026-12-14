# Roboterarm-Fernbedienung (Flutter · Android & Windows)

Steuert einen Roboterarm per **Bluetooth Low Energy** oder **klassischem
Bluetooth** (Serial Port Profile). Solange eine Richtung
gedrückt bzw. der Steuerkreis ausgelenkt ist, wird das passende Zeichen
kontinuierlich gesendet (Standard: alle 100 ms). Beim Loslassen wird einmal
**Stopp** gesendet.

| Befehl    | Zeichen |
|-----------|---------|
| Vorwärts  | `v`     |
| Rückwärts | `r`     |
| Links     | `l`     |
| Rechts    | `e`     |
| Stopp     | `s`     |

Unter Windows (oder am Handy mit Tastatur): **Pfeiltasten** steuern,
**Leertaste** stoppt.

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
      case 'v': /* vorwärts  */ break;
      case 'r': /* rückwärts */ break;
      case 'l': /* links     */ break;
      case 'e': /* rechts    */ break;
      case 's': /* stopp     */ break;
    }
  }
}
```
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
  widgets/joystick.dart       Steuerkreis
  widgets/direction_pad.dart  Richtungstasten + Stopp
  widgets/adaptive_sheet.dart Bottom-Sheet (Handy) bzw. Dialog (Windows)
  screens/                    Hauptbildschirm, Geräteauswahl, Einstellungen
```
