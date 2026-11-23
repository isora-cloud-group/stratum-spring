# Changelog — Stratum-Spring

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [3.1.0] - 2026-11-22
### Added
- **Three Exclusive Modes (`delegated`, `isolated`, `test`):** Refactored `docker-compose.yml` and `docker-compose.outbound.yml` around `stratum-org` islands, loopback `--profile test` (`127.0.0.1:${APP_LOCAL_PORT:-8080}:8080`), and `stratum.org`/`stratum.mode`/`stratum.role` labels.
- **Valkey 8.1 Prefix-Scoped ACLs (`application.yml` & `RootController.java`):** Mapped `CACHE_USER` (`spring.data.redis.username`) and `CACHE_PREFIX` (`spring.cache.redis.key-prefix`) across Spring Boot `3.1.0`; updated dedicated `valkey` to enforce `user default off`, `user healthcheck -@all +ping` (`VALKEY_HEALTHCHECK_PASSWORD`), and prefix-scoped app ACLs.
- **1:1 Env Parity & CI:** Aligned `.env.example` 1:1 with Compose (`APP_TEST_NETWORK`, `CACHE_USER`, `CACHE_PREFIX`, `VALKEY_HEALTHCHECK_PASSWORD`, `SPRING_VERSION=3.1.0`), added `AUDITORIA*.md` to `.gitignore`, and updated `.github/workflows/ci.yml` for the 3-mode matrix and `test` smoke verification.

### Removed
- Retired legacy profiles (`multi-org*`, `unique-org*`, `standalone`, `all`), `stratum_applications`, and `STRATUM_APPLICATIONS_NETWORK`.

## [3.0.0] - 2026-11-22
### Added
- **Five Explicit Deployment Profiles:** Implemented `multi-org`, `multi-org-dedicated`, `unique-org`, `unique-org-dedicated`, and `standalone` using YAML anchors (`x-app-common`, `x-app-env`, `x-app-labels`) with zero unprofiled services.
- **Unique-Org & Dedicated Topology:** Added `app-unique-org` and `app-unique-org-dedicated` attaching exclusively to `stratum_applications` under alias `app-${APP_PROJECT:-spring}`, plus private `app_internal` (`internal: true`, `enable_ipv6: false`) for dedicated engines.
- **Optional Outbound Override (`docker-compose.outbound.yml`):** Disabled by default; attaches exclusively the Spring Boot web service to `stratum_outbound` (`external: true`), never persistence engines or `standalone`.
- **Uniform Tier 3 Environment Contract:** Standardized `.env.example` (`APP_PROJECT=spring`, `TENANT_ORG`, `APP_PORT=8080`, `APP_LOCAL_PORT=8080`, `DB_*`, `CACHE_*`, `STRATUM_CACHE_*`, `POSTGRES_*`, `SPRING_*`) with optional `CACHE_PASSWORD` in standard `unique-org`.
- **Supply Chain & Governance:** Added `renovate.json`, `THIRD-PARTY-NOTICES.md` (upstream image/dependency notices and nominative Redis® trademark notice), and full CI matrix in `.github/workflows/ci.yml` (`actionlint`, `hadolint`, `gitleaks`, `trivy`, 5 profiles + `outbound`, Java unit tests, and standalone smoke verification).

### Changed
- **Cache Migration from Redis to Valkey 8.1 (`valkey/valkey:8.1-alpine`):** Replaced legacy Redis service with hardened Valkey running as `user: "999:1000"`, `read_only: true`, `/tmp/users.acl` (`0600`) disabling high-risk commands (`ACL`, `CONFIG`, `MODULE`, `DEBUG`, `SHUTDOWN`, `SAVE`, `BGSAVE`, `BGREWRITEAOF`, `REPLICAOF`, `SLAVEOF`), `--maxmemory-policy allkeys-lru`, and `REDISCLI_AUTH` healthcheck.
- **Spring Contract & Version Alignment:** Updated `pom.xml`, `application.yml`, `RootController.java`, and `StratumSpringApplicationTests.java` to `3.0.0`, mapping `${CACHE_HOST:${REDIS_HOST:valkey}}`, `${CACHE_PORT:${REDIS_PORT:6379}}`, and `${CACHE_PASSWORD:${REDIS_PASSWORD:}}` to `spring.data.redis` for nominative RESP compatibility.
- **PostgreSQL Hardening:** Enforced `password_encryption=scram-sha-256`, `read_only: true`, `cap_drop: [ALL]`, and `tmpfs` mounts (`/tmp`, `/var/run/postgresql`).
- **Pinned Image Versions & Non-Root UID Clarity:** Eliminated all `:latest` image tags and confirmed real non-root `spring:spring` UID/GID `1000` across `Dockerfile` and all documentation.

### Removed
- Removed legacy `all` Compose profile and unprofiled `app` service.
- Removed unauthenticated `/actuator/info` and `/actuator/metrics` exposure (`management.endpoints.web.exposure.include: health`, `show-details: never`) and sensitive JVM vendor/runtime fields from `GET /`.

### Security
- Enforced `read_only: true` + `tmpfs` across `app-*`, `postgres`, and `valkey`.
- Enforced **Zero Public Ports** (`0.0.0.0` / `::` prohibited; `127.0.0.1:${APP_LOCAL_PORT:-8080}:8080` restricted strictly to `app-standalone`).

## [2.0.0] - 2026-11-05
### Added
- **Multi-Stage Build System:** Maven 3.9 builder stage with automatic compilation and lightweight Eclipse Temurin 21 JRE Alpine runner.
- **Spring Boot 3.3.5 Starter:** Production-ready starter code with `RootController`, `/health`, `/ready`, and Actuator probes.
- **Standalone Mode Parity:** Local PostgreSQL 16 and Redis 7 containers under `--profile standalone` with persistent volumes and healthchecks.
- **Continuous Integration Pipeline:** 4-stage GitHub Actions workflow (`validate-compose`, `java-tests`, `docker-smoke-test`, `security-audit`).
- **Memory & Resource Hardening:** cgroup v2 detection, dynamic JVM heap scaling (`-XX:MaxRAMPercentage=75.0`), tmpfs `/tmp`, and PIDs limits.
- **Architecture Visualizations:** Validated Mermaid flowcharts and sequence diagrams in `README.md` and `docs/MANUAL_DE_USO.md`.

### Changed
- Standardized system timezone to `UTC` across Dockerfile, Compose, and `.env.example` (removed hardcoded Colombia timezone).
- Replaced masking healthcheck (`|| exit 0`) with strict readiness probes against Actuator.
- Upgraded security baseline to non-root user `spring:spring` (UID/GID 1000) and `cap_drop: [ALL]`.
- Parameterized all OCI image labels and network definitions with `${TENANT_ORG}`.

## [1.0.0] - 2026-10-27
### Added
- Initial release of the Stratum Spring Boot workload boilerplate.
- Eclipse Temurin Java 21 LTS Dockerfile with Tini init.
- Sovereign local Redis 7 integration for tenant caching and event bus.
- Split-Horizon database routing to PostgreSQL via Stratum Core.
- User manual in `docs/MANUAL_DE_USO.md`.
