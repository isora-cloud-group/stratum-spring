# CLAUDE.md — Stratum-Spring Guidelines & Architecture Directives

> **«Aislamiento por diseño, no por disciplina»** — *(“Isolation by design, not by discipline”)*

## Repository Overview
`stratum-spring` provides a production-grade enterprise boilerplate for **Java 21 LTS / Spring Boot 3.3+** workloads running as a pure **Tier 3 Consumer Workload** inside the **Stratum Sovereign Multi-Tenant Architecture**.

## Architectural Constraints (Revision 2.0.0)
1. **Network Boundary:**
   - Attached exclusively to `stratum_${TENANT_ORG}_internal` (`external: true`).
   - Zero Host Ports: Ingress is terminated strictly by the organization Nginx router (`stratum-org`).
2. **Dual Operational Modes:**
   - **Production:** Connects to PostgreSQL via Split-Horizon proxy `stratum-database-nginx:5432` and sovereign Redis.
   - **Standalone (`--profile standalone`):** Provisions local PostgreSQL 16 and Redis 7 containers for developer/staging isolation.
3. **Container Hardening & JVM Tuning:**
   - Multi-stage build on Eclipse Temurin 21 JRE Alpine.
   - Unprivileged user execution (`USER spring:spring`, UID/GID 1000).
   - Tini init process for signal propagation.
   - JVM flags: `-XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0 -XX:+ExitOnOutOfMemoryError`.
   - Security options: `cap_drop: [ALL]`, `no-new-privileges: true`.
   - In-memory scratch disk mounted at `tmpfs: /tmp`.
4. **Timezone & Locale:**
   - Standardized to `TZ=UTC`. Never hardcode regional timezones.

## Attribution & Legal
- **Author & Copyright:** Sandra Gabriela Puerto Torres / Isora Cloud Group
- **License:** Apache License, Version 2.0 (Apache-2.0)
- **Revision:** 2.0.0
