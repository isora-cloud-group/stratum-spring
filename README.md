# Stratum-Spring · Enterprise Workload Architecture
*(Java 21 LTS · Spring Boot 3.3+)*

> **«Aislamiento por diseño, no por disciplina»** — *(“Isolation by design, not by discipline”)*
>
> *Stratum is a sovereign reference architecture and engineering toolkit designed to isolate multiple independent organizations or applications using Linux kernel network namespaces and `DOCKER-USER` netfilter rules. It minimizes reliance on operational discipline for workload isolation and does not constitute a guarantee of outcome.*
>
> 📖 **[Step-by-Step Operations and Deployment Manual](docs/MANUAL_DE_USO.md)** · 📜 **[Third-Party Notices & Licenses](THIRD-PARTY-NOTICES.md)**

[![Platform](https://img.shields.io/badge/Platform-Stratum%20v3.0-4f46e5?style=for-the-badge&logo=docker&logoColor=white)](#1-overview)
[![Author](https://img.shields.io/badge/Copyright%20%26%20Architect-Sandra%20Gabriela%20Puerto%20Torres%20(SGPT)-f59e0b?style=for-the-badge&logo=shield&logoColor=white)](https://sandrapuerto.com)
[![Distributor](https://img.shields.io/badge/Distributor-Isora%20Cloud%20Group-0ea5e9?style=for-the-badge&logo=cloud&logoColor=white)](https://stratum.isora.com.co)
[![Java](https://img.shields.io/badge/Java-21%20LTS-ED8B00?style=for-the-badge&logo=openjdk&logoColor=white)](https://adoptium.net/)
[![Spring](https://img.shields.io/badge/Spring%20Boot-3.3+-6DB33F?style=for-the-badge&logo=springboot&logoColor=white)](https://spring.io/projects/spring-boot)
[![Cache](https://img.shields.io/badge/Cache-Valkey%208.1%20ACL%20(BSD--3)-dc2626?style=for-the-badge&logo=linux&logoColor=white)](#3-architectural-invariants)
[![Security](https://img.shields.io/badge/Security-Zero%20Public%20Ports%20%7C%20Read--Only%20RootFS-emerald?style=for-the-badge)](SECURITY.md)
[![License](https://img.shields.io/badge/License-Apache--2.0-blue.svg?style=for-the-badge)](LICENSE)

**Product Suite:** Stratum Sovereign Architecture  
**Repository:** `stratum-spring`  
**Component:** `consumer-workload`  
**Pattern:** Stratum Tier 3 Consumer Workload  
**Revision:** 3.0.0  
**Status:** Production  

---

## 1. Overview

`stratum-spring` delivers an enterprise-grade, hardened container runtime for **Java 21 LTS** and **Spring Boot 3.3+** microservices engineered as a **Tier 3 Consumer Workload** within the Stratum architecture.

In **v3.0.0**, `stratum-spring` implements:
- **Five Explicit Additive Compose Profiles** (zero unprofiled services; legacy `all` removed): `multi-org`, `multi-org-dedicated`, `unique-org`, `unique-org-dedicated`, and `standalone`.
- **Optional Outbound Override (`docker-compose.outbound.yml`):** Disabled by default; attaches **exclusively** the Spring Boot web service to `stratum_outbound` (`external: true`, `enable_icc=false`, `DOCKER-USER` egress filtered).
- **Valkey 8.1 ACL Compatibility (`valkey/valkey:8.1-alpine`, BSD-3-Clause):** Replaces Redis in dedicated/standalone profiles (`user: "999:1000"`, `read_only: true`, `--aclfile /tmp/users.acl` mode `600`, `allkeys-lru`), while preserving nominative `SPRING_DATA_REDIS_*` RESP2/RESP3 client compatibility via the uniform `CACHE_HOST` / `CACHE_PORT` / `CACHE_PASSWORD` contract.
- **Immutable Runtime Hardening:** `read_only: true` root filesystem, volatile `/tmp` `tmpfs` (`exec` enabled strictly for embedded Tomcat workdir), non-root `spring:spring` (**UID/GID `1000`**), `cap_drop: [ALL]`, `no-new-privileges:true`, Tini PID 1, and cgroup v2 JVM flags (`-XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0`).
- **Zero Public Ports:** Prohibits `0.0.0.0` and `::` bindings everywhere; only `--profile standalone` binds `127.0.0.1:${APP_LOCAL_PORT:-8080}:8080`.

---

## 2. Five Deployment Scenarios & Network Topology

| Profile (`--profile`) | Active Services | Network Attachments | DB & Cache Targets | Host Ports |
|---|---|---|---|---|
| **`multi-org`** | `app-multi-org` | `tenant_network` (`stratum_${TENANT_ORG}_internal`) | `DB_HOST=stratum-database-nginx`, `CACHE_HOST=valkey` (tenant island) | None |
| **`multi-org-dedicated`** | `app-multi-org-dedicated`, `postgres`, `valkey` | App: `tenant_network` + `app_internal`; Engines: **`app_internal` only** (`internal: true`) | `DB_HOST=postgres`, `CACHE_HOST=valkey` | None |
| **`unique-org`** | `app-unique-org` | `stratum_applications` (alias `app-${APP_PROJECT:-spring}`) | `DB_HOST=stratum-database-nginx`; `CACHE_PASSWORD` optional | None |
| **`unique-org-dedicated`** | `app-unique-org-dedicated`, `postgres`, `valkey` | App: `stratum_applications` (alias `app-${APP_PROJECT:-spring}`) + `app_internal`; Engines: **`app_internal` only** (`internal: true`) | `DB_HOST=postgres`, `CACHE_HOST=valkey` | None |
| **`standalone`** | `app-standalone`, `postgres`, `valkey` | All confined strictly to `app_internal` (`internal: true`) | `DB_HOST=postgres`, `CACHE_HOST=valkey` | `127.0.0.1:${APP_LOCAL_PORT:-8080}:8080` |

### 2.1. Multi-Org & Multi-Org-Dedicated Flow

```mermaid
flowchart TD
    subgraph INGRESS ["Tier 2: stratum-org (${TENANT_ORG})"]
        CF["cloudflared (stratum_egress)"]
        ORG_ING(("stratum_${TENANT_ORG}_ingress<br/>internal: true"))
        R_ORG["nginx-org-boundary"]
        ORG_NET(("stratum_${TENANT_ORG}_internal<br/>internal: true"))
        VK_ORG[("Valkey 8.1 ACL (Org)")]
    end

    subgraph SPRING_STD ["Profile: multi-org"]
        APP_M["app-multi-org<br/>(spring UID 1000, read_only: true)"]
    end

    subgraph SPRING_DED ["Profile: multi-org-dedicated"]
        APP_MD["app-multi-org-dedicated<br/>(dual-homed web service)"]
        APP_INT(("app_internal<br/>internal: true, ipv6: off"))
        PG_DED[("PostgreSQL 16<br/>scram-sha-256")]
        VK_DED[("Valkey 8.1 ACL<br/>999:1000, read_only: true")]
    end

    subgraph CORE ["Tier 1: stratum-core"]
        DB_PROXY["stratum-database-nginx (DMZ)"]
        PG_CORE[("Core PostgreSQL 16")]
    end

    CF --> ORG_ING --> R_ORG --> ORG_NET
    ORG_NET --> VK_ORG
    ORG_NET --> APP_M
    ORG_NET --> APP_MD
    APP_M -->|"L4 :5432"| R_ORG --> DB_PROXY --> PG_CORE
    APP_MD --> APP_INT
    APP_INT --> PG_DED
    APP_INT --> VK_DED
```

### 2.2. Unique-Org & Unique-Org-Dedicated Flow

```mermaid
flowchart TD
    subgraph GATEWAY ["Tier 1: stratum-core/gateway (--profile unique-org)"]
        CF_U["cloudflared (stratum_egress)"]
        NPM["Nginx Proxy Manager (gateway_internal)"]
        GK["stratum-apps-gatekeeper<br/>(:8080 allow DMZ | :5432 L4)"]
        APPS_NET(("stratum_applications<br/>internal: true"))
    end

    subgraph APP_U_STD ["Profile: unique-org"]
        APP_U["app-unique-org<br/>alias: app-${APP_PROJECT:-spring}:8080"]
    end

    subgraph APP_U_DED ["Profile: unique-org-dedicated"]
        APP_UD["app-unique-org-dedicated<br/>alias: app-${APP_PROJECT:-spring}:8080"]
        APP_INT_U(("app_internal<br/>internal: true"))
        PG_U[("PostgreSQL 16")]
        VK_U[("Valkey 8.1 ACL")]
    end

    CF_U --> NPM -->|"X-Stratum-Upstream: app-spring<br/>X-Stratum-Port: 8080"| GK --> APPS_NET
    APPS_NET --> APP_U
    APPS_NET --> APP_UD
    APP_U -->|":5432"| GK
    APP_UD --> APP_INT_U
    APP_INT_U --> PG_U
    APP_INT_U --> VK_U
```

### 2.3. Health & Readiness Probes Lifecycle

Spring Boot Actuator exposes **only `/actuator/health`** (including `/actuator/health/liveness` and `/actuator/health/readiness`) with `show-details: never`. External PostgreSQL and Valkey health indicators are intentionally decoupled (`management.health.redis.enabled: false`, `management.health.db.enabled: false`) so transient downstream latency does not flap container orchestration probes.

```mermaid
sequenceDiagram
    autonumber
    participant Probe as Docker Healthcheck / Router
    participant Spring as Spring Boot App (:8080)
    participant Actuator as Spring Actuator

    Probe->>Spring: GET /actuator/health (or /health, /ready)
    Spring->>Actuator: Evaluate livenessState & readinessState
    Actuator-->>Spring: {"status": "UP"} (show-details: never)
    Spring-->>Probe: HTTP 200 {"status": "UP"}
```

---

## 3. Architectural Invariants & Shared Responsibility

* **Explicit Profiles Only:** Every service in `docker-compose.yml` declares `profiles:`. Running without `--profile` or `COMPOSE_PROFILES` starts zero services.
* **Zero Public Ports:** Zero `0.0.0.0` or `::` host bindings. Only `app-standalone` exposes `127.0.0.1:${APP_LOCAL_PORT:-8080}:8080`.
* **Linux Kernel Network Namespaces + `DOCKER-USER`:** `app_internal` enforces `internal: true` and `enable_ipv6: false`. Dedicated `postgres` and `valkey` engines never join `tenant_network`, `stratum_applications`, or `stratum_outbound`.
* **Container Hardening:** Runs as non-root `spring:spring` (**UID/GID `1000`**), `read_only: true`, `/tmp` `tmpfs`, `cap_drop: [ALL]`, `no-new-privileges:true`, and Tini PID 1.
* **Shared Responsibility & Compliance Notice:** Stratum enforces boundary isolation between independent tenant islands (`multi-org`) and core DMZ/database planes. When running standard `multi-org` (sharing `stratum_${TENANT_ORG}_internal` among an org's apps) or `unique-org` (single organization sharing `stratum_applications` across apps), peer web services share a network segment; internal separation relies on scoped PostgreSQL roles (`<org>_<service>`) and application hardening. For workloads requiring strict persistence isolation or higher regulatory separation (ISO 27001 / SOC 2 / GDPR), deploy `multi-org-dedicated` or `unique-org-dedicated`.

> [!WARNING]
> **Drain Active Queues Before Migrating from Redis to Valkey 8.1:**  
> Stratum configures Valkey with `--save "" --appendonly no` (volatile memory, ADR-0003 / ADR-0005). Before migrating an existing deployment from a legacy Redis container to `valkey/valkey:8.1-alpine`, drain all active caches/queues and shut down the old container cleanly.  
> *Nominative Trademark Note:* References to **Redis®** (`spring-boot-starter-data-redis`, `SPRING_DATA_REDIS_*`, `redis` network alias) are strictly nominative to maintain **RESP2/RESP3** wire-protocol compatibility with **Valkey**.

---

## 4. Quick Start

### 4.1. Multi-Org (`--profile multi-org` or `multi-org-dedicated`)

```bash
cp .env.example .env && chmod 600 .env
# Provision least-privilege PostgreSQL role <org>_<service>:
stratum db create acme spring --engine postgres

# Standard (shared core PostgreSQL + org Valkey):
docker compose --profile multi-org up -d --build

# Or Dedicated (isolated private PostgreSQL 16 + Valkey 8.1 ACL in app_internal):
docker compose --profile multi-org-dedicated up -d --build

# Register L7 route in stratum-org:
stratum route add acme spring app-spring:8080 --domain api.example.com
```

### 4.2. Unique-Org (`--profile unique-org` or `unique-org-dedicated`)

```bash
cp .env.example .env && chmod 600 .env

# Standard (no Valkey required; CACHE_PASSWORD may remain empty):
docker compose --profile unique-org up -d --build

# Or Dedicated (private PostgreSQL 16 + Valkey 8.1 ACL inside app_internal):
docker compose --profile unique-org-dedicated up -d --build

# Generate NPM gatekeeper headers via stratum-cli:
stratum route unique-org --project spring --port 8080 --domain api.example.com --check
```

### 4.3. Optional Outbound Egress (`docker-compose.outbound.yml`)

```bash
# Attaches ONLY the Spring Boot web service to `stratum_outbound` (never postgres/valkey):
docker compose -f docker-compose.yml -f docker-compose.outbound.yml --profile unique-org up -d
```

### 4.4. Standalone Development Mode (`--profile standalone`)

```bash
cp .env.example .env && chmod 600 .env
docker compose --profile standalone up -d --build
curl -fsS http://127.0.0.1:8080/actuator/health
```

---

## 5. Configuration Reference (`.env.example`)

| Variable | Description | Default Value |
|---|---|---|
| `APP_PROJECT` | Project slug (creates `app-${APP_PROJECT}` alias in `unique-org*`) | `spring` |
| `TENANT_ORG` | Organization slug (required in `multi-org*`, optional in `unique-org*`/`standalone`) | `acme` |
| `APP_PORT` | Internal Spring Boot / Tomcat container port | `8080` |
| `APP_LOCAL_PORT` | Host loopback port (`127.0.0.1`) used **only** by `--profile standalone` | `8080` |
| `TENANT_NETWORK` | External tenant network name override | *(derived `stratum_${TENANT_ORG}_internal`)* |
| `STRATUM_APPLICATIONS_NETWORK` | External `unique-org` network | `stratum_applications` |
| `STRATUM_OUTBOUND_NETWORK` | External optional outbound network | `stratum_outbound` |
| `APP_INTERNAL_NETWORK` | Private `internal: true` network override for `*-dedicated` / `standalone` | *(derived `stratum_${APP_PROJECT}_internal`)* |
| `DB_CONNECTION` / `DB_HOST` / `DB_PORT` | Relational database contract (`stratum-database-nginx` or `postgres`) | `pgsql` / `stratum-database-nginx` / `5432` |
| `DB_NAME` / `DB_USER` / `DB_PASSWORD` | Scoped PostgreSQL catalog, role (`<org>_<project>`), and password | `acme_spring` / `acme_spring` / *(Required)* |
| `DB_SSLMODE` | PostgreSQL TLS mode | `prefer` |
| `CACHE_HOST` / `CACHE_PORT` / `CACHE_PASSWORD` | Valkey 8.1 RESP contract (optional in standard `unique-org`) | `valkey` / `6379` / *(Required with Valkey)* |
| `STRATUM_CACHE_IMAGE` / `STRATUM_CACHE_VERSION` | Pinned Valkey image & tag | `valkey/valkey` / `8.1-alpine` |
| `POSTGRES_IMAGE` / `POSTGRES_VERSION` | Pinned PostgreSQL image & tag | `postgres` / `16-alpine` |
| `SPRING_IMAGE` / `SPRING_VERSION` | Pinned Spring application image & tag | `stratum-spring` / `3.0.0` |
| `JAVA_IMAGE_TAG` / `MAVEN_IMAGE_TAG` | Pinned Temurin JRE & Maven builder tags | `21-jre-alpine` / `3.9-eclipse-temurin-21-alpine` |

---

## 6. License & Authorship

- **Author & Copyright:** Sandra Gabriela Puerto Torres (SGPT) / Isora Cloud Group
- **AI Engineering:** Google Antigravity AI · DeepSeek
- **License:** Apache License, Version 2.0 ([LICENSE](LICENSE)) — see [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) for upstream software notices.
