# Changelog – Kubernetes Homelab Docs

> Jede inhaltliche Änderung in diesem Verzeichnis benötigt einen Eintrag mit Datum, kurzem Kontext und Referenz auf den Commit/PR.

## 2026-12-18

- Obsidian auf das Selkies-basierte Image `v1.15.1-ls157` aktualisiert (`/dev/shm` und Memory-Limit ergänzt)
  und Git-Sync-Deploy-Key per ExternalSecret und Init-Skript eingebunden. Renovate erkennt
  linuxserver-Tags (`-lsNN`) jetzt per Regex-Versioning. Siehe
  [Productivity-Apps](services/applications-productivity.md#obsidian-aktiv).
- Obsidian-Init-ConfigMap von der Flux-Variablensubstitution ausgenommen
  (`kustomize.toolkit.fluxcd.io/substitute: disabled`), da das Shell-Skript `${VAR}` verwendet.

## 2026-11-21

- Gatus-Checks für `paperless-app` (OIDC statt Authelia, erwartet `200`) und `flux-operator`
  (Authelia antwortet Gatus ohne `Accept`-Header mit `401`) korrigiert.
- Neuer CronJob `tools/gatus-ep-reconciler`: repariert Gatus-Endpoint-ConfigMaps, deren Ingress
  neu erstellt oder gelöscht wurde. Siehe [Observability](services/observability.md#veraltete-endpoint-configmaps).

## 2026-11-15

- Redundante Alloy-Logsammlung von drei clusterweit lesenden DaemonSet-Instanzen
  auf ein Deployment mit einer Replik zusammengelegt; Ressourcenbudget gesetzt.
  Die API-basierten Podlog-/Event-Quellen bleiben erhalten. Siehe [Monitoring](monitoring.md).

- Goldilocks/VPA-Recommender im reinen Empfehlungsmodus auf fünf Minuten gestellt,
  um periodische Checkpoint-/Status-Schreiblast zu reduzieren. Metrikabtastung und
  Empfehlungen erfolgen ebenfalls seltener; Versionsflags und Rendering des
  tatsächlichen Charts geprüft. Baseline und Kompromiss in [Monitoring](monitoring.md).

- Shutdown-Tasks repariert: Task-Schleifen statt ungültigem String-`range`, explizites
  Talos-Clientprofil und Warten pro Node statt fixer 30-Sekunden-Pause. Reihenfolge
  Worker 1–3 vor Control Plane 4 und Fehlerabbruch mit isoliertem Stub getestet;
  kein Shutdown ausgeführt. Siehe [Cluster Foundation](services/cluster-foundation.md).

- Talos-etcd per Control-Plane-Rolle auf Port 2381 angebunden und Hostnamen-Labels
  für node-exporter ergänzt. Auf der Monitoring-VM 16 Talos-Regeln für fehlende
  Metriken, Nodes, `/var` und etcd ausgerollt; promtool-Verhaltenstests,
  ansible-lint und idempotenter Ansible-Check bestanden. Siehe [Monitoring](monitoring.md).

## 2026-11-14

- Monitoring-Dokumentation auf den tatsächlichen Aufbau korrigiert: aktiver
  Prometheus-Agent im Cluster, Prometheus/Grafana/Alertmanager/Loki auf der VM
  aus `homelab-automation`. Live-Prüfung bestätigt 64 gesunde Targets und korrekte
  Control-Plane-Erfassung auf Node 4. Fehlende etcd-/Hardware-Metriken und
  Storage-/Kubernetes-Alarme sowie Ausbauvorschlag in [Monitoring](monitoring.md).

- Gesamtmigration abgeschlossen: drei SSD-Worker, Node 4 als einzige dedizierte
  Control Plane mit API-VIP. Node 3 regulär aus etcd entfernt und auf SATA-EPHEMERAL
  umgestellt. iSCSI-/DNS-Tests, Wiederherstellung aller pausierten Replikazahlen und
  abschließender externer Snapshot erfolgreich; alle GitOps- und Secret-Ressourcen bereit.
  Node-Inventar und Architekturdiagramme aktualisiert; siehe
  [Abschlussprotokoll](talos-storage-migration.md#abschluss-der-gesamtmigration).

- Node 4 ist als zusätzliche Control Plane bereit und übernimmt die gemeinsame
  API-VIP. etcd-Synchronisation, API-Readiness und DNS-Umzug erfolgreich geprüft;
  zweiter externer Snapshot erstellt. Node 3 ist für den anschließenden Rückbau
  zum SSD-Worker konfiguriert; Ausführung siehe
  [Migrationsprotokoll](talos-storage-migration.md#node-4-übernommen-rückbau-von-node-3-vorbereitet).

- Control-Plane-Wechsel auf Node 4 vorbereitet: externer etcd-Snapshot,
  minimale Live-basierte Zielkonfiguration erfolgreich validiert, VIP und
  dediziertes Scheduling im Repository vorbereitet. Node 3 bleibt aktiv;
  Generierung nach Freigabe von 1Password erfolgreich; Einzelheiten im
  [Migrationsprotokoll](talos-storage-migration.md#control-plane-wechsel-vorbereitung-am-2026-11-14).

- SSD-Migration auf `talos-test02`: `/var` auf 1-TB-SATA-SSD, eigener iSCSI-
  Schreib-/Lesetest, persistentes Wiederlesen und DNS erfolgreich. Legacy-Mount-
  Finalizer-Wartezustand und kontrollierte Wiederholung des selektiven Resets im
  [Migrationsprotokoll](talos-storage-migration.md#zweiter-worker-ausführung) dokumentiert.
  Alle elf vorübergehend pausierten Deployments auf ihre gesicherten ursprünglichen
  Replikazahlen zurückgesetzt und wieder verfügbar.
- Node-Inventar auf die tatsächlichen Rollen korrigiert: Node 3 ist die einzige
  dedizierte Control Plane; Nodes 1, 2 und 4 sind Worker.

## 2026-11-13

- SSD-Pilot auf `talos-test01` erfolgreich: `/var` liegt auf der 1-TB-SATA-SSD.
  Alter Longhorn-GPT-Eintrag nach dem selektiven Reset explizit entfernt;
  CSI-Schreiben/Lesen, persistentes Wiederlesen und Cluster-DNS erfolgreich geprüft.
- Tautulli-Memory-Requests anhand VPA auf 384 MiB (App) und 50 MiB (Git-sync)
  gesetzt, damit der Pod beim SSD-Pilot-Drain auf die übrigen Worker passt.
  Das App-Limit bleibt 1 GiB.
- SSD-Migration auf `talos-test01` vorbereitet: EPHEMERAL erhält eine selektierte
  lokale SATA-SSD; der bisher globale Longhorn-Patch bleibt nur auf den noch nicht
  migrierten Nodes aktiv. Backups, Dry-Run und selektiver Reset-Ablauf im
  [Migrationsdokument](talos-storage-migration.md#pilot-ausführung) festgehalten.
- Cluster-Stabilisierung: Kyverno-JSONPatch-Autogen korrigiert (Commit `2a2062799`),
  parallele Image-Pulls auf zwei begrenzt, Descheduler gegen wiederholte Kaltstarts
  abgesichert und Paperless/Tautulli auf `RetryOnFailure` umgestellt.
  Tautulli-Git-sync vertraut gezielt seinem gemeinsamen `/add-ons`-Verzeichnis.
  Metrics Server fragt langsame Kubelets mit 10 Sekunden Timeout alle 30 Sekunden ab.
  Vorgehen und Validierung in [Runbooks](runbooks.md#cm4-langsame-pod-starts-und-helm-retry-schleifen).
- [Migrationsplan für Talos-Storage und Control Plane](talos-storage-migration.md)
  ergänzt: Longhorn-Laufwerke für lokale Laufzeitdaten nutzen, SATA-/PCIe-Grenzen
  des Turing Pi 2 berücksichtigen und Node 4 als dedizierte Control Plane planen.
  Planungsstand, noch nicht ausgerollt; Commit/PR nach Übernahme ergänzen.

## 2026-09-11
- `WEITERENTWICKLUNG.md` entfernt: Backlog-Tracking läuft jetzt über GitHub Issues statt Markdown-Listen. Verbleibende offene DOC-XXX-Punkte als Issues #4699–#4702 migriert, alle Verweise in `docs/` und `CLAUDE.md` entsprechend aktualisiert.

## 2026-07-06
- Dokumentation von nginx-ingress auf Traefik umgestellt und die Netzwerkstruktur mit `external/`, `internal/` und gemeinsamen Traefik-Middlewares aktualisiert.
- Storage- und Backup-Dokumentation auf democratic-csi/Synology, Litestream und GitOps-Restore ausgerichtet; K8up, Velero, Longhorn und alter Synology CSI Driver als archiviert markiert.
- Architektur- und Flux-Abhaengigkeitsdiagramme regeneriert.

## 2025-11-07
- Initiale Dokumentationsstruktur für den Kubernetes-Stack erstellt (Index, thematische Guides, Service-Steckbriefe, Backlog, Runbooks).
- Backlog (WEITERENTWICKLUNG.md) mit offenen Punkten aus Improvement-Plan und Service-Lücken befüllt.
- Cross-Cutting-Guides zu Automation, Secrets, Backups, Monitoring, DR und Runbooks hinzugefügt.
- Architekturdiagramm (draw.io + PNG + DOT) ergänzt und in README/TODO verlinkt.
- Backup-Testplan inkl. Protokoll in `docs/backups.md` und passendes Runbook erstellt; TODO-Liste aktualisiert.
