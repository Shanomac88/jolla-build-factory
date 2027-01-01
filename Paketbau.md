# Jolla Build Factory · Vom Quellstand zum geprüften ARM64-Paket

Auf dem Telefon erscheint „Labor A“, obwohl die neue Version „Labor B“ anzeigen soll. Liegt der Fehler im Quellcode, im erzeugten RPM oder bei der Installation? In diesem Workshop baust du zwei unterscheidbare Versionen derselben Sailfish-App. An jeder Station hältst du fest, welchen Stand du gerade vor dir hast.

Die [Projektübersicht](README.md) beschreibt die automatisierte Build Factory und einen früheren erfolgreichen Gerätetest. Öffentlich verfügbar ist die [QML-Infoseite](FirstPage.qml). Das vollständige App-Projekt erzeugst du mit der offiziellen SDK-Vorlage. Die Auftragsverwaltung und die Prüfung führst du hier manuell aus. Für diese Übung benötigst du keinen Build-Server und keinen Zugriff auf die ursprüngliche Infrastruktur.

**Ergebnis** · Ein selbst gebautes ARM64-RPM mit dokumentierter Quelle, überprüftem Paketinhalt und optionalem Starttest auf einem eigenen Sailfish-Gerät.

## 1. Den Weg durch den Paketbau verstehen

```mermaid
flowchart TD
    A["SDK-Projekt mit Infoseite"] --> B["Git-Commit und Quellarchiv"]
    B --> C["Auftrag A im eigenen Arbeitsordner"]
    C --> D["Sailfish SDK mit aarch64-Ziel"]
    D --> E["Anwendungs-RPM"]
    E --> F{"Name, Version und Architektur korrekt?"}
    F -->|Nein| G["Auftrag zurückstellen und Ursache prüfen"]
    F -->|Ja| H{"Enthält das RPM die eingereichte Seite?"}
    H -->|Nein| G
    H -->|Ja| I["Prüfsumme und Ergebnis festhalten"]
    I --> J{"Passendes Testgerät vorhanden?"}
    J -->|Nein| K["Paket geprüft, Gerätetest offen"]
    J -->|Ja| L["Übertragen und Prüfsumme vergleichen"]
    L --> M["Installieren und Labor A starten"]
    M --> N["Auftrag B mit neuer Version wiederholen"]
```

| Station | Was du dort nachweisen kannst |
| --- | --- |
| Git | Welchen Quellstand du für den Auftrag ausgewählt hast. |
| Quellarchiv | Welche Dateien du tatsächlich zum Bauen übergeben hast. |
| SDK | Für welches Betriebssystem und welche Prozessorarchitektur gebaut wurde. |
| RPM-Prüfung | Welche Metadaten und Dateien das fertige Paket enthält. |
| Gerätetest | Ob sich genau dieser Stand installieren und starten lässt. |

Eine passende Prüfsumme allein belegt weder die Herkunft des Programms noch dessen Funktion. Dafür brauchst du zusätzlich den kontrollierten Build und den Starttest.

## 2. Den Entwicklungsrechner einrichten

Die Befehle in diesem Kapitel sind für Linux mit Bash geschrieben. Als Beispiel dient Ubuntu. Auf dem Entwicklungsrechner brauchst du das Sailfish SDK, Git und Werkzeuge zum Lesen von RPM-Paketen.

### Voraussetzungen

- Für die Standardinstallation des SDK nennt Jolla rund 15 GB freien Speicher und empfiehlt mindestens 4 GB Arbeitsspeicher. Plane zusätzlichen Platz für die beiden Projektstände ein.
- Unter Linux unterstützt die Build Engine Docker oder VirtualBox. Für den optionalen Sailfish-Emulator wird VirtualBox benötigt.
- Für den letzten Abschnitt brauchst du ein eigenes Testgerät mit einem passenden 64-Bit-Sailfish-System. Die Paketprüfung am Rechner funktioniert auch ohne Telefon.

Die [offizielle SDK-Installation](https://docs.sailfishos.org/Tools/Sailfish_SDK/Installation/) beschreibt die Voraussetzungen und verlinkt den Installer. Prüfe dort auch die Hinweise zu deiner Linux-Distribution.

Installiere zunächst die Werkzeuge auf dem Entwicklungsrechner.

```bash
sudo apt update
sudo apt install git rpm rpm2cpio cpio tar coreutils diffutils
```

`rpm` liest später die Paketbeschreibung. `rpm2cpio` und `cpio` machen die enthaltenen Dateien zugänglich. `cmp` aus `diffutils` vergleicht zwei Dateien byteweise.

### Sailfish SDK installieren

1. Richte eine der unterstützten Virtualisierungsplattformen nach der SDK-Anleitung ein.
2. Lade den Linux-Installer über die Herstellerseite herunter. Öffne ein Terminal im Downloadordner.
3. Trage bei der folgenden Abfrage den tatsächlichen Dateinamen ein.

```bash
read -r -p 'Dateiname des SDK-Installers: ' INSTALLER
chmod +x "./$INSTALLER"
"./$INSTALLER"
```

4. Führe den Installer als normaler Benutzer aus. Installiere die Sailfish IDE, die Build Engine und ein zum gewünschten System passendes `aarch64`-Ziel.
5. Starte die Sailfish IDE einmal und lasse die Build Engine hochfahren.

Für die folgenden Befehle genügt eine Variable in der aktuellen Bash-Sitzung. Passe den Pfad an, falls du das SDK an einem anderen Ort installiert hast.

```bash
SFDK="$HOME/SailfishOS/bin/sfdk"
"$SFDK" --help
"$SFDK" tools list
git --version
rpm --version
```

Suche in der Ausgabe nach einem vollständigen Zielnamen mit der Endung `-aarch64`. Übernimm diesen Namen einschließlich der Versionsnummer.

```bash
read -r -p 'Vollständiger Name des aarch64-Ziels: ' TARGET
printf 'Gewähltes Ziel: %s\n' "$TARGET"
```

`aarch64` steht für 64-Bit-ARM. `armv7hl` bezeichnet ein 32-Bit-ARM-Ziel. Das in der [Anleitung zur ersten Sailfish-App](https://docs.sailfishos.org/Develop/Apps/Your_First_App/) beschriebene `i486`-Kit dient dem Emulator. Ein erfolgreicher Emulatorlauf beantwortet daher noch keine Fragen zur Installation des ARM64-Pakets.

## 3. Ein vollständiges App-Projekt erzeugen

Die Datei `FirstPage.qml` beschreibt eine einzelne Seite. Für ein installierbares Paket fehlen noch das Hauptfenster, der Programmstart, die Einbindung in den App-Starter und die Paketbeschreibung. Diese Bestandteile liefert die SDK-Vorlage.

Lege einen eigenen Arbeitsbereich an. Verwende einen neuen Ordner innerhalb des Verzeichnisses, das die Build Engine erreichen kann.

```bash
LAB="$HOME/sf-labor"
mkdir -p "$LAB"
```

Öffne anschließend die Sailfish IDE.

1. Wähle **File → New File or Project → Application → Sailfish OS Qt Quick Application**.
2. Verwende die kombinierte Vorlage mit C++ und QML. Sie enthält einen nativen Programmstart für das gewählte Ziel.
3. Gib `harbour-labinfo` als Projektnamen und den eben angelegten Arbeitsbereich als Speicherort ein.
4. Übernimm für diesen Durchlauf das Build-System `qmake`. Prüfe Beschreibung und Lizenz der selbst erstellten Anwendung.
5. Aktiviere das passende `aarch64`-Kit. Wähle **Build RPM Package for Manual Deployment**, wenn du zunächst ausschließlich das Paket erzeugen möchtest.
6. Baue die unveränderte Vorlage einmal. Kontrolliere die Ausgabe der IDE auf Fehler.

**Erster Prüfpunkt** · Bereits die unveränderte Vorlage muss sich bauen lassen. Scheitert dieser Schritt, prüfe zuerst SDK, Ziel und Arbeitsbereich. Die eigene Infoseite ist zu diesem Zeitpunkt noch gar nicht beteiligt.

### Die Startseite austauschen

Öffne das QML-Hauptdokument mit `ApplicationWindow`. Suche die Eigenschaft `initialPage` und folge dem dort verwendeten Dateipfad. Ersetze den Inhalt dieser Seitendatei durch den vollständigen Inhalt von [FirstPage.qml](FirstPage.qml). Behalte den von der Vorlage verwendeten Dateinamen und die Verzeichnisstruktur bei.

Die Seite verwendet zwei `Label`-Elemente. Die Überschrift lautet **Paketprüfung**. Die zweite Zeile enthält die später sichtbare Versionsmarkierung.

```qml
text: "Labor A · Die Anwendung ist gestartet."
```

Die Spalte zentriert beide Elemente. Die Abstände und die Überschriftenfarbe stammen aus dem Sailfish-Theme. `Text.Wrap` ermöglicht einen Umbruch auf schmalen Bildschirmen. Die Seite lädt keine externen Inhalte.

Wechsle nun im selben Terminal in den neu erzeugten Projektordner.

```bash
PROJEKT="$LAB/harbour-labinfo"
cd "$PROJEKT"
find rpm -maxdepth 1 -type f
grep -R -n 'initialPage\|Labor A' qml
```

Kontrolliere die Paketbeschreibung unter `rpm/`. Halte den Paketnamen, die Version und den Release-Wert fest. Falls das Projekt die SPEC-Datei aus YAML erzeugt, bearbeite die dafür vorgesehene Quelldatei. Prüfe nach dem Build auch die tatsächlich erzeugten Metadaten.

## 4. Auftrag A aus einem festen Quellstand bauen

### Den Quellstand festhalten

Prüfe, ob das neue Projekt bereits ein eigenes Git-Repository besitzt.

```bash
git rev-parse --show-toplevel
```

Falls noch kein Repository vorhanden ist, führe `git init` im Projektordner aus. Zeigt der Befehl dagegen einen übergeordneten Projektordner an, trenne das Übungsprojekt zuerst von diesem Repository.

Wähle die Projektdateien über die Versionsverwaltung der IDE für den Commit aus. Im Terminal kannst du dafür nach Sichtprüfung mit `git add --` gefolgt von den einzelnen geprüften Dateipfaden arbeiten. Dazu gehören die Projektdefinition, der C++-Startcode, die QML-Dateien, die benötigten Ressourcen, der Desktop-Eintrag und die Paketbeschreibung. Lasse persönliche IDE-Einstellungen, erzeugte RPMs und Build-Verzeichnisse außerhalb des Commits.

```bash
git status --short
git diff --cached --stat
git diff --cached --check
git commit -m "Labor A mit sichtbarer Paketmarkierung"
git rev-parse HEAD
```

Kontrolliere vor dem nächsten Schritt, dass die tatsächlich gestartete QML-Seite im Commit enthalten ist.

```bash
git grep -n 'Labor A' HEAD -- '*.qml'
```

### Einen getrennten Bauordner anlegen

Lege für jeden Auftrag ein neues Verzeichnis an. Dadurch können keine älteren RPMs aus dem vorherigen Durchlauf in die Paketauswahl geraten.

```bash
AUFTRAG=$(mktemp -d "$LAB/A-XXXXXXXX")
QUELLE=$(git rev-parse HEAD)
printf '%s\n' "$QUELLE" > "$AUFTRAG/commit.txt"
printf '%s\n' "$TARGET" > "$AUFTRAG/target.txt"

git archive --format=tar \
  --output="$AUFTRAG/quelle.tar" "$QUELLE"

sha256sum "$AUFTRAG/quelle.tar"
git get-tar-commit-id < "$AUFTRAG/quelle.tar"
tar -tf "$AUFTRAG/quelle.tar"
```

Die von `git get-tar-commit-id` gemeldete Kennung muss mit `QUELLE` übereinstimmen. Prüfe außerdem, ob die Projektdefinition, das Verzeichnis `rpm/` und die geänderte Seite im Archiv enthalten sind. Die [Git-Dokumentation zu Quellarchiven](https://git-scm.com/docs/git-archive) erklärt die Zuordnung zwischen Commit und TAR-Datei.

Entpacke das Archiv in einen frischen Unterordner und baue ausschließlich aus diesem Stand.

```bash
mkdir "$AUFTRAG/harbour-labinfo"
tar -xf "$AUFTRAG/quelle.tar" \
  -C "$AUFTRAG/harbour-labinfo"
cd "$AUFTRAG/harbour-labinfo"

set -o pipefail
"$SFDK" -c target="$TARGET" build 2>&1 | tee "$AUFTRAG/build.log"
```

Fahre nur bei erfolgreichem Build fort. Die Option `-c` wählt das gewünschte Ziel für diesen Aufruf. Mit `pipefail` bleibt ein Fehler des Build-Befehls auch dann erkennbar, wenn `tee` das Protokoll erfolgreich geschrieben hat.

```bash
find RPMS -type f -name '*.rpm'
```

Die [Herstelleranleitung zum Paketbau](https://docs.sailfishos.org/Tools/Sailfish_SDK/Building_packages/) beschreibt die Zielauswahl und den Ausgabeordner. Die lokale Hilfe `"$SFDK" --help-all` dokumentiert die Optionen deiner installierten SDK-Version.

## 5. Das RPM vor der Installation untersuchen

Wähle das eigentliche Anwendungs-RPM aus der Liste aus. Pakete mit `debuginfo`, `debugsource` oder der Endung `.src.rpm` haben andere Aufgaben.

```bash
read -r -p 'Pfad zum Anwendungs-RPM: ' PAKET
rpm -qp --qf '%{NAME} %{VERSION}-%{RELEASE} %{ARCH}\n' "$PAKET"
rpm -qpl "$PAKET"
rpm -qp --requires "$PAKET"
rpm -qp --scripts "$PAKET"
sha256sum "$PAKET"
```

Bei diesen Abfragen wird das Paket auf dem Entwicklungsrechner nur gelesen. Die Optionen erläutert das [RPM-Handbuch](https://rpm.org/docs/latest/man/rpm.8).

| Prüfung | Erwartung |
| --- | --- |
| Name | `harbour-labinfo`, sofern du diesen Paketnamen beibehalten hast. |
| Version und Release | Zur Einreichung passender Stand. Vom SDK ergänzte Versionsbestandteile dokumentieren. |
| Architektur | `aarch64` für die kombinierte native ARM64-Vorlage. |
| Dateien | Ausführbare Anwendung, Desktop-Eintrag, Ressourcen und die verwendete QML-Seite. |
| Abhängigkeiten | Passende Laufzeitbibliotheken für die erzeugte Sailfish-Anwendung. |
| Installationsskripte | Nur nachvollziehbare Aktionen der gewählten Paketvorlage. |

Eine abweichende Architektur lässt sich durch Umbenennen der RPM-Datei nicht korrigieren. In diesem Fall muss der Auftrag mit dem passenden Ziel neu gebaut werden.

### Den tatsächlichen Inhalt der Startseite vergleichen

Die Dateiliste verrät zunächst nur, dass eine Seite im RPM vorhanden ist. Prüfe zusätzlich, ob es die eingereichte Fassung ist.

```bash
rpm2cpio "$PAKET" | cpio -it | grep '\.qml$'
grep -R -l 'Labor A' qml
```

Übernimm den genauen Pfad der Startseite aus der ersten Ausgabe einschließlich eines eventuell vorhandenen `./`. Gib anschließend den Quellpfad aus der zweiten Ausgabe ein.

```bash
read -r -p 'Pfad der Seite im RPM: ' RPMSEITE
read -r -p 'Pfad der Seite im Quellordner: ' SEITE

rpm2cpio "$PAKET" | cpio -i --to-stdout "$RPMSEITE" \
  > "$AUFTRAG/aus-paket.qml"

test -s "$AUFTRAG/aus-paket.qml" &&
  cmp "$SEITE" "$AUFTRAG/aus-paket.qml" &&
  printf 'Die verpackte Seite stimmt mit der Quelle überein.\n'
```

Die Erfolgsmeldung erscheint nur bei einer vorhandenen, nicht leeren und identischen Datei. Bei einer Abweichung zeigt der folgende Vergleich die betroffenen Zeilen.

```bash
diff -u "$SEITE" "$AUFTRAG/aus-paket.qml"
```

Diese Prüfung setzt separat verpackte QML-Dateien voraus. Bei einer späteren Umstellung auf eingebettete Ressourcen brauchst du eine dazu passende Inhaltsprüfung. Das [Handbuch zu rpm2cpio](https://rpm.org/docs/latest/man/rpm2cpio.1) beschreibt die Weitergabe des Paketinhalts an `cpio`.

### Das Ergebnis sichern

Erst nach erfolgreicher Prüfung kopierst du das ausgewählte RPM unter einem eindeutigen Namen in den Auftragsordner.

```bash
cp "$PAKET" "$AUFTRAG/labor-a.rpm"
cd "$AUFTRAG"
sha256sum quelle.tar labor-a.rpm > SHA256SUMS
sha256sum -c SHA256SUMS
rpm -qp --qf '%{NAME} %{VERSION}-%{RELEASE} %{ARCH}\n' \
  labor-a.rpm > paket.txt
```

Beide Prüfsummen sollten als korrekt gemeldet werden. Bewahre das Protokoll zusammen mit dem Quellarchiv auf. Entferne persönliche Pfade und Geräteinformationen, bevor du Auszüge daraus veröffentlichst.

## 6. Das geprüfte Paket auf einem Testgerät starten

Dieser Abschnitt ist optional. Ohne passendes Gerät endet der Durchlauf mit dem Ergebnis **Paket geprüft · Gerätetest offen**.

Verwende ein eigenes Testgerät mit gesicherten Daten. Prüfe vorab, ob der gewählte Paketname bereits durch eine andere Anwendung belegt ist. Jolla beschreibt die notwendigen Einstellungen unter [Entwicklermodus aktivieren](https://docs.sailfishos.org/Support/Help_Articles/Enabling_Developer_Mode/). Für die folgenden Befehle benötigst du das Geräteterminal und die für `devel-su` eingerichtete Authentifizierung.

1. Übertrage ausschließlich `labor-a.rpm` per USB in den Downloadordner des Geräts. Wähle dafür die Medienübertragung entsprechend der [Sailfish-Anleitung zum Dateitransfer](https://docs.sailfishos.org/Support/Help_Articles/Moving_Files_between_PC_and_Sailfish_Device/).
2. Öffne die Terminal-App auf dem Telefon. Die folgenden Befehle laufen dort.
3. Prüfe die installierte Systemarchitektur, den vorhandenen Paketstand und die übertragene Datei.

```bash
rpm -q --qf '%{ARCH}\n' rpm
rpm -q harbour-labinfo
cd "$HOME/Downloads"
sha256sum labor-a.rpm
rpm -qp --qf '%{NAME} %{VERSION}-%{RELEASE} %{ARCH}\n' labor-a.rpm
```

Beim ersten Durchlauf sollte die Test-App noch nicht installiert sein. Vergleiche die vollständige Prüfsumme mit `SHA256SUMS` auf dem Rechner. Bei jeder Abweichung bleibt die Installation aus.

Prüfe zunächst, ob RPM die Installation grundsätzlich akzeptiert. Nur wenn die Prüfung erfolgreich ist und du das eigene Paket eindeutig identifiziert hast, führe die Installation durch.

```bash
devel-su rpm -Uvh --test "$HOME/Downloads/labor-a.rpm"
```

```bash
devel-su rpm -Uvh "$HOME/Downloads/labor-a.rpm"
rpm -q --qf '%{NAME} %{VERSION}-%{RELEASE} %{ARCH}\n' harbour-labinfo
```

Bei fehlenden Abhängigkeiten oder Paketkonflikten zuerst die Ursache klären. Verzichte auf erzwungene Installationen und das Überspringen von Abhängigkeitsprüfungen. Die [Dokumentation zum lokalen Deployment](https://docs.sailfishos.org/Tools/Sailfish_SDK/Deploying_packages/) erläutert mögliche Konflikte bei selbst gebauten Paketen.

### Funktionstest

| Test | Erwartetes Ergebnis |
| --- | --- |
| App über das Symbol starten | Das Fenster öffnet sich ohne sofortigen Abbruch. |
| Überschrift prüfen | „Paketprüfung“ ist lesbar. |
| Versionsmarkierung prüfen | „Labor A · Die Anwendung ist gestartet.“ erscheint vollständig. |
| Gerät drehen | Sofern die Systemrotation erlaubt ist, bleibt der Text lesbar. |
| App vollständig schließen und erneut starten | Dieselbe Markierung erscheint wieder. |

## 7. Mit Auftrag B einen alten Paketstand erkennen

Schließe Auftrag A ab, bevor du den nächsten beginnst. So bildet das Labor die serielle Verarbeitung der Build Factory nach.

1. Wechsle mit `cd "$PROJEKT"` zurück zum ursprünglichen Git-Projekt.
2. Ändere die sichtbare Markierung von `Labor A` auf `Labor B`.
3. Erhöhe die Paketversion in der maßgeblichen Paketbeschreibung, beispielsweise von `0.1.0` auf `0.1.1`, wenn dies deinem Ausgangsstand entspricht.
4. Prüfe und committe beide Änderungen.
5. Wiederhole die Archivierung und den Build aus Abschnitt 4. Verwende diesmal `AUFTRAG=$(mktemp -d "$LAB/B-XXXXXXXX")`.
6. Wiederhole die Inhaltsprüfung mit `Labor B`. Benenne die geprüfte Kopie `labor-b.rpm` und passe die Prüfsummenliste entsprechend an.
7. Schließe die laufende App auf dem Telefon. Prüfe und installiere das neue Paket wie in Abschnitt 6 mit dem geänderten Dateinamen.

Nach dem erneuten Start muss die zweite Markierung sichtbar sein. Bewahre beide Auftragsverzeichnisse getrennt auf.

## 8. Fehler systematisch eingrenzen

| Beobachtung | Erste Prüfung |
| --- | --- |
| `sfdk` wird nicht gefunden | Installationspfad und Variable `SFDK` kontrollieren. |
| Kein `aarch64`-Ziel verfügbar | Installierte SDK-Komponenten und `tools list` prüfen. |
| IDE baut erfolgreich, das Archiv scheitert | Archivinhalt mit den benötigten Projektdateien vergleichen. Häufig fehlt eine noch nicht versionierte Datei. |
| `RPMS` bleibt leer | Erste relevante Fehlermeldung im Bauprotokoll suchen. Ausgabeordner und SDK-Konfiguration prüfen. |
| RPM enthält die alte Seite | Zuerst `git grep` im Commit, dann die entpackte Quelle und zuletzt die aus dem RPM gelesene Seite vergleichen. |
| Übertragene Prüfsumme weicht ab | Datei erneut aus dem richtigen Auftragsordner übertragen. |
| Installation meldet einen Versionskonflikt | Installierte und angebotene Version einschließlich Release vergleichen. |
| Labor B ist verpackt, das Gerät zeigt Labor A | Installierte Paketversion abfragen, App vollständig schließen und über das richtige Symbol neu starten. |

Die entscheidende Frage lautet immer, an welcher Station die erwartete Markierung erstmals fehlt. Beginne die Reparatur dort.

## 9. Abnahme und Rückbau

Trage nur tatsächlich erreichte Ergebnisse ein. Die folgende Tabelle dient als leeres Prüfprotokoll.

| Nachweis | Auftrag A | Auftrag B |
| --- | --- | --- |
| Commit und Archivprüfsumme festgehalten | ☐ | ☐ |
| SDK-Ziel und erfolgreicher Build dokumentiert | ☐ | ☐ |
| Name, Version, Release und Architektur geprüft | ☐ | ☐ |
| Verpackte Seite mit der Quelle verglichen | ☐ | ☐ |
| RPM-Prüfsumme festgehalten | ☐ | ☐ |
| Übertragung am Gerät geprüft | ☐ | ☐ |
| Installierte Version bestätigt | ☐ | ☐ |
| Erwartete Markierung nach Neustart sichtbar | ☐ | ☐ |

Für den Rückbau schließt du die Test-App und entfernst sie über die App-Verwaltung des Geräts. Kontrolliere anschließend mit `rpm -q harbour-labinfo`, ob das Testpaket entfernt wurde. Lösche die übertragenen Testdateien, sofern du sie auf dem Telefon nicht mehr benötigst. Deaktiviere den nur für den Versuch eingeschalteten Fernzugriff und Entwicklermodus.

Auf dem Rechner bleiben das bearbeitbare Projekt und die getrennten Auftragsordner erhalten. Entscheide anhand des Prüfprotokolls, welche Artefakte du für spätere Vergleiche aufbewahren möchtest. Die in diesem Workshop verwendete Zielauswahl über `-c` erfordert keine dauerhafte Änderung der SDK-Konfiguration.

[Projektübersicht](README.md) · [Kurzanleitung](Nachbau.md) · [QML-Infoseite](FirstPage.qml)
