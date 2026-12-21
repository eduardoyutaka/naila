# Naila

Real-time flood risk monitoring for Curitiba, Brazil, built for the Defesa Civil.
Naila collects rainfall and weather data (CEMADEN, Open-Meteo, OpenWeatherMap),
evaluates configurable alarms for each river basin, notifies the team by SMS and
email, and shows the risk live on a map.

Production: https://nailariscos.com (login required).

## Stack

Rails 8.1 · Ruby 3.4.7 · PostgreSQL 17 + PostGIS · Hotwire (Turbo, Stimulus) ·
Tailwind CSS 4 with Catalyst · OpenLayers 10 · ECharts 5 · Solid Queue / Cache / Cable ·
deployed with Kamal on Hetzner.

## Local setup

Requires PostgreSQL 17 with PostGIS available locally (see the PostGIS note in
[`docs/operations.md`](docs/operations.md#gotchas)).

```bash
bin/setup --skip-server  # install gems; create, migrate and seed the database
bin/dev                  # app + Tailwind watcher on http://localhost:3000
```

Seed login: `admin@naila.curitiba.pr.gov.br` / `naila2026` (development only).

## Tests

```bash
bin/rails test           # unit and integration
bin/rails test:system    # browser tests (headless Chrome)
```

CI only runs security scans and lint, so run both suites before pushing.

## Documentation

- [`CLAUDE.md`](CLAUDE.md): architecture, domain model, conventions and gotchas.
- [`docs/operations.md`](docs/operations.md): production infrastructure, deploy,
  backup and restore, secrets, accounts and support terms.
