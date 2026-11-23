# Contributing to Stratum-Spring

Thank you for contributing to Stratum-Spring!

## Architectural Rules (v3.1.0)
1. **Explicit Compose Profiles:** Every service in `docker-compose.yml` and `docker-compose.outbound.yml` must belong to an explicit mode (`delegated`, `isolated`, `test`). Never leave unprofiled services or reintroduce legacy profiles (`multi-org*`, `unique-org*`, `standalone`, `all`).
2. **Zero Public Ports:** Never publish `0.0.0.0` or `::` bindings. Only `app-test` binds `127.0.0.1:${APP_LOCAL_PORT:-8080}:8080`.
3. **Persistence & Cache Boundary:** In `delegated`, relational DB connections target `stratum-database-nginx:5432` and cache targets Org Valkey (`valkey:6379`) with `<org>_<app>` ACLs. In `isolated` / `test`, `postgres` (`scram-sha-256`) and `valkey` (`valkey/valkey:8.1-alpine`, prefix ACL hardened) attach exclusively to `app_internal` (`internal: true`).
4. **Hardening & 1:1 Env Parity:** Runtime containers must run as unprivileged `spring:spring` (UID/GID `1000`) with `read_only: true`, `cap_drop: [ALL]`, `no-new-privileges:true`, and 1:1 `.env.example` <-> Compose parity.
