# CLAUDE.md — Stratum-Spring Guidelines & Architecture Directives

> **«Aislamiento por diseño, no por disciplina»** — *(“Isolation by design, not by discipline”)*

## Repository Overview
`stratum-spring` provides a production-grade enterprise boilerplate for **Java 21 LTS / Spring Boot 3.3+** workloads running as a **Tier 3 Consumer Workload** within the Stratum Sovereign Architecture.

## Architectural Constraints (Revision 3.0.0)
1. **Explicit Compose Profiles (Zero Unprofiled Services):**
   - Every service in `docker-compose.yml` MUST declare an explicit `profiles:` list (`multi-org`, `multi-org-dedicated`, `unique-org`, `unique-org-dedicated`, `standalone`). Legacy profile `all` is forbidden.
   - Use YAML anchors (`x-app-common`, `x-app-env`, `x-app-labels`) to prevent service duplication.
2. **Network Boundaries & Optional Outbound:**
   - `app-multi-org`: attached strictly to `tenant_network` (`external: true`, `stratum_${TENANT_ORG}_internal`).
   - `app-unique-org`: attached strictly to `stratum_applications` (`external: true`) under alias `app-${APP_PROJECT:-spring}`, with optional `CACHE_PASSWORD=${CACHE_PASSWORD:-}`.
   - `multi-org-dedicated` / `unique-org-dedicated`: dual-homed web service (`tenant_network` or `stratum_applications` + private `app_internal` with `internal: true`, `enable_ipv6: false`).
   - Dedicated `postgres` (`scram-sha-256`) and `valkey` (`valkey/valkey:8.1-alpine`, `user: "999:1000"`, `--aclfile /tmp/users.acl`) MUST attach **exclusively** to `app_internal`.
   - `docker-compose.outbound.yml` is optional (disabled by default) and attaches **exclusively** the production web service (`app-*`, never `postgres`, `valkey`, or `standalone`) to `stratum_outbound`.
   - Never declare `internal: true` on `external: true` networks.
3. **Zero Public Ports:**
   - Never bind `0.0.0.0` or `::`. Only `app-standalone` may publish `127.0.0.1:${APP_LOCAL_PORT:-8080}:8080`.
4. **Container Hardening & JVM Tuning:**
   - Pinned images only (zero `:latest`): `stratum-spring:3.0.0`, `21-jre-alpine`, `3.9-eclipse-temurin-21-alpine`, `postgres:16-alpine`, `valkey/valkey:8.1-alpine`.
   - Non-root execution: `USER spring:spring` (**UID/GID `1000`** in `Dockerfile`, never `10001`).
   - Enforce `read_only: true`, `cap_drop: [ALL]`, `no-new-privileges: true`, Tini PID 1 (`ENTRYPOINT ["/sbin/tini", "--"]`), and `/tmp` `tmpfs` (`nosuid,nodev,exec` on `app-*` for Tomcat workdir).
   - JVM flags: `-XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0 -XX:+ExitOnOutOfMemoryError`.
   - Spring `application.yml` maps `${CACHE_HOST:${REDIS_HOST:valkey}}`, `${CACHE_PORT:${REDIS_PORT:6379}}`, and `${CACHE_PASSWORD:${REDIS_PASSWORD:}}` to `spring.data.redis` strictly for nominative RESP2/RESP3 compatibility with Valkey.
   - Actuator exposes only `/actuator/health` (`show-details: never`).
5. **Timezone & Locale:**
   - Standardized to `TZ=UTC`. Never hardcode regional timezones.

## Attribution & Legal
- **Author & Copyright:** Sandra Gabriela Puerto Torres (SGPT) / Isora Cloud Group
- **AI Engineering:** Google Antigravity AI · DeepSeek
- **License:** Apache License, Version 2.0 (Apache-2.0) — see `THIRD-PARTY-NOTICES.md`
- **Revision:** 3.0.0
