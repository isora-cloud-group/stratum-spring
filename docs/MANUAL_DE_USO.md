# Step-by-Step Operations and Deployment Manual — Stratum-Spring
### Stratum Sovereign Multi-Tenant Architecture — Isolation-by-Design Tooling Suite

> **"Isolation by design, not by discipline."**
>
> *Stratum is a sovereign reference architecture and engineering toolkit designed to operate multiple independent organizations (tenants) on a single physical or virtual infrastructure, providing topological isolation across network namespaces and an unattended CLI-driven control plane. It is engineered to minimize reliance on operational discipline for tenant isolation, and does not constitute a guarantee of outcome.*

**Component:** Enterprise Application Workload (Java 21 LTS / Spring Boot 3.3+ — Tier 3)  
**Revision:** 2.0.0  
**License:** Apache License, Version 2.0 (Apache-2.0)  
**Copyright:** Sandra Gabriela Puerto Torres / Isora Cloud Group  
**Contact & Support:** `contact@isora.com.co` | [https://stratum.isora.com.co](https://stratum.isora.com.co)

---

## 📋 Table of Contents
1. [Introduction and Architectural Role](#1-introduction-and-architectural-role)
2. [Network Architecture and Request Lifecycle](#2-network-architecture-and-request-lifecycle)
3. [Prerequisites and System Requirements](#3-prerequisites-and-system-requirements)
4. [Step 1: Database Provisioning via Stratum-CLI](#4-step-1-database-provisioning-via-stratum-cli)
5. [Step 2: Environment Configuration (.env)](#5-step-2-environment-configuration-env)
6. [Step 3: Build and Deployment](#6-step-3-build-and-deployment)
   - [Mode A: Production Island Integration](#mode-a-production-island-integration-recommended)
   - [Mode B: Standalone Autonomous Testing](#mode-b-standalone-autonomous-testing---profile-standalone)
7. [Step 4: Layer 7 Route Registration](#7-step-4-layer-7-route-registration)
8. [Step 5: Health Verification with Spring Actuator](#8-step-5-health-verification-with-spring-actuator)
9. [JVM Memory Tuning in Containers](#9-jvm-memory-tuning-in-containers)
10. [Troubleshooting Guide](#10-troubleshooting-guide)

---

## 1. Introduction and Architectural Role

`stratum-spring` implements the **Tier 3 Consumer Workload** pattern optimized for corporate applications built on Java 21 LTS and Spring Boot 3.3+. The workload exposes zero host ports, delegates public ingress mediation entirely to the organization boundary router (`stratum-org`), and consumes PostgreSQL 16 through the Split-Horizon Layer 4 persistence proxy (`stratum-database-nginx:5432`).

---

## 2. Network Architecture and Request Lifecycle

```mermaid
flowchart TD
    subgraph DMZ ["Perimeter Layer (DMZ)"]
        EDGE["Stratum Edge Router<br/>(Traefik / Nginx Ingress)"]
    end

    subgraph ISLAND ["Private Tenant Island (stratum_tenant_internal)"]
        ROUTER["Organization L7 Router<br/>(stratum-org)"]
        SPRING["Spring Boot Workload (Java 21)<br/>stratum-app-tenant-spring:8080"]
        REDIS["Sovereign Redis 7<br/>redis:6379"]
    end

    subgraph PERSISTENCE ["Core Persistence Layer (Split-Horizon)"]
        PROXY["Split-Horizon L4 Proxy<br/>stratum-database-nginx:5432"]
        PG["PostgreSQL 16 Cluster"]
    end

    EDGE -->|"HTTPS / SNI"| ROUTER
    ROUTER -->|"Internal HTTP (:8080)"| SPRING
    SPRING <-->|"Cache / Sessions / Events"| REDIS
    SPRING -->|"Secure JDBC Connection"| PROXY
    PROXY -->|"TCP L4 Stream Tunnel"| PG
```

---

## 3. Prerequisites and System Requirements

1. **Stratum-Core Running:** Active PostgreSQL cluster in the data layer.
2. **Organization Island Network:** Private network `stratum_${TENANT_ORG}_internal` provisioned (`external: true`).
3. **Recommended Memory:** At least 2 GB of available host RAM for in-container compilation and Java heap allocation.

---

## 4. Step 1: Database Provisioning via Stratum-CLI

Execute on the control node:

```bash
stratum db create <TENANT_ORG> spring-app --engine postgres
```

The CLI will generate secure credentials and create the catalog `<TENANT_ORG>_db` along with the user `<TENANT_ORG>_user`.

---

## 5. Step 2: Environment Configuration (.env)

Create your configuration file from the template:

```bash
cp .env.example .env
nano .env
```

Essential configuration variables:
```ini
TENANT_ORG=acme
TZ=UTC
DB_HOST=stratum-database-nginx
DB_PORT=5432
DB_DATABASE=acme_db
DB_USERNAME=acme_user
DB_PASSWORD=generated_secure_password
REDIS_HOST=redis
REDIS_PORT=6379
REDIS_PASSWORD=generated_sovereign_redis_password
SPRING_MEM_LIMIT=1536M
SPRING_MEM_RESERVATION=512M
```

---

## 6. Step 3: Build and Deployment

### Mode A: Production Island Integration (Recommended)
In production, the multi-stage Dockerfile compiles source code via Maven in the `builder` stage and transfers the resulting `.jar` into the hardened Eclipse Temurin 21 JRE Alpine runner:

```bash
docker compose up -d --build
```

### Mode B: Standalone Autonomous Testing (`--profile standalone`)
To run and test the service locally or in standalone CI/CD without the Stratum-Core infrastructure:

```bash
# 1. Create isolated tenant network
docker network create stratum_acme_internal

# 2. Boot autonomous cluster (App + local Postgres 16 + local Redis 7)
docker compose --profile standalone up -d --build
```

---

## 7. Step 4: Layer 7 Route Registration

Register the application route with the organization perimeter router:

```bash
stratum route add <TENANT_ORG> spring-app stratum-app-<TENANT_ORG>-spring:8080 --domain api.example.com
```

---

## 8. Step 5: Health Verification with Spring Actuator

The application exposes real-time diagnostic and readiness endpoints:

```bash
# Quick health probe
docker compose exec app curl -s http://127.0.0.1:8080/health

# Detailed Spring Boot Actuator probe
docker compose exec app curl -s http://127.0.0.1:8080/actuator/health

# Kubernetes / Gateway readiness probe
docker compose exec app curl -s http://127.0.0.1:8080/ready
```

---

## 9. JVM Memory Tuning in Containers

The container runtime is equipped with modern JVM ergonomics to strictly respect container resource boundaries:
* `-XX:+UseContainerSupport`: Automatically detects cgroup v1 and cgroup v2 memory limits.
* `-XX:MaxRAMPercentage=75.0`: Dynamically assigns up to 75% of the container memory limit to the Java Heap.
* Adjust limits in `.env` according to server specifications:
  ```ini
  SPRING_MEM_LIMIT=2048M
  SPRING_MEM_RESERVATION=768M
  ```

---

## 10. Troubleshooting Guide

| Symptom | Probable Cause | Recommended Resolution |
|:---|:---|:---|
| **`OutOfMemoryError: Java heap space`** | Java heap ceiling reached. | Increase `SPRING_MEM_LIMIT` in `.env` (e.g. `2048M` or `3072M`). |
| **`Connection refused: stratum-database-nginx:5432`** | Database proxy unreachable or DNS missing. | In production, verify `stratum-core` is active. In standalone, ensure `--profile standalone` was invoked. |
| **`WRONGPASS invalid username-password pair`** | Redis credential mismatch. | Verify `REDIS_PASSWORD` in `.env` matches between services. |
| **`Container health status: unhealthy`** | Application failed to bind within `start_period`. | Inspect logs using `docker compose logs app` to diagnose startup exceptions or slow migrations. |
