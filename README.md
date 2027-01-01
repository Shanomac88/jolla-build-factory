# Jolla Build Factory

I built this workflow to generate, build and verify native Sailfish OS RPMs for ARM64. Its first template is a small information app. The factory records the app metadata and source snapshot so a build result can be checked against the exact project revision submitted.

[**Praxis · Zwei ARM64-Pakete bauen und eine veraltete Version erkennen**](Paketbau.md)

[Deutsch · Eine kleine Sailfish-App bauen und das RPM prüfen](Nachbau.md)

```mermaid
flowchart LR
    A[App template] --> B[Source snapshot]
    B --> C[Build queue]
    C --> D[Sailfish SDK worker]
    D --> E[RPM verification]
    E --> F[Package download]
```

## Einstieg auf Deutsch

Die Build Factory soll auf die Frage antworten, ob **genau der eingereichte Quellstand** als installierbare App auf einem Jolla-Gerät angekommen ist. Der veröffentlichte Praxisweg baut zwei Fassungen mit unterschiedlichen Texten. So kannst du erkennen, ob aus Versehen ein älteres Paket auf dem Gerät landet.

| Begriff | Bedeutung beim Nachbau |
| --- | --- |
| QML | Beschreibt die sichtbare Oberfläche. [FirstPage.qml](FirstPage.qml) ist die öffentliche Infoseite des Beispiels. |
| Sailfish SDK | Liefert das Projektgerüst und die Werkzeuge, die Quellcode für Sailfish OS bauen. |
| ARM64 oder aarch64 | Zielarchitektur für den hier beschriebenen 64-Bit-Paketbau. |
| RPM | Installierbare Paketdatei. Name, Version, Architektur und enthaltene Dateien lassen sich am Rechner prüfen. |

**Starte auf dem Rechner** · Öffne den [Paketbau](Paketbau.md), richte das SDK ein und baue zuerst die unveränderte Vorlage. Tausche dann die Infoseite aus. Wenn du das Paket erzeugt hast, vergleiche den darin enthaltenen Text mit der Quelldatei. Damit kannst du den wichtigsten Teil bis zur Paketprüfung ohne Telefon nachvollziehen. Der Start auf einem passenden Jolla-Testgerät ist ein eigener, anschließender Prüfschritt.

## Build and verification

1. Define the app name, package identifier, version and content, then archive the generated source.
2. Queue the source snapshot for the Sailfish SDK build worker. Builds run one at a time.
3. Compare the returned RPM with the build request and source revision. Verify its package metadata and checksum before offering it for download.

## From build request to device

For the information app, I verified the package name, ARM64 architecture and checksum of the RPM produced by the Sailfish SDK. After installation on a Jolla phone, the demo launched and displayed the expected text. This checked the full path from the submitted template to a running app for that build.

| Check | What it establishes |
| --- | --- |
| Automated workflow tests using temporary workspaces and simulated SDK and SSH responses | The build queue and verification logic can be exercised independently of the phone. |
| SDK build and RPM inspection | The generated package matches the requested name and target architecture. |
| Manual launch on the phone | The installed demo starts and renders its expected content. |

The device result applies to the demo. Each new application still needs its own startup and feature checks.

## Related work

[HomeControl Pro](https://github.com/Shanomac88/homecontrol-pro) showcases the Sailfish OS client. [Portfolio](https://github.com/Shanomac88)
