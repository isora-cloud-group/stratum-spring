# Stratum-Spring · Enterprise Workload Architecture
*(Java 21 LTS · Spring Boot 3.3+)*

> *"Isolation by design, not by discipline."*
>
> 📖 **[Step-by-Step Operations and Deployment Manual](docs/MANUAL_DE_USO.md)**

[![Platform](https://img.shields.io/badge/Platform-Stratum%20Core%20v2.0-4f46e5?style=for-the-badge&logo=docker&logoColor=white)](#1-overview)
[![Author](https://img.shields.io/badge/Author-Sandra%20Puerto%20%7C%20Isora-f59e0b?style=for-the-badge&logo=linkedin&logoColor=white)](https://stratum.isora.com.co)
[![Java](https://img.shields.io/badge/Java-21%20LTS-ED8B00?style=for-the-badge&logo=openjdk&logoColor=white)](https://adoptium.net/)
[![Spring](https://img.shields.io/badge/Spring%20Boot-3.3+-6DB33F?style=for-the-badge&logo=springboot&logoColor=white)](https://spring.io/projects/spring-boot)
[![Security](https://img.shields.io/badge/Security-Cap--Drop%20%7C%20No--New--Privileges-emerald?style=for-the-badge)](SECURITY.md)
[![License](https://img.shields.io/badge/License-Apache--2.0-blue.svg?style=for-the-badge)](LICENSE)

**Product Suite:** Stratum Sovereign Multi-Tenant Architecture  
**Repository:** `stratum-spring`  
**Component:** `consumer-workload`  
**Pattern:** Stratum Sovereign Consumer (Tier 3)  
**Revision:** 2.0.0  
**Status:** Production  

---

## 1. Overview

`stratum-spring` delivers an enterprise-grade, code-agnostic container runtime for **Java 21 LTS** and **Spring Boot 3.3+** microservices engineered to operate as a **pure Tier 3 Consumer Workload** inside the **Stratum Sovereign Multi-Tenant Architecture**.

It implements strict cgroup v2 container memory awareness (`-XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0`), non-root user execution (`spring`, UID 1000), volatile in-memory scratch disk (`tmpfs`), process supervision via Tini, dual-mode persistence (Production L4 Proxy and Local Standalone), and zero exposed host ports.

---

## 2. System Architecture

### 2.1. Production Mode (Stratum Sovereign Island)

In production, all external traffic is intercepted by the **Stratum Edge Router (DMZ)**, dispatched across the Layer 7 organization boundary router (`stratum-org`), and forwarded into the tenant's isolated network (`stratum_<tenant>_internal`). Relational persistence connects to PostgreSQL through the split-horizon Layer 4 proxy (`stratum-database-nginx:5432`), and in-memory operations consume dedicated sovereign Redis.

```mermaid
flowchart TD
    subgraph DMZ ["Perimeter Layer (DMZ)"]
        R_EXT["Edge Router (DMZ Boundary)"]
    end

    subgraph ORG ["Private Tenant Island (stratum_tenant_internal)"]
        R_ORG["Organization L7 Router (stratum-org)"]
        APP["Spring Boot App (Java 21 LTS)<br/>stratum-app-tenant-spring:8080"]
        REDIS["Sovereign Redis 7<br/>redis:6379"]
    end

    subgraph CORE ["Core Persistence Layer (Core Persistence)"]
        DB_PROXY["Split-Horizon L4 Proxy<br/>stratum-database-nginx:5432"]
        PG["PostgreSQL 16 Cluster"]
    end

    R_EXT -->|"HTTPS (SNI Passthrough)"| R_ORG
    R_ORG -->|"Internal HTTP (Proxy Pass)"| APP
    APP <-->|"Cache / Sessions / Events"| REDIS
    APP -->|"Secure JDBC Connection"| DB_PROXY
    DB_PROXY -->|"TCP L4 Stream Tunnel"| PG
```

---

### 2.2. Standalone Mode (Local Development & Staging)

For autonomous staging, developer machines, or CI/CD testing without the full Stratum Core infrastructure, `--profile standalone` provisions dedicated local PostgreSQL 16 and Redis 7 containers inside the tenant network.

```mermaid
flowchart LR
    subgraph STANDALONE ["Standalone Autonomous Mode (--profile standalone)"]
        CLIENT["Developer / QA Client"]
        APP_LOCAL["Spring Boot App Server<br/>(:8080)"]
        PG_LOCAL["Local PostgreSQL 16<br/>(Alias: stratum-database-nginx)"]
        REDIS_LOCAL["Local Redis 7<br/>(Alias: redis)"]
    end

    CLIENT -->|"HTTP / Test Traffic"| APP_LOCAL
    APP_LOCAL <-->|"Cache & Sessions"| REDIS_LOCAL
    APP_LOCAL -->|"Transactional JDBC"| PG_LOCAL
```

---

### 2.3. Request Lifecycle & Health Probes

```mermaid
sequenceDiagram
    autonumber
    participant Client as L7 Ingress Client
    participant Spring as Spring Boot App
    participant Actuator as Spring Actuator
    participant Redis as Redis 7
    participant DB as PostgreSQL 16

    Client->>Spring: GET /actuator/health
    Spring->>Actuator: Run component readiness probes
    Actuator->>Redis: PING connectivity check
    Redis-->>Actuator: PONG
    Actuator->>DB: JDBC connection validation
    DB-->>Actuator: Connection established
    Actuator-->>Spring: Health status UP (HTTP 200)
    Spring-->>Client: {"status": "UP"}
```

---

## 3. Architectural Invariants

* **Pure Consumer Workload:** Never publishes reverse proxy entrypoints. Ingress is mediated exclusively by `stratum-org`.
* **Zero Host Ports:** No host port bindings (`ports:` is commented out). All communication occurs over overlay networks.
* **Network Confinement:** Attached strictly to `stratum_${TENANT_ORG}_internal` (`external: true`). Zero access to `stratum_dmz`.
* **Container Hardening:** Runs as unprivileged user `spring:spring` (UID/GID 1000), `cap_drop: [ALL]`, and `no-new-privileges: true`.
* **JVM Memory Adaptation:** Configured with `-XX:+UseContainerSupport` and `-XX:MaxRAMPercentage=75.0` to automatically calibrate the Java heap to cgroups limits.
* **Signal Forwarding:** Uses `/sbin/tini` as PID 1 to ensure graceful shutdown and context cleanup upon receiving `SIGTERM`.
* **Scratch Disk in Memory:** Volatile `/tmp` filesystem mounted as `tmpfs` to avoid I/O bottlenecks and enforce disk hygiene.

---

## 4. Quick Start

### 4.1. Production Deployment

```bash
# 1. Provision relational database via Stratum-CLI
stratum db create acme spring-app --engine postgres

# 2. Configure environment file
cp .env.example .env
nano .env

# 3. Build and launch workload
docker compose up -d --build

# 4. Expose route through organization router
stratum route add acme spring-app stratum-app-acme-spring:8080 --domain api.example.com
```

### 4.2. Standalone Development Mode

```bash
# 1. Prepare environment
cp .env.example .env

# 2. Create isolated network (if running outside Stratum Core)
docker network create stratum_tenant-slug_internal

# 3. Boot with standalone profile (includes local Postgres 16 & Redis 7)
docker compose --profile standalone up -d --build

# 4. Verify readiness
curl -i http://127.0.0.1:8080/actuator/health
```

---

## 5. Configuration Reference (`.env`)

| Variable | Description | Default Value |
|:---|:---|:---|
| `TENANT_ORG` | Unique organization slug identifier | `tenant-slug` *(Required)* |
| `TZ` | System timezone | `UTC` |
| `JAVA_IMAGE_TAG` | Eclipse Temurin JRE base image tag | `21-jre-alpine` |
| `MAVEN_IMAGE_TAG` | Maven builder image tag | `3.9-eclipse-temurin-21-alpine` |
| `SPRING_MEM_LIMIT` | Container maximum memory ceiling | `1536M` |
| `SPRING_MEM_RESERVATION` | Guaranteed memory reservation | `512M` |
| `SPRING_CPU_LIMIT` | CPU core allocation limit | `2.0` |
| `SPRING_PIDS_LIMIT` | Maximum thread and process limit | `300` |
| `SPRING_TMPFS_SIZE` | In-memory scratch disk quota (`/tmp`) | `256m` |
| `DB_HOST` | Database proxy host | `stratum-database-nginx` |
| `DB_PORT` | PostgreSQL database port | `5432` |
| `DB_DATABASE` | Tenant database catalog name | `${TENANT_ORG}_db` |
| `DB_PASSWORD` | PostgreSQL connection password | *(Required)* |
| `REDIS_HOST` | In-memory engine host | `redis` |
| `REDIS_PASSWORD` | Sovereign Redis password | *(Required)* |

---

## 6. License & Authorship

- **Author & Copyright:** Sandra Gabriela Puerto Torres / Isora Cloud Group
- **License:** Apache License, Version 2.0 ([LICENSE](LICENSE))
