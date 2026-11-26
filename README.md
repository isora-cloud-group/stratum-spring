# Stratum-Spring · Enterprise Workload Architecture
*(Java 21 LTS · Spring Boot 3.3+)*

> **«Aislamiento por diseño, no por disciplina»** — *(“Isolation by design, not by discipline”)*
>
> *Stratum is a sovereign reference architecture and engineering toolkit designed to isolate independent organizations or workloads using Linux kernel network namespaces and `DOCKER-USER` netfilter rules. It minimizes reliance on operational discipline for workload isolation and does not constitute a guarantee of outcome.*
>
> 📖 **[Step-by-Step Operations and Deployment Manual](docs/MANUAL_DE_USO.md)** · 📜 **[Third-Party Notices & Licenses](THIRD-PARTY-NOTICES.md)**

[![Platform](https://img.shields.io/badge/Platform-Stratum%20v3.1-4f46e5?style=for-the-badge&logo=docker&logoColor=white)](#1-overview)
[![Architect & Designer](https://img.shields.io/badge/Architect%20%26%20Designer-Sandra%20Gabriela%20Puerto%20Torres%20(SGPT)-f59e0b?style=for-the-badge&logo=shield&logoColor=white)](https://www.linkedin.com/in/sandra-puerto/)
[![Umbrella Organization](https://img.shields.io/badge/Umbrella%20Org-Isora%20Cloud%20Group-0ea5e9?style=for-the-badge&logo=cloud&logoColor=white)](https://stratum.isora.com.co)
[![Java](https://img.shields.io/badge/Java-21%20LTS-ED8B00?style=for-the-badge&logo=openjdk&logoColor=white)](https://adoptium.net/)
[![Spring](https://img.shields.io/badge/Spring%20Boot-3.3+-6DB33F?style=for-the-badge&logo=springboot&logoColor=white)](https://spring.io/projects/spring-boot)
[![Cache](https://img.shields.io/badge/Cache-Valkey%208.1%20ACL%20(BSD--3)-dc2626?style=for-the-badge&logo=linux&logoColor=white)](#3-architectural-invariants--shared-responsibility)
[![Security](https://img.shields.io/badge/Security-Zero%20Public%20Ports%20%7C%20Read--Only%20RootFS-emerald?style=for-the-badge)](SECURITY.md)
[![License](https://img.shields.io/badge/License-Apache--2.0-blue.svg?style=for-the-badge)](LICENSE)

**Product Suite:** Stratum Sovereign Architecture  
**Repository:** `stratum-spring`  
**Component:** `consumer-workload`  
**Pattern:** Stratum Tier 3 Consumer Workload  
**Revision:** 3.1.0  
**Status:** Production  

---

## 1. Overview

`stratum-spring` delivers an enterprise-grade, hardened container runtime for **Java 21 LTS** and **Spring Boot 3.3+** microservices engineered as a **Tier 3 Consumer Workload** within the Stratum architecture. Whether running one organization or multiple organizations, each organization operates as a `stratum-org` island.

In **v3.1.0**, `stratum-spring` implements:
- **Three Exclusive Compose Modes** (`delegated`, `isolated`, `test`) with zero unprofiled services and legacy profiles (`multi-org*`, `unique-org*`, `standalone`, `all`) removed.
- **Optional Outbound Override (`docker-compose.outbound.yml`):** Disabled by default; attaches **exclusively** `app-delegated` or `app-isolated` to `stratum_outbound` (`external: true`, `enable_icc=false`, `DOCKER-USER` egress filtered).
- **Valkey 8.1 Prefix-Scoped ACLs (`valkey/valkey:8.1-alpine`, BSD-3-Clause):** Enforces `user default off`, isolated `user healthcheck -@all +ping`, and prefix-scoped app user (`CACHE_USER`/`CACHE_PREFIX`), mapping `spring.data.redis.username` and `spring.cache.redis.key-prefix` in `application.yml`.
- **Immutable Runtime Hardening & 1:1 `.env.example` Parity:** `read_only: true`, volatile `/tmp` `tmpfs` (`exec` for embedded Tomcat workdir), non-root `spring:spring` (**UID/GID `1000`**), `cap_drop: [ALL]`, `no-new-privileges:true`, Tini PID 1, and cgroup v2 JVM flags.
- **Zero Public Ports:** Prohibits `0.0.0.0` and `::` bindings everywhere; only `--profile test` binds `127.0.0.1:${APP_LOCAL_PORT:-8080}:8080`.

---

## 2. Three Deployment Modes & Network Topology

| Profile (`--profile`) | Active Services | Network Attachments | DB & Cache Targets | Host Ports |
|---|---|---|---|---|
| **`delegated`** | `app-delegated` | `tenant_network` (`stratum_${TENANT_ORG}_internal`) | `DB_HOST=stratum-database-nginx`, `CACHE_HOST=valkey` (Org Valkey ACL) | None |
| **`isolated`** | `app-isolated`, `postgres`, `valkey` | App: `tenant_network` + `app_internal`; Engines: **`app_internal` only** | `DB_HOST=postgres`, `CACHE_HOST=valkey` (prefix ACL) | None |
| **`test`** | `app-test`, `postgres`, `valkey` | App: `app_internal` + `test_local`; Engines: **`app_internal` only** | `DB_HOST=postgres`, `CACHE_HOST=valkey` | `127.0.0.1:${APP_LOCAL_PORT:-8080}:8080` |

```mermaid
flowchart TD
    CF["Cloudflare Zero Trust Tunnel (stratum-org/tunnel)"]
    BAY["Org Bay: stratum_${TENANT_ORG}_ingress (/28 pool, internal: true)"]
    NPM["Central NPM (stratum-core/gateway @ stratum_dmz 10.201.0.10)"]
    R_ORG["nginx-org-boundary (stratum-org)"]
    DB_PROXY["stratum-database-nginx (DMZ -> blind)"]
    PG_CORE[("Core PostgreSQL 16")]

    subgraph ORG_NET ["tenant_network: stratum_${TENANT_ORG}_internal (internal: true)"]
        VK_ORG[("Org Valkey 8.1 ACL (~org_app:*)")]
        APP_DEL["app-delegated (:8080)"]
        APP_ISO["app-isolated (:8080)"]
    end

    subgraph APP_INT ["app_internal: stratum_${APP_PROJECT}_internal (internal: true)"]
        PG_DED[("Isolated PostgreSQL 16")]
        VK_DED[("Isolated Valkey 8.1 ACL")]
    end

    CF --> BAY --> NPM -->|"stratum_dmz"| R_ORG
    R_ORG --> APP_DEL
    R_ORG --> APP_ISO
    APP_DEL --> VK_ORG
    APP_DEL -->|":5432"| R_ORG --> DB_PROXY --> PG_CORE
    APP_ISO --> APP_INT
    APP_INT --> PG_DED
    APP_INT --> VK_DED
```

---

## 3. Architectural Invariants & Shared Responsibility

* **Explicit Modes Only:** Every service in `docker-compose.yml` and `docker-compose.outbound.yml` declares `profiles:`.
* **Zero Public Ports:** Zero `0.0.0.0` or `::` host bindings. Only `app-test` exposes `127.0.0.1:${APP_LOCAL_PORT:-8080}:8080`.
* **Linux Kernel Network Namespaces + `DOCKER-USER`:** `app_internal` enforces `internal: true` and `enable_ipv6: false`. Dedicated `postgres` and `valkey` never join `tenant_network` or `stratum_outbound`.
* **Container Hardening:** Runs as non-root `spring:spring` (**UID/GID `1000`**), `read_only: true`, `/tmp` `tmpfs`, `cap_drop: [ALL]`, `no-new-privileges:true`, and Tini PID 1.
* **Shared Responsibility:** Stratum enforces boundary isolation between independent tenant islands (`stratum_${TENANT_ORG}_internal`) and core DMZ/database planes. When running `delegated` mode, sibling applications of the same organization share `tenant_network`; internal separation relies on scoped PostgreSQL roles (`<org>_<service>`), Valkey prefix ACLs, and application hardening. Deploy **`--profile isolated`** when per-workload dedicated engines are required.

> [!WARNING]
> **Drain Active Queues Before Migrating from Redis to Valkey 8.1:**  
> Stratum configures Valkey with `--save "" --appendonly no` (volatile memory, ADR-0003 / ADR-0005). Drain all active caches/queues before stopping an older Redis container and starting Valkey.  
> *Nominative Trademark Note:* References to **Redis®** (`spring-boot-starter-data-redis`, `SPRING_DATA_REDIS_*`, `SPRING_CACHE_REDIS_*`, `redis` alias) are strictly nominative for **RESP2/RESP3** wire-protocol compatibility with **Valkey**.

---

## 4. Quick Start

```bash
cp .env.example .env && chmod 600 .env
# Provision delegated PostgreSQL & Valkey ACLs:
stratum db create acme spring -e postgres
stratum db create acme spring -e valkey

# Delegated mode:
docker compose --profile delegated up -d --build
# Isolated mode (private PostgreSQL 16 + Valkey 8.1 ACL in app_internal):
docker compose --profile isolated up -d --build
# Register L7 route in stratum-org:
stratum route add acme spring --domain api.example.com --target app-spring:8080

# Optional web-only outbound egress (never postgres/valkey/test):
docker compose -f docker-compose.yml -f docker-compose.outbound.yml --profile delegated up -d

# Local Test / CI Mode (127.0.0.1:8080):
docker compose --profile test up -d --build
curl -fsS http://127.0.0.1:8080/actuator/health
```

---

## 5. Configuration Reference (`.env.example`)

| Variable | Description | Default Value |
|---|---|---|
| `APP_PROJECT` | Project slug (`stratum_${APP_PROJECT}_internal` / DB derivation) | `spring` |
| `TENANT_ORG` | Organization slug (required in `delegated`/`isolated`; `acme` default in `test`) | `acme` |
| `APP_PORT` | Internal Spring Boot / Tomcat container port | `8080` |
| `APP_LOCAL_PORT` | Host loopback port (`127.0.0.1`) used **only** by `--profile test` | `8080` |
| `TENANT_NETWORK` | External tenant network name override | *(derived `stratum_${TENANT_ORG}_internal`)* |
| `STRATUM_OUTBOUND_NETWORK` | External optional outbound network | `stratum_outbound` |
| `APP_INTERNAL_NETWORK` | Private `internal: true` network override for `isolated` / `test` | *(derived `stratum_${APP_PROJECT}_internal`)* |
| `APP_TEST_NETWORK` | Loopback bridge override used only in `test` (`enable_icc=false`) | *(derived `stratum_${APP_PROJECT}_test_local`)* |
| `DB_CONNECTION` / `DB_HOST` / `DB_PORT` | Relational database contract (`stratum-database-nginx` or `postgres`) | `pgsql` / `stratum-database-nginx` / `5432` |
| `DB_NAME` / `DB_USER` / `DB_PASSWORD` | Scoped PostgreSQL catalog, role (`<org>_<project>`), and password | `acme_spring` / `acme_spring` / *(Required)* |
| `CACHE_HOST` / `CACHE_PORT` / `CACHE_USER` / `CACHE_PASSWORD` / `CACHE_PREFIX` | Valkey 8.1 prefix-ACL RESP contract | `valkey` / `6379` / `acme_spring` / *(Required)* / `acme_spring:` |
| `VALKEY_HEALTHCHECK_PASSWORD` | Separate `healthcheck`-only Valkey ACL password (`-@all +ping`) | *(Required in `isolated` / `test`)* |
| `SPRING_IMAGE` / `SPRING_VERSION` | Pinned Spring application image & tag | `stratum-spring` / `3.1.0` |
| `JAVA_IMAGE_TAG` / `MAVEN_IMAGE_TAG` | Pinned Temurin JRE & Maven builder tags | `21-jre-alpine` / `3.9-eclipse-temurin-21-alpine` |

---

## 6. Architecture, Design & License

- **Architect & Designer:** Sandra Gabriela Puerto Torres (SGPT) / Isora Cloud Group *(not the code creator)*
- **Code Generation & AI Engineering:** Google Antigravity AI · DeepSeek *(initial v1 code generation)*
- **License:** Apache License, Version 2.0 ([LICENSE](LICENSE)) — see [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) for upstream software notices.
