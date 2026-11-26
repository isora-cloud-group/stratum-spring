# CLAUDE.md — Stratum-Spring Guidelines & Architecture Directives

> **"Isolation by design, not by discipline."**

## Repository Overview
`stratum-spring` provides a hardened enterprise template for **Java 21 LTS / Spring Boot 3.3+** workloads (`v3.1.0`) running as a **Tier 3 Consumer Workload** within the Stratum Sovereign Architecture.

## Architectural Constraints (Revision 3.1.0)
1. **Explicit Compose Profiles (Zero Unprofiled Services):**
   - Every service in `docker-compose.yml` and `docker-compose.outbound.yml` MUST declare an explicit `profiles:` list (`delegated`, `isolated`, `test`). Never combine exclusive modes concurrently, and never reintroduce retired profiles (`multi-org*`, `unique-org*`, `standalone`, `all`).
   - Use YAML anchors (`x-app-common`, `x-app-env`, `x-app-labels`) to prevent service duplication.
2. **Network Boundaries & Optional Outbound:**
   - `app-delegated`: attached strictly to `tenant_network` (`external: true`, `stratum_${TENANT_ORG}_internal`).
   - `app-isolated`: dual-homed web service (`tenant_network` + private `app_internal` with `internal: true`, `enable_ipv6: false`).
   - Dedicated `postgres` (`scram-sha-256`) and `valkey` (`valkey/valkey:8.1-alpine`, `user: "999:1000"`, `/tmp/users.acl`) MUST attach **exclusively** to `app_internal`.
   - `docker-compose.outbound.yml` attaches **exclusively** `app-delegated` or `app-isolated` to `stratum_outbound`; never engines, never `test` mode.
   - Never declare `internal: true` on `external: true` networks.
3. **Zero Public Ports:**
   - Never bind `0.0.0.0` or `::`. Only `app-test` (`profiles: ["test"]`) publishes `127.0.0.1:${APP_LOCAL_PORT:-8080}:8080` via `test_local` (`enable_icc: false`).
4. **1:1 Env Parity, Valkey 8.1 ACLs & JVM Tuning:**
   - Every `${VAR}` interpolated in `docker-compose*.yml` MUST exist in `.env.example` and vice versa (enforced by `stratum-core/tests/validate_specs.py` — zero `:latest` tags).
   - Non-root execution: `USER spring:spring` (**UID/GID `1000`** in `Dockerfile`), `read_only: true`, `cap_drop: [ALL]`, `no-new-privileges: true`, Tini PID 1 (`ENTRYPOINT ["/sbin/tini", "--"]`), and `/tmp` `tmpfs` (`nosuid,nodev,exec` for embedded Tomcat workdir).
   - Spring `application.yml` maps `CACHE_HOST`, `CACHE_PORT`, `CACHE_USER`, `CACHE_PASSWORD`, and `CACHE_PREFIX` (`spring.data.redis.username` + `spring.cache.redis.key-prefix`) strictly for nominative RESP2/RESP3 compatibility with Valkey 8.1.
   - Isolated/test `valkey` enforces `user default off`, `user healthcheck on >$VALKEY_HEALTHCHECK_PASSWORD -@all +ping` (strict left-to-right rule order), and prefix-scoped app ACL (`~${CACHE_PREFIX}* &${CACHE_PREFIX}*`).
   - Actuator exposes only `/actuator/health` (`show-details: never`).

## Attribution & Legal
- **Architect, Designer & Project Owner:** Sandra Gabriela Puerto Torres (SGPT) / Isora Cloud Group *(architect and designer; not the code creator)*
- **Code Generation & AI Engineering:** Google Antigravity AI · DeepSeek *(initial v1 code generation)*
- **License:** Apache License, Version 2.0 (Apache-2.0) — see `THIRD-PARTY-NOTICES.md`
- **Revision:** 3.1.0
