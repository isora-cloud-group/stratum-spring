# Step-by-Step Operations and Deployment Manual — Stratum-Spring
### Stratum Sovereign Architecture — Isolation-by-Design Tooling Suite

> **«Aislamiento por diseño, no por disciplina»** — *(“Isolation by design, not by discipline”)*
>
> *Stratum is a sovereign reference architecture and engineering toolkit designed to isolate multiple independent organizations or applications using Linux kernel network namespaces and `DOCKER-USER` netfilter rules. It is engineered to minimize reliance on operational discipline for isolation and does not constitute a guarantee of outcome.*

**Component:** Enterprise Application Workload (Java 21 LTS / Spring Boot 3.3+ — Tier 3)  
**Revision:** 3.0.0  
**License:** Apache License, Version 2.0 (Apache-2.0)  
**Author & Copyright:** Sandra Gabriela Puerto Torres (SGPT) / Isora Cloud Group  
**AI Engineering:** Google Antigravity AI · DeepSeek  
**Contact & Support:** `contact@isora.com.co` | [https://stratum.isora.com.co](https://stratum.isora.com.co)

---

## Table of Contents
1. [Introduction and Architectural Role](#1-introduction-and-architectural-role)
2. [Deployment Scenarios & Network Topology](#2-deployment-scenarios--network-topology)
3. [Prerequisites and System Requirements](#3-prerequisites-and-system-requirements)
4. [Step 1: Database Provisioning via Stratum-CLI](#4-step-1-database-provisioning-via-stratum-cli)
5. [Step 2: Environment Configuration (.env)](#5-step-2-environment-configuration-env)
6. [Step 3: Build and Deployment by Profile](#6-step-3-build-and-deployment-by-profile)
7. [Step 4: Layer 7 Route Registration](#7-step-4-layer-7-route-registration)
8. [Step 5: Health Verification with Spring Actuator](#8-step-5-health-verification-with-spring-actuator)
9. [JVM Memory Tuning & Read-Only RootFS](#9-jvm-memory-tuning--read-only-rootfs)
10. [Valkey Migration & Troubleshooting Guide](#10-valkey-migration--troubleshooting-guide)

---

## 1. Introduction and Architectural Role

`stratum-spring` implements the **Tier 3 Consumer Workload** pattern for **Java 21 LTS** and **Spring Boot 3.3+** applications. It enforces:
- **Explicit Compose Profiles:** Every service carries an explicit `profiles:` list (`multi-org`, `multi-org-dedicated`, `unique-org`, `unique-org-dedicated`, `standalone`).
- **Zero Public Ports:** Zero `0.0.0.0` or `::` bindings. Only `--profile standalone` binds `127.0.0.1:${APP_LOCAL_PORT:-8080}:8080`.
- **Hardened Immutable Execution:** Non-root user `spring:spring` (**UID/GID `1000`**), `read_only: true`, `/tmp` `tmpfs` (`exec` allowed for embedded Tomcat workdir), `cap_drop: [ALL]`, and `no-new-privileges:true`.
- **Valkey 8.1 ACL Integration:** Uses `valkey/valkey:8.1-alpine` (BSD-3-Clause) in dedicated/standalone scenarios while preserving nominative `SPRING_DATA_REDIS_*` RESP2/RESP3 property binding inside Spring Boot.

---

## 2. Deployment Scenarios & Network Topology

```mermaid
flowchart TD
    subgraph MULTI ["multi-org / multi-org-dedicated"]
        CF_M["Cloudflare Tunnel (stratum_egress)"]
        ING_M["stratum_${TENANT_ORG}_ingress (internal: true)"]
        NGINX_M["nginx-org-boundary (stratum-org)"]
        NET_M["stratum_${TENANT_ORG}_internal (internal: true)"]
        APP_M["app-multi-org / app-multi-org-dedicated (:8080)"]
    end

    subgraph UNIQUE ["unique-org / unique-org-dedicated"]
        CF_U["Cloudflare Tunnel (stratum_egress)"]
        NPM_U["Nginx Proxy Manager (gateway_internal)"]
        GK_U["stratum-apps-gatekeeper (stratum_dmz)"]
        APPS_U["stratum_applications (internal: true)"]
        APP_U["app-unique-org / app-unique-org-dedicated<br/>alias: app-${APP_PROJECT:-spring}:8080"]
    end

    CF_M --> ING_M --> NGINX_M --> NET_M --> APP_M
    CF_U --> NPM_U --> GK_U --> APPS_U --> APP_U
```

- **Shared Responsibility Notice:** In standard `multi-org` and `unique-org`, sibling applications share `stratum_${TENANT_ORG}_internal` or `stratum_applications`. Use `multi-org-dedicated` or `unique-org-dedicated` (with private `app_internal` `internal: true` for PostgreSQL 16 and Valkey 8.1 ACL) for workloads needing isolated persistence engines.

---

## 3. Prerequisites and System Requirements

1. **Multi-Org / Unique-Org Core Infrastructure:**
   - `multi-org*`: `stratum-core` (`dmz`, `database`) and `stratum-org` (`stratum_${TENANT_ORG}_internal`) active.
   - `unique-org*`: `stratum-core` (`dmz`, `database`, `gateway --profile unique-org` creating `stratum_applications`) active.
   - `standalone`: No external Stratum networks required (`app_internal` is created automatically).
2. **Recommended Host RAM:** At least 2 GB free RAM for in-container Maven compilation and JVM heap allocation.

---

## 4. Step 1: Database Provisioning via Stratum-CLI

For standard `multi-org` or `unique-org` using shared `stratum-core/database`, execute:

```bash
stratum db create <TENANT_ORG> <APP_PROJECT> --engine postgres
# Example:
stratum db create acme spring --engine postgres
```

`stratum-cli` provisions a least-privilege role and database named **`<TENANT_ORG>_<APP_PROJECT>`** (e.g., `acme_spring`) with `scram-sha-256` authentication and `PUBLIC` privileges revoked.

*(For `multi-org-dedicated`, `unique-org-dedicated`, or `standalone`, PostgreSQL 16 initializes `DB_NAME` / `DB_USER` automatically inside `app_internal`.)*

---

## 5. Step 2: Environment Configuration (.env)

```bash
cp .env.example .env && chmod 600 .env
```

Key variables following the uniform Tier 3 contract:

```ini
APP_PROJECT=spring
TENANT_ORG=acme
APP_PORT=8080
APP_LOCAL_PORT=8080
TZ=UTC

DB_CONNECTION=pgsql
DB_HOST=stratum-database-nginx
DB_PORT=5432
DB_NAME=acme_spring
DB_USER=acme_spring
DB_PASSWORD=change_me_db_password
DB_SSLMODE=prefer

CACHE_HOST=valkey
CACHE_PORT=6379
CACHE_PASSWORD=change_me_valkey_password
```

> **Note:** In standard `unique-org` without Valkey, `CACHE_PASSWORD=` may be left empty. In `multi-org-dedicated`, `unique-org-dedicated`, and `standalone`, `DB_HOST` and `CACHE_HOST` are overridden automatically in Compose to `postgres` and `valkey`.

---

## 6. Step 3: Build and Deployment by Profile

### Profile 1: `multi-org`
```bash
docker compose --profile multi-org up -d --build
```

### Profile 2: `multi-org-dedicated` (Private PostgreSQL 16 + Valkey 8.1 ACL)
```bash
docker compose --profile multi-org-dedicated up -d --build
```

### Profile 3: `unique-org`
```bash
docker compose --profile unique-org up -d --build
```

### Profile 4: `unique-org-dedicated` (Private PostgreSQL 16 + Valkey 8.1 ACL)
```bash
docker compose --profile unique-org-dedicated up -d --build
```

### Profile 5: `standalone` (Localhost Development on `127.0.0.1:8080`)
```bash
docker compose --profile standalone up -d --build
curl -fsS http://127.0.0.1:8080/actuator/health
```

### Optional: Outbound Internet Access (Web Container Only)
To enable filtered outbound HTTP/HTTPS (`80`/`443`) for a production profile via `stratum_outbound` (never attaches `postgres` or `valkey`):
```bash
docker compose -f docker-compose.yml -f docker-compose.outbound.yml --profile unique-org up -d
```

---

## 7. Step 4: Layer 7 Route Registration

- **Multi-Org (`stratum-org`):**
  ```bash
  stratum route add <TENANT_ORG> spring app-spring:8080 --domain api.example.com
  ```
- **Unique-Org (`stratum-core/gateway` NPM + `stratum-apps-gatekeeper`):**
  ```bash
  stratum route unique-org --project spring --port 8080 --domain api.example.com --check
  ```
  Configure the NPM Proxy Host to forward to `stratum-apps-gatekeeper:8080` with the generated headers (`X-Stratum-Upstream: app-spring`, `X-Stratum-Port: 8080`).

---

## 8. Step 5: Health Verification with Spring Actuator

Replace `<profile-svc>` with your active web service (`app-multi-org`, `app-multi-org-dedicated`, `app-unique-org`, `app-unique-org-dedicated`, or `app-standalone`):

```bash
docker compose --profile <profile> exec -T <profile-svc> curl -fsS http://127.0.0.1:8080/
docker compose --profile <profile> exec -T <profile-svc> curl -fsS http://127.0.0.1:8080/health
docker compose --profile <profile> exec -T <profile-svc> curl -fsS http://127.0.0.1:8080/ready
docker compose --profile <profile> exec -T <profile-svc> curl -fsS http://127.0.0.1:8080/actuator/health
docker compose --profile <profile> exec -T <profile-svc> curl -fsS http://127.0.0.1:8080/actuator/health/liveness
docker compose --profile <profile> exec -T <profile-svc> curl -fsS http://127.0.0.1:8080/actuator/health/readiness
```

---

## 9. JVM Memory Tuning & Read-Only RootFS

- `-XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0 -XX:+ExitOnOutOfMemoryError` scales heap sizing automatically inside cgroup v2 limits (`SPRING_MEM_LIMIT`, `SPRING_MEM_RESERVATION`).
- All runtime containers enforce `read_only: true`. Embedded Tomcat requires a writable `/tmp` work directory; Compose mounts `/tmp` as volatile `tmpfs` (`size=${SPRING_TMPFS_SIZE:-256m},mode=1777,nosuid,nodev,exec`).

---

## 10. Valkey Migration & Troubleshooting Guide

> [!WARNING]
> **Queue Drain Notice (Redis -> Valkey 8.1):** Because Valkey runs with `--save "" --appendonly no`, drain all in-flight asynchronous tasks and sessions cleanly before stopping a legacy Redis container and booting Valkey.

| Symptom | Probable Cause | Recommended Resolution |
|---|---|---|
| **`network ... declared as external, but could not be found`** | Upstream `stratum-org` or `stratum-core/gateway` not started, or wrong `--profile` used. | Match `--profile` to your topology (`multi-org*` vs `unique-org*` vs `standalone`). |
| **`CACHE_PASSWORD must be set when Valkey is enabled`** | Empty `CACHE_PASSWORD` in `*-dedicated` or `standalone`. | Set a strong `CACHE_PASSWORD` in `.env` (optional only in standard `unique-org`). |
| **`NOPERM` on `CONFIG` / `MODULE` / `DEBUG` / `SHUTDOWN`** | Expected security behavior of Valkey 8.1 `--aclfile` hardening. | Administrative commands are intentionally blocked in `/tmp/users.acl`. |
| **`OutOfMemoryError: Java heap space`** | Heap limit exceeded under load. | Increase `SPRING_MEM_LIMIT` in `.env` (e.g., `2048M`). |
