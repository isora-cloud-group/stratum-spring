# Changelog — Stratum-Spring

All notable changes to this project will be documented in this file.

## [1.0.0] - 2026-10-27
### Added
- Initial release of the Stratum Spring Boot workload boilerplate.
- Eclipse Temurin Java 21 LTS multi-stage Dockerfile with Tini init.
- Spring Boot 3.3+ integration with Spring Data JPA (PostgreSQL) and Spring Data Redis.
- Sovereign local Redis 7 integration for tenant caching and event bus.
- Split-Horizon database routing to PostgreSQL via Stratum Core.
- Comprehensive step-by-step user manual in `docs/MANUAL_DE_USO.md`.
- CI/CD workflow for Docker Compose syntax validation.
- Standard governance, security, and AI rules (`CLAUDE.md`, `.cursorrules`).
