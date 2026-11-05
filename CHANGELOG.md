# Changelog — Stratum-Spring

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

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
