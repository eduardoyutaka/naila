# Operations guide

How Naila runs in production and how to maintain it. Written for developers and
AI agents doing maintenance. The client-facing version of this information is the
Produto 4 report ("Licença Operacional", December 2026).

**Never put secret values in this file or anywhere else in the repo.** It names
secrets and says where they live; the values stay in password managers and in
`config/credentials.yml.enc`.

## Infrastructure

| Piece | Details |
|---|---|
| Server | Hetzner Cloud, ARM64, `178.105.23.147` |
| Deploy | Kamal 2 (`config/deploy.yml`), image `eduardonakanishi/naila` on Docker Hub, built for `arm64` |
| HTTPS | kamal-proxy terminates SSL for `nailariscos.com` (Let's Encrypt, auto-renewed); `force_ssl` is on |
| Database | Kamal accessory `db`: `imresamu/postgis:17-3.5` (PostgreSQL 17 + PostGIS 3.5), port bound to `127.0.0.1` only. Databases: `naila_production` plus `_cache`, `_queue` and `_cable` (Solid Trifecta) |
| Backup | Kamal accessory `backup`: `alpine:3.21`, see [Backup and restore](#backup-and-restore) |
| Jobs | Solid Queue runs inside Puma (`SOLID_QUEUE_IN_PUMA`). Schedules live in `config/recurring.yml` |
| Domain / DNS | AWS Route 53 |
| Health check | `https://nailariscos.com/up` returns 200 when the app is up |

Recurring jobs (`config/recurring.yml`):

| Job | Schedule |
|---|---|
| `WeatherIngestionCycleJob` (CEMADEN, Open-Meteo, OpenWeatherMap) | every hour |
| `AlarmEvaluationJob` | every 5 minutes, plus right after each fetch |
| `SensorReadingPartitionsJob` | every day at 3:00 (server clock) |
| `SolidQueue::Job.clear_finished_in_batches` | production, every hour at minute 12 |

## Accounts and ownership

Every account belongs to the client, **Naila Tecnologia Ambiental LTDA** (CNPJ
42.728.959/0001-98). The contract's Cláusula IX gives the client ownership of
everything developed. Carry Bits keeps admin access for maintenance.

| Account | Used for |
|---|---|
| Hetzner | Server, and Storage Box `u758781` for backups |
| GitHub | `eduardoyutaka/naila` repository |
| Docker Hub | `eduardonakanishi/naila` images |
| AWS | Route 53 (domain and DNS) and SES (outgoing email, `us-east-1`) |
| Twilio | SMS only |
| OpenWeatherMap | Weather observations (free plan) |
| CARTO | Basemap tiles (free plan) |

CEMADEN and Open-Meteo are public APIs and need no account or key. Open-Meteo is
used on its free plan.

## Secrets

`.kamal/secrets` is committed and only *references* values. They are read from
the deploying machine's environment or files:

| Secret | Source | Used by |
|---|---|---|
| `RAILS_MASTER_KEY` | `config/master.key` (not committed) | app; decrypts `config/credentials.yml.enc` |
| `KAMAL_REGISTRY_PASSWORD` | env var (Docker Hub access token) | image push and pull |
| `NAILA_DATABASE_PASSWORD` | env var | app (`config/database.yml`) |
| `POSTGRES_PASSWORD` | same value as above | `db` accessory; `backup` accessory as `PGPASSWORD` |
| `BACKUP_SSH_KEY_B64` | `~/.ssh/naila_backup_ed25519`, base64 on one line | `backup` accessory |

Keys inside `config/credentials.yml.enc` (`bin/rails credentials:edit`):

| Key | Service |
|---|---|
| `smtp.address`, `smtp.port`, `smtp.domain`, `smtp.user_name`, `smtp.password` | Amazon SES SMTP |
| `mailer.from` | sender, `Alertas Naila <alertas@nailariscos.com>` |
| `twilio.account_sid`, `twilio.auth_token`, `twilio.from_number` | SMS |
| `open_weather_map.api_key` | OpenWeatherMap |
| `carto.basemap_key` | CARTO tiles. The `CARTO_BASEMAP_KEY` env var overrides it; without a key the map shows a watermark |
| `mission_control.http_basic_auth_*` | **unused**; the jobs panel uses the app login (see below) |

The client should keep `config/master.key`, the database password and
`~/.ssh/naila_backup_ed25519` in its password manager. Without them the app
can't be redeployed from another machine.

## Deploy

CI (`.github/workflows/ci.yml`) only runs security scans and lint, so run the
tests first:

```bash
bin/rails test          # unit and integration
bin/rails test:system   # browser tests (headless Chrome)
kamal deploy            # build, push, zero-downtime switch
```

- `kamal accessory boot|reboot <db|backup>` only touches that container. The
  `backup` accessory is safe to reboot at any time.
- `kamal console`, `kamal logs`, `kamal dbc` are aliases (see `config/deploy.yml`).
- Database migrations run on boot through `bin/docker-entrypoint` (`db:prepare`).

## Backup and restore

Two layers:

1. **Hetzner Cloud Backups**: daily image of the whole server, 7 kept. It's switched
   on in the Hetzner console (Server → Backups), not in this repo. As of 2026-12-21
   it has not been confirmed as on; check before relying on it.
2. **Daily `pg_dump` to the Hetzner Storage Box**: the `backup` accessory. It runs
   `script/backup/pg_backup.sh` at 06:30 UTC (03:30 in São Paulo), after the
   partition job. It dumps `naila_production` in custom format, checks the dump
   with `pg_restore --list`, and uploads it over SFTP (port 23). Retention is 7
   daily copies and 4 weekly copies (Sundays).

Storage Box layout (`u758781@u758781.your-storagebox.de`):

```
naila/daily/naila_production-YYYY-MM-DD.dump
naila/weekly/naila_production-YYYY-MM-DD.dump
```

Common commands:

```bash
kamal accessory logs backup                       # result of each run
kamal accessory exec backup --reuse "sh -c '. /backup/env.sh && sh /backup/pg_backup.sh'"   # back up now
```

How it fits together:

- `script/backup/entrypoint.sh` installs `postgresql17-client` and
  `openssh-client`, saves the backup env vars to `/backup/env.sh` (cron starts
  jobs with an empty environment) and runs `crond`.
- The Storage Box host key is pinned in `config/backup/storage_box_known_hosts`.
  It was checked against the fingerprint Hetzner publishes at
  https://docs.hetzner.com/storage/storage-box/general (ED25519
  `SHA256:XqONwb1S0zuj5A1CDxpOSuD2hnAArV1A3wKY7Z3sdgM`).
- The backup uses its own SSH key, `~/.ssh/naila_backup_ed25519`, never a
  person's key, because the private key has to live on the server.
- **External access to the Storage Box is off.** Only machines inside the
  Hetzner network (the production server) can connect. To work from outside,
  switch it on temporarily in the Storage Box settings, or work from the server.

### Restore

Run it from the `backup` container. It is inside the Hetzner network, so it reaches
the Storage Box, and it already has `pg_restore` and the database env vars:

```bash
kamal accessory exec backup --reuse --interactive sh
```

```sh
. /backup/env.sh
mkdir -p /root/.ssh && echo "$BACKUP_SSH_KEY_B64" | base64 -d > /root/.ssh/storage_box && chmod 600 /root/.ssh/storage_box
echo "ls -l naila/daily" | sftp -b - -P 23 -i /root/.ssh/storage_box -o UserKnownHostsFile=/backup/storage_box_known_hosts "$STORAGE_BOX"
echo "get naila/daily/naila_production-YYYY-MM-DD.dump /tmp/restore.dump" | sftp -b - -P 23 -i /root/.ssh/storage_box -o UserKnownHostsFile=/backup/storage_box_known_hosts "$STORAGE_BOX"

# Rehearsal (safe): restore into a scratch database, compare, drop it
createdb naila_restore_test
pg_restore --no-owner -d naila_restore_test /tmp/restore.dump
dropdb naila_restore_test

# Real restore (overwrites production data; stop the app first with `kamal app stop`)
pg_restore --clean --if-exists --no-owner -d naila_production /tmp/restore.dump
rm /tmp/restore.dump
```

The restore was last tested on 2026-12-21, using the development database
through the same script and Storage Box: row counts and PostGIS areas matched
exactly.

### Rotate the backup key

```bash
ssh-keygen -t ed25519 -N "" -C "naila-backup@nailariscos.com" -f ~/.ssh/naila_backup_ed25519
cat ~/.ssh/naila_backup_ed25519.pub | ssh -p 23 u758781@u758781.your-storagebox.de install-ssh-key
kamal accessory reboot backup
```

Afterwards, remove the old key from `.ssh/authorized_keys` on the Storage Box.
`install-ssh-key` adds a key in both OpenSSH and RFC4716 formats.

## Routine checks

- `https://nailariscos.com/up` returns 200.
- `https://nailariscos.com/admin/jobs` (Mission Control) has no failed jobs and
  shows the recurring tasks running. Only users with the **admin** role can open
  it, using the normal app login (`Admin::MissionControlBaseController`).
- `kamal accessory logs backup` shows a `done:` line for each day.
- The Storage Box `naila/daily/` folder has a file for each of the last 7 days.

## User administration

- Users are created by an admin under **Usuários**. Roles: `operator` (read-only),
  `coordinator` (create and edit), `admin` (delete and manage users).
- First access: the user clicks **Esqueceu sua senha?** on the login page and sets
  their own password, so the temporary password never has to be shared.
- Unchecking **Usuário ativo** blocks login and ends existing sessions on the
  next request (`Authentication#resume_session`, `SessionsController#create`).

## Support terms (contract)

From the Produto 4 report, valid during the license term, business days and
business hours:

| Severity | Examples | Response | Fix or workaround |
|---|---|---|---|
| Critical | platform down; alarms not evaluated; SMS or email not sent | 4 business hours | 1 business day |
| High | important feature broken with no workaround | 1 business day | 3 business days |
| Medium | failure with a workaround | 2 business days | 10 business days |
| Low | questions, visual tweaks, copy | 3 business days | next update, within 20 business days |

Outside business hours, critical issues are best effort. Outages of third-party
services (CEMADEN, Open-Meteo, OpenWeatherMap, Twilio, SES, Hetzner) only require
notifying the client.

## Gotchas

- **Kamal secrets and `\n`.** The `.kamal/secrets` parser turns `'\n'` inside
  `$(...)` into `n`. `tr -d '\n'` silently deleted every "n" from the backup key.
  Use `openssl base64 -A`, which already writes a single line.
- **System tests on Chrome 159+.**
  `test/application_system_test_case.rb` patches Capybara's session reset, which
  used a wildcard origin that Chrome now rejects. It also starts a fresh browser
  for each test: under chromedriver, a tab that has gone through several Turbo
  form submissions to the same URL can stop receiving input.
- **Local PostGIS.** Homebrew's `postgis` bottle only ships for PostgreSQL 18+.
  For the `postgresql@17` used here, PostGIS 3.5 was built from source
  (`--without-protobuf --without-topology --without-raster`).
- **Async chart controllers.** ECharts controllers `await import("echarts")` in
  `connect()` and must return early if `!this.element.isConnected`; otherwise a
  Turbo page swap leaks the chart.
- **Mission Control** is configured in `config/application.rb`
  (`base_controller_class`, `http_basic_auth_enabled = false`).

## Pending and future work

- **DMARC.** `nailariscos.com` has `p=none` and sends reports to
  `dmarc@nailariscos.com`, but the domain has no MX record, so the reports are
  lost. Point `rua=` at a real mailbox or a DMARC service, then move to
  `p=quarantine`.
- **Free plans.** OpenWeatherMap, CARTO and Open-Meteo run on free plans. Open-Meteo's
  free API is meant for non-commercial use; if usage or terms change, subscribe and
  set the key in credentials.
- **Dropped from scope.** The signed proposal listed an open API and SHP/KML/CSV
  formats. The client dropped both later, so don't build them for the contract.
