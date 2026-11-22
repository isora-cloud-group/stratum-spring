# Contributing to Stratum-Spring

Thank you for contributing to Stratum-Spring!

## Architectural Rules (v3.0.0)
1. **Explicit Compose Profiles:** Every service in `docker-compose.yml` must belong to an explicit profile (`multi-org`, `multi-org-dedicated`, `unique-org`, `unique-org-dedicated`, `standalone`). Never leave unprofiled services or reintroduce `all`.
2. **Zero Public Ports:** Never publish `0.0.0.0` or `::` bindings. Only `app-standalone` may bind `127.0.0.1:${APP_LOCAL_PORT:-8080}:8080`.
3. **Persistence & Cache Boundary:** In `multi-org` / `unique-org`, relational DB connections target `stratum-database-nginx:5432`. In `*-dedicated` / `standalone`, `postgres` (`scram-sha-256`) and `valkey` (`valkey/valkey:8.1-alpine`, ACL hardened, ADR-0005) attach exclusively to `app_internal` (`internal: true`).
4. **Hardening & Non-Root Execution:** Runtime containers must run as unprivileged `spring:spring` (UID/GID `1000`) with `read_only: true`, `cap_drop: [ALL]`, and `no-new-privileges:true`.
