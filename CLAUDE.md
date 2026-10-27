# CLAUDE.md — Stratum-Spring Guidelines & Architecture Directives

> **«Aislamiento por diseño, no por disciplina»** — *(“Isolation by design, not by discipline”)*

## Repository Overview
`stratum-spring` provides a production-grade enterprise boilerplate for **Java 21 LTS / Spring Boot 3** workloads running as a pure **Tier 3 Consumer Workload** inside the **Stratum Sovereign Multi-Tenant Architecture**.

## Architectural Constraints
1. **Network Boundary:**
   - Attached exclusively to `stratum_${TENANT_ORG}_internal`.
   - Never exposes host ports; ingress is terminated at the organization Nginx router.
2. **Persistence & Cache:**
   - PostgreSQL: Connected via Split-Horizon proxy `stratum-database-nginx:5432`.
   - Redis: Dedicated sovereign local container (`redis:6379`) for Spring Data Redis.
3. **Container Hardening & JVM Tuning:**
   - Multi-stage build on Eclipse Temurin Alpine JRE.
   - Non-root user execution (`spring`).
   - Tini init process.
   - JVM flags: `-XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0`.
   - `cap_drop: [ALL]`, `no-new-privileges: true`.

## Attribution & Legal
- **Author & Copyright:** Sandra Gabriela Puerto Torres / Isora Cloud Group
- **License:** Apache License, Version 2.0 (Apache-2.0)
- **Version:** 1.0.0
