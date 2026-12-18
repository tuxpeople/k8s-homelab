# Productivity & Personal Tools

> Statusangaben: **aktiv** = `ks.yaml`. Namespace ist immer `productivity`, sonst explizit angegeben. Archivierte Apps liegen unter `archive/apps/productivity/`.

## Dorflade-MHD (**aktiv**)
- **Pfad**: `kubernetes/apps/productivity/dorflade-mhd`.
- **Zweck**: Eigene Anwendung zur Produkt-/Inventarverwaltung (MHD = Mindesthaltbarkeitsdatum). Image: `ghcr.io/tuxpeople/dorflade-mhd`.
- **Ingress**: `dorflade-mhd.${SECRET_DOMAIN}` (external ingress) mit Authelia ForwardAuth (`network-auth@kubernetescrd`). PWA-Icons/Manifest werden über die globale Static-Asset-Bypass-Regel in Authelia ohne Auth ausgeliefert.
- **Storage**: SQLite-Datenbank unter `/app/data/products.db`; Litestream repliziert nach SeaweedFS (`docs/backups.md`).
- **Backups**: Litestream-Replikation nach SeaweedFS (S3). Bucket-Konfiguration via `litestream-configmap.yaml`.
- **Secrets**: `dorflade-mhd-secrets` (Litestream-Zugangsdaten via ExternalSecret aus OpenBao).
- **Runbooks**: Reconcile `flux reconcile kustomization dorflade-mhd --with-source -n productivity`. Für DB-Restore Litestream restore-Workflow nutzen.

## FreshRSS (**aktiv**)
- **Pfad**: `kubernetes/apps/productivity/freshrss`.
- **Zweck**: RSS Reader mit OIDC Auth.
- **Ingress**: `freshrss.${SECRET_DOMAIN}` (external).
- **Secrets**: `freshrss-secrets` (DB creds, admin). OIDC gegen `auth.${SECRET_DOMAIN}`.
- **Speicher**: PVC `data` 5 Gi (democratic-csi/Synology). Backup-Pfad ist Litestream plus Synology/PVC-Restore.
- **Monitoring**: Cron env `CRON_MIN` (18,48). Add alert wenn Cron älter >2h.
- **Runbooks**: Reconcile `flux reconcile kustomization freshrss --with-source -n productivity`. Für DB Migration: export OPML/feeds.

## Hajimari (**aktiv**)
- **Pfad**: `kubernetes/apps/productivity/hajimari`.
- **Zweck**: Service-Discovery Dashboard für alle Namespaces.
- **Ingress**: `hajimari.${SECRET_DOMAIN}` (internal). Homepage annotations (`gethomepage.dev`).
- **Speicher**: Nur `emptyDir` (stateless). Config via Helm values; Bookmark-Liste hier pflegen.
- **Monitoring**: Add Gatus check. Alerts auf Pod CrashLoop.
- **Runbooks**: `flux reconcile kustomization hajimari --with-source -n productivity`. Bei fehlenden Apps → Labels im Cluster prüfen.

## Linkding (**aktiv**)
- **Pfad**: `kubernetes/apps/productivity/linkding`.
- **Zweck**: Bookmark Manager mit Authelia Auth.
- **Secrets**: `linkding-secrets` (Litestream S3 creds + Age keys). ConfigMap `linkding-config` steuert Litestream replicate/restore.
- **Storage**: `emptyDir` für DB; Litestream repliziert nach SeaweedFS (verschlüsselt via Age).
- **Backups**: Litestream-Replikation nach SeaweedFS (`docs/backups.md`).
- **Monitoring**: Alerts für Litestream-Fehler (stderr). HTTP check auf `linkding.${SECRET_DOMAIN}`.
- **Runbooks**:
  - Disaster Recovery: `litestream restore ...` per initContainer-Beispiel in `litestream-configmap.yaml`.
  - Reconcile `flux reconcile kustomization linkding --with-source -n productivity`.

## Linkding MCP (**aktiv**)

- **Pfad**: `kubernetes/apps/productivity/linkding-mcp`.
- **Zweck**: Read-only MCP-Server ([si-essence/linkding-mcp](https://github.com/si-essence/linkding-mcp)), Streamable HTTP auf Port 3000.
- **Image**: `ghcr.io/tuxpeople/linkding-mcp`, mit Upstream-Commit als Tag. Der Build (AMD64/ARM64) erfolgt in [oci-containers](https://github.com/tuxpeople/oci-containers/tree/main/images/linkding-mcp).
- **Secrets**: Linkding unter Settings → Integrations: API-Token erzeugen. In OpenBao (Namespace `homelab`, KV-Mount `kv`) unter
  `k8s/turingpi/productivity/linkding-mcp` das Feld `LINKDING_API_TOKEN` hinterlegen. Kein Token in Git oder im Image speichern.
- **Netzwerk**: Direkter Zugriff auf den Linkding-Service per API-Token, ohne Authelia. Kein Ingress; NetworkPolicy verweigert Pod-Ingress.
  Der MCP-Endpunkt hat keine eigene Authentifizierung. Nicht ohne authentifizierenden Gateway freigeben.
- **Runbook**: Vor Merge das Image in `oci-containers` bauen und publizieren lassen. Das Image muss über den vorhandenen GHCR-Pull-Secret
  lesbar sein. Danach `flux reconcile kustomization linkding-mcp --with-source -n productivity`.
- **Lokaler Zugriff**: `kubectl -n productivity port-forward svc/linkding-mcp 3000:3000`.
  MCP-Client auf `http://127.0.0.1:3000/mcp` (Streamable HTTP) konfigurieren; `curl -fsS http://127.0.0.1:3000/health` testet den Prozess.
  Die NetworkPolicy blockiert regulären Pod-Ingress; den Port-Forward mit lokalem Kubernetes-Zugang prüfen.
- **Updates**: Upstream-Pin in `oci-containers/images/linkding-mcp/get-version.sh` prüfen und aktualisieren; nach Publikation den Image-Tag in `values.yaml` anpassen. Kein automatischer Upstream-Bump.

## Obsidian (**aktiv**)
- **Pfad**: `kubernetes/apps/productivity/obsidian`.
- **Ingress**: `obsidian.${SECRET_DOMAIN}` (external) + Authelia.
- **Image**: `lscr.io/linuxserver/obsidian` (Selkies-Basis, HTTP-Port 3000 hinter Traefik). Braucht `/dev/shm` (emptyDir im RAM, 1 Gi), das zum Memory-Limit (2 Gi) zählt.
- **Storage**: PVC 20 Gi (democratic-csi/Synology) für Vault. Backup/Restore über Synology/PVC-Strategie in `docs/backups.md` sicherstellen.
- **Git-Sync**: Vault `tuxpeople/obsidian-vault-personal` liegt als Klon unter `/config/vaults/personal`, synchronisiert über das Obsidian-Git-Plugin.
  - Deploy Key (Schreibrecht, nur dieses Repo) via ExternalSecret `obsidian-git` aus OpenBao `k8s/turingpi/productivity/obsidian` (`GIT_SSH_PRIVATE_KEY`, `GIT_USER_EMAIL`).
  - `resources/90-git-ssh.sh` läuft als linuxserver-`custom-cont-init.d`-Skript bei jedem Start: kopiert den Key nach `/config/.ssh/` (Owner `abc`, 600) und setzt `core.sshCommand`, `user.name`, `user.email`.
  - Erstmaliges Klonen: `kubectl -n productivity exec -it deploy/obsidian -- s6-setuidgid abc git clone git@github.com:tuxpeople/obsidian-vault-personal.git /config/vaults/personal`.
- **Monitoring**: Add Gatus check; alert für PVC >80 %.
- **Runbooks**: Reconcile `flux reconcile kustomization obsidian --with-source -n productivity`. Für Vault-Sync-Probleme Container-Logs prüfen.

## Paperless (**aktiv**)
- **Pfad**: `kubernetes/apps/productivity/paperless`.
- **Zweck**: Dokumenten-DMS inklusive Redis, Tika, Gotenberg Side-Controller + Public Share Ingress.
- **Ingress**:
  - Internal: `paperless.${SECRET_DOMAIN}` (internal, Login via OIDC direkt in Paperless; Gatus erwartet `200` auf der Login-Seite).
  - Public share: `documents.${SECRET_CH_DOMAIN}` (external, share-only).
- **Storage**:
  - NFS Mount `/volume2/scanner` (Synology).
  - ConfigMap-mounted Scripts + Secret-basierte Passwörter.
  - Resource heavy: main container requests 500 mCPU/1.1 Gi, limit 2.5 CPU/2.5 Gi.
- **Secrets**: `paperless-secret-values`, `paperless-secret-passwords`.
- **Backups**:
  - Dateien auf Synology (rsync/Snapshots).
  - SQLite-Datenbank via Litestream. RPO ≤24 h dokumentieren.
- **Monitoring**: Alert on Paperless queue backlog, ingestion errors, Cron `SCAN_INTERVAL` (30 min).
- **Runbooks**: Bereits `runbooks.md` re: Paperless backlog. Reconcile `flux reconcile kustomization paperless --with-source -n productivity`.

## Archivierte Productivity-Apps

Die folgenden Anwendungen wurden aus dem Cluster entfernt. Manifeste liegen in `archive/apps/productivity/`.

| App | Zweck | Archivpfad |
|-----|-------|------------|
| Code-Server | Remote VS Code Arbeitsumgebung | `archive/apps/productivity/code-server` |
| Drop / Pwndrop | Temporäre Dateiablage mit Expiring Links | `archive/apps/productivity/drop` |
| Kasm | Ingress zu externem Kasm-Cluster | `archive/apps/productivity/kasm` |
| Ladder | Habit Tracker | `archive/apps/productivity/ladder` |
| Miniflux | Lightweight RSS Reader | `archive/apps/productivity/miniflux` |
| N8N | Workflow Automation | `archive/apps/productivity/n8n` |
| Pi-hole | Reverse Proxy + ExternalName zu On-Prem Pi-hole | `archive/apps/productivity/pi-hole` |
| Webtrees | Genealogie-DMS mit MariaDB + CronJob Dumps | `archive/apps/productivity/webtrees` |

## Allgemeine Backups & Monitoring

- **Backups**:
  - Litestream-Apps (dorflade-mhd, Linkding): Sicherstellen dass Offsite-Kopien des SeaweedFS-Buckets existieren.
  - NFS-Mount-Punkte (Paperless, Calibre, Obsidian) in `docs/backups.md` dokumentieren.
- **Monitoring**:
  - Gatus targets für alle externen URLs (FreshRSS, Obsidian, Paperless share, Linkding, Hajimari).
  - Prometheus alerts: Queue depth (Paperless), Job failures, Litestream-Fehler.
