# Stratum-Spring · Enterprise Workload Architecture
*(Java 21 LTS · Spring Boot 3.3+)*

> *"Isolation by design, not by discipline."*
>
> 📖 **[Manual de Operación y Despliegue Paso a Paso](docs/MANUAL_DE_USO.md)**

[![Platform](https://img.shields.io/badge/Platform-Stratum%20Core%20v2.0-4f46e5?style=for-the-badge&logo=docker&logoColor=white)](#1-overview)
[![Author](https://img.shields.io/badge/Author-Sandra%20Puerto%20%7C%20Isora-f59e0b?style=for-the-badge&logo=linkedin&logoColor=white)](https://stratum.isora.com.co)
[![Java](https://img.shields.io/badge/Java-21%20LTS-ED8B00?style=for-the-badge&logo=openjdk&logoColor=white)](https://adoptium.net/)
[![Spring](https://img.shields.io/badge/Spring%20Boot-3.3+-6DB33F?style=for-the-badge&logo=springboot&logoColor=white)](https://spring.io/projects/spring-boot)
[![Security](https://img.shields.io/badge/Security-Cap--Drop%20%7C%20No--New--Privileges-emerald?style=for-the-badge)](SECURITY.md)
[![License](https://img.shields.io/badge/License-Apache--2.0-blue.svg?style=for-the-badge)](LICENSE)

**Product Suite:** Stratum Sovereign Multi-Tenant Architecture  
**Repository:** `stratum-spring` *(spring-stratum)*  
**Component:** `consumer-workload`  
**Pattern:** Stratum Sovereign Consumer (Tier 3)  
**Revision:** 1.0.0  
**Status:** Production  

---

## 1. Overview

`stratum-spring` delivers an enterprise-grade, code-agnostic container environment and runtime for **Java (17 / 21 LTS / latest)** and Spring Boot / Quarkus / Micronaut workloads engineered to operate as a **pure Tier 3 Consumer Workload** inside the **Stratum-Core Organization Island Architecture**.

> **Separation of Concerns:** Stratum does not ship application code or internal Java classes. Your development team or CI/CD pipeline builds your executable `.jar` and drops it into the repository (e.g. `app.jar` or `target/*.jar`). Stratum handles container hardening, JVM cgroups memory adaptation (`-XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0`), non-root user execution (`spring`), database connectivity, and sovereign in-memory caching.

### Architectural Invariants
* **Code-Agnostic & Zero Maintenance:** The Java runtime image tag is parameterized via `JAVA_IMAGE_TAG` in `.env` (supports `17-jre-alpine`, `21-jre-alpine`, `latest`), preventing Java version lock-in.
* **Zero Host Ports:** No external port bindings (`ports:` is empty). All ingress is terminated by the organization Nginx router.
* **Internal Network Confinement:** Connected strictly to `stratum_${TENANT_ORG}_internal` (`external: true`). Zero access to `stratum_dmz`.
* **Split-Horizon Relational Persistence:** Connects to PostgreSQL via `stratum-database-nginx:5432` with connection pooling.
* **Sovereign Local Cache:** Dedicated Redis 7 container for Spring Data Redis caching and sessions (ADR-0003).
* **Container Hardening:** Runs as unprivileged user `spring`, `-XX:+UseContainerSupport`, `cap_drop: [ALL]`.

---

## 2. Quick Start

```bash
# 1. Provision database for your tenant using Stratum-CLI
stratum db create acme spring-service --engine postgres

# 2. Configure environment
cp .env.example .env
nano .env

# 3. Start the workload
docker compose up -d --build

# 4. Expose route through the organization router
stratum route add acme spring-service stratum-app-acme-spring:8080 --domain api.acme.example.com
```

---

## 3. License & Authorship
- **Author & Copyright:** Sandra Gabriela Puerto Torres / Isora Cloud Group
- **License:** Apache License, Version 2.0 (Apache-2.0)
