# Vom QML-Projekt zum ARM64-Paket

**Ziel** · Eine kleine Infoseite bauen und prüfen, ob der installierte Stand zur eingereichten Quelle passt. Die Build Factory automatisiert dafür Vorlage, Versionsstand, Warteschlange und Paketprüfung. Hier werden diese Schritte bewusst einzeln ausgeführt. Der erfolgreiche Gerätetest im [Projektbericht](README.md) bezieht sich auf die damalige Demo. Diese neue Vorlage muss separat gebaut werden.

## 1. Projekt erzeugen

1. Sailfish SDK mit Qt Creator, Build Engine und passendem aarch64-Ziel nach der [SDK-Anleitung](https://docs.sailfishos.org/Develop/Apps/Your_First_App/) installieren. Unter Linux zusätzlich Git, `rpm` und `sha256sum` für die Prüfung bereithalten. Für den eigentlichen Gerätetest braucht man ein eigenes kompatibles Testgerät.
2. Unter **File → New Project → Application** die Vorlage **Sailfish OS Qt Quick Application** wählen. Das Projekt `harbour-labinfo` innerhalb des für die Build Engine freigegebenen Arbeitsbereichs erstellen. Lizenz und Metadaten passend zum eigenen Beispiel wählen. Das ARM64-Kit aktivieren. Vorlage zunächst unverändert bauen, damit Installationsfehler getrennt erkennbar sind.
3. Im QML-Hauptdokument die von `initialPage` geladene Seite ermitteln. Den Inhalt dieser Seiten-Datei durch [FirstPage.qml](FirstPage.qml) ersetzen. Den von der Vorlage verwendeten Dateinamen beibehalten. Das Hauptdokument mit `ApplicationWindow`, die Desktop-Datei und die RPM-Spezifikation bleiben erhalten.
4. In der Paketbeschreibung unter `rpm/` Name, Version und Release notieren. Nur wenn die Vorlage zur Generierung eine YAML-Datei verwendet, die Metadaten dort pflegen. Die erzeugte Spezifikation nach dem Build kontrollieren.

## 2. Einreichung und Build trennen

Im neuen Projektordner eine eigene lokale Git-Historie verwenden. Vor dem Commit nur die Quell- und Paketdateien im Projekt auswählen. Lokale Einstellungen, Zugangsdaten, Benutzerdateien der IDE, Build-Verzeichnisse und erzeugte RPMs aussparen. Mit `git status --short` kontrollieren. Für den Commit muss die geänderte QML-Datei enthalten sein.

```sh
git diff --cached --stat
git commit -m "Infoseite für den Pakettest"
git rev-parse HEAD
git archive --format=tar --output=../labor-a.tar HEAD
sha256sum ../labor-a.tar
sfdk tools list
```

Falls die Vorlage noch kein Repository besitzt, vorher `git init` im neuen Projektordner ausführen und die gewünschten Quellen beispielsweise über die IDE zur Versionsverwaltung hinzufügen. Bei einem sauberen Arbeitsbaum aus genau diesem Stand bauen. Für strikte Trennung das Archiv in einen frischen Unterordner im SDK-Arbeitsbereich entpacken und dort weiterarbeiten.

```sh
read -r -p 'Exakter aarch64-Zielname aus sfdk tools list: ' TARGET
sfdk config --push target "$TARGET"
sfdk build
find RPMS -type f -name '*.rpm'
```

Nur nach erfolgreichem Build fortfahren. Für die spätere Zuordnung je Auftrag eine Zeile mit Auftragsnummer, Quell-Commit, Archivprüfsumme, SDK-Ziel und Ergebnis speichern. In der manuellen Warteschlange startet Auftrag B erst, wenn A abgeschlossen ist. Beide Aufträge in getrennten Verzeichnissen bauen.

## 3. Paket und Gerät prüfen

Das Anwendungs-RPM auswählen. Debuginfo-, Debugsource- und Quellpakete dienen anderen Zwecken.

```sh
read -r -p 'Pfad zum gebauten Anwendungs-RPM: ' PAKET
rpm -qp --qf '%{NAME} %{VERSION}-%{RELEASE} %{ARCH}\n' "$PAKET"
rpm -qpl "$PAKET"
sha256sum "$PAKET"
```

- **Name und Version** müssen zur Einreichung passen. Als Architektur wird bei einem nativen ARM64-Build `aarch64` erwartet. Bei einer reinen QML-Vorlage kann ein architekturunabhängiges Paket entstehen. Dafür ist die kombinierte Vorlage im ersten Schritt wichtig.
- **Inhalt** auf ausführbare Datei, Desktop-Eintrag und die erwarteten QML-Dateien prüfen. Die Prüfsumme nach dem Übertragen auf das eigene Testgerät erneut vergleichen. Sie belegt die Übereinstimmung der Dateien. Die Herkunft ergibt sich aus dem kontrollierten Build-Prozess.
- **Starttest** über das eingerichtete Sailfish-SDK-Gerät mit dem passenden Kit und RPM-Deployment durchführen. Alternativ genau das geprüfte eigene RPM über die Geräteverwaltung installieren. App öffnen. Erwartet wird „Labor A · Die Anwendung ist gestartet.“ Bei einem erneuten Build die Zuordnung zum tatsächlich installierten Paket nochmals prüfen.
- **Gegenprobe** den Text auf „Labor B“ ändern, Versionsstand erhöhen, neuen Commit und Auftrag anlegen. Sind nach der Installation noch die alten Zeichen sichtbar, zuerst Paketversion, verwendeten Pfad und laufende App-Instanz prüfen.

## 4. Rückweg

Die Test-App über die Geräteverwaltung deinstallieren, das vorherige SDK-Ziel wieder auswählen und das Testgerät nach Bedarf aus der IDE lösen. Auftragsprotokoll und geprüfte Artefakte getrennt aufbewahren. Die neue Test-App benötigt keinen Zugriff auf persönliche Konten.

[Offizielle Build-Schritte](https://docs.sailfishos.org/Tools/Sailfish_SDK/Building_packages/) · [Erste Sailfish-App](https://docs.sailfishos.org/Develop/Apps/Your_First_App/)
