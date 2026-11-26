# Step-by-Step Operations and Deployment Manual — Stratum-Spring
### Stratum Sovereign Architecture — v3.1.0

> **«Aislamiento por diseño, no por disciplina»** — *(“Isolation by design, not by discipline”)*
>
> *Stratum is a sovereign reference architecture and engineering toolkit designed to isolate organizations or workloads using Linux kernel network namespaces and `DOCKER-USER` netfilter rules. It does not constitute a guarantee of outcome.*

**Component:** Enterprise Application Workload (Java 21 LTS / Spring Boot 3.3+ — Tier 3)  
**Revision:** 3.1.0  
**License:** Apache License, Version 2.0 (Apache-2.0)  
**Architect & Designer:** Sandra Gabriela Puerto Torres (SGPT) / Isora Cloud Group *(not the code creator)*  
**Code Generation & AI Engineering:** Google Antigravity AI · DeepSeek *(initial v1 code generation)*  
**Contact & Support:** `contact@isora.com.co` | [https://stratum.isora.com.co](https://stratum.isora.com.co)

---

## Table of Contents
1. [Introduction and Architectural Role](#1-introduction-and-architectural-role)
2. [Deployment Modes & Network Topology](#2-deployment-modes--network-topology)
3. [Prerequisites and System Requirements](#3-prerequisites-and-system-requirements)
4. [Step 1: Database & Valkey ACL Provisioning (`delegated`)](#4-step-1-database--valkey-acl-provisioning-delegated)
5. [Step 2: Environment Configuration (`.env`)](#5-step-2-environment-configuration-env)
6. [Step 3: Build and Deployment by Mode](#6-step-3-build-and-deployment-by-mode)
7. [Step 4: Layer 7 Route Registration](#7-step-4-layer-7-route-registration)
8. [Step 5: Health Verification with Spring Actuator](#8-step-5-health-verification-with-spring-actuator)
9. [JVM Memory Tuning & Read-Only RootFS](#9-jvm-memory-tuning--read-only-rootfs)
10. [Valkey Migration & Troubleshooting Guide](#10-valkey-migration--troubleshooting-guide)

---

## 1. Introduction and Architectural Role

Even when hosting a single organization, `stratum-org` is the universal organization unit. `stratum-spring` implements the **Tier 3 Consumer Workload** pattern for **Java 21 LTS** and **Spring Boot 3.3+** under **three exclusive modes**:
- **`delegated`:** Connects exclusively to `tenant_network` (`stratum_${TENANT_ORG}_internal`), consuming central PostgreSQL via `stratum-database-nginx:5432` and Org Valkey via `<org>_<app>` prefix ACLs.
- **`isolated`:** Attaches web container to `tenant_network` + private `app_internal` (`internal: true`) hosting dedicated PostgreSQL 16 and Valkey 8.1 ACLs.
- **`test`:** Local dev/CI mode attaching `app-test` to `app_internal` + `test_local` (`127.0.0.1:${APP_LOCAL_PORT:-8080}:8080`).

---

## 2. Deployment Modes & Network Topology

```mermaid
flowchart TD
    CF["Cloudflare Tunnel (stratum-org/tunnel)"]
    ING["Bay: stratum_${TENANT_ORG}_ingress (/28 pool, internal: true)"]
    NPM["Central NPM (stratum-core/gateway @ stratum_dmz)"]
    NGINX["nginx-org-boundary (stratum-org)"]
    NET["tenant_network: stratum_${TENANT_ORG}_internal (internal: true)"]
    APP_DEL["app-delegated (:8080)"]
    APP_ISO["app-isolated (:8080)"]
    PRIV["app_internal: postgres + valkey (internal: true)"]

    CF --> ING --> NPM --> NGINX --> NET
    NET --> APP_DEL
    NET --> APP_ISO
    APP_ISO --> PRIV
```

- **Shared Responsibility:** In `delegated`, peer applications of the same organization share `stratum_${TENANT_ORG}_internal`. Use `--profile isolated` when dedicated persistence engines per workload are required.

---

## 3. Prerequisites and System Requirements

1. **`delegated` / `isolated`:** `stratum-core` (`dmz`, `database`, `gateway`) and `stratum-org` (`stratum-org` + `tunnel/`) active.
2. **`test`:** No external Stratum networks required (`app_internal` + `test_local` created automatically).
3. **Recommended Host RAM:** At least 2 GB free RAM for in-container Maven compilation and JVM heap allocation.

---

## 4. Step 1: Database & Valkey ACL Provisioning (`delegated`)

```bash
stratum db create acme spring --engine postgres
stratum db create acme spring --engine valkey
```
*(Skip for `isolated` and `test`, where private PostgreSQL 16 and Valkey 8.1 ACLs initialize automatically inside `app_internal`.)*

---

## 5. Step 2: Environment Configuration (`.env`)

```bash
cp .env.example .env && chmod 600 .env
```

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
CACHE_USER=acme_spring
CACHE_PASSWORD=change_me_valkey_password
CACHE_PREFIX=acme_spring:
VALKEY_HEALTHCHECK_PASSWORD=change_me_valkey_healthcheck_password
```

---

## 6. Step 3: Build and Deployment by Mode

```bash
# Mode 1: Delegated
docker compose --profile delegated up -d --build

# Mode 2: Isolated (Private PostgreSQL 16 + Valkey 8.1 ACL)
docker compose --profile isolated up -d --build

# Mode 3: Test (Localhost / CI on 127.0.0.1:8080)
docker compose --profile test up -d --build
curl -fsS http://127.0.0.1:8080/actuator/health
```

### Optional: Web-Only Outbound Internet Access (`delegated` / `isolated` only)
```bash
docker compose -f docker-compose.yml -f docker-compose.outbound.yml --profile delegated up -d
```

---

## 7. Step 4: Layer 7 Route Registration

```bash
stratum route add acme spring --domain api.example.com --target app-spring:8080
```

---

## 8. Step 5: Health Verification with Spring Actuator

Replace `<app-svc>` with `app-delegated`, `app-isolated`, or `app-test`:
```bash
docker compose --profile <mode> exec -T <app-svc> curl -fsS http://127.0.0.1:8080/
docker compose --profile <mode> exec -T <app-svc> curl -fsS http://127.0.0.1:8080/health
docker compose --profile <mode> exec -T <app-svc> curl -fsS http://127.0.0.1:8080/ready
docker compose --profile <mode> exec -T <app-svc> curl -fsS http://127.0.0.1:8080/actuator/health
```

---

## 9. JVM Memory Tuning & Read-Only RootFS

- `-XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0 -XX:+ExitOnOutOfMemoryError` scales heap sizing automatically inside cgroup v2 limits (`SPRING_MEM_LIMIT`, `SPRING_MEM_RESERVATION`).
- All runtime containers enforce `read_only: true`. Embedded Tomcat uses volatile `/tmp` `tmpfs` (`exec` permitted cleanly only for workdir).

---

## 10. Valkey Migration & Troubleshooting Guide

> [!WARNING]
> **Queue Drain Notice (Redis -> Valkey 8.1):** Because Valkey runs with `--save "" --appendonly no`, drain all in-flight asynchronous tasks and sessions cleanly before switching from legacy Redis to Valkey 8.1.

| Symptom | Probable Cause | Recommended Resolution |
|---|---|---|
| **`network ... declared as external, but could not be found`** | Upstream `stratum-org` not started, or wrong `--profile` used. | Match `--profile` to `delegated` / `isolated`, or use `--profile test`. |
| **`NOPERM` on `CONFIG` / `KEYS` / `MODULE`** | Expected security behavior of Valkey 8.1 `--aclfile` hardening. | Administrative commands and cross-prefix keys remain blocked. |
| **`OutOfMemoryError: Java heap space`** | Heap limit exceeded under load. | Increase `SPRING_MEM_LIMIT` in `.env` (e.g., `2048M`). |
