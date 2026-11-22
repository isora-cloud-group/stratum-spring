# Stratum-Spring · Application Source Code & Artifacts

This directory (`src/`) hosts the source code structure for enterprise **Java 21 LTS** applications built on **Spring Boot 3.3+**, engineered to run as a **Tier 3 Consumer Workload** within the Stratum Sovereign Architecture.

---

## 1. Directory Structure

```text
stratum-spring/
├── pom.xml                                   # Maven dependency and build configuration (v3.0.0)
├── Dockerfile                                # Multi-stage hardened builder & runner (Temurin 21 JRE, UID 1000)
├── docker-compose.yml                        # 5 explicit scenario profiles (multi-org*, unique-org*, standalone)
├── docker-compose.outbound.yml               # Optional web-only outbound override (disabled by default)
├── .env.example                              # Uniform Tier 3 environment configuration template
└── src/
    ├── main/
    │   ├── java/com/isora/stratum/
    │   │   ├── StratumSpringApplication.java # Spring Boot entrypoint
    │   │   └── controller/
    │   │       └── RootController.java       # Diagnostic probe endpoints (/, /health, /ready)
    │   └── resources/
    │       └── application.yml               # CACHE_* -> Valkey RESP mapping & minimal Actuator exposure
    └── test/
        └── java/com/isora/stratum/
            └── StratumSpringApplicationTests.java # Unit and HTTP MockMvc integration tests
```

---

## 2. Compilation and Packaging Modes

### Mode 1: Automated In-Container Build (Multi-Stage Build)
The `Dockerfile` includes a `builder` stage based on `maven:3.9-eclipse-temurin-21-alpine`. Executing:
```bash
docker compose --profile standalone up -d --build
```
downloads Maven dependencies, compiles Java classes, packages the executable JAR, and copies only the final artifact into the hardened Eclipse Temurin JRE Alpine runtime stage (`runner`, running as `spring:spring` UID/GID `1000`).

### Mode 2: Pre-Built JAR Deployment in CI/CD
If your continuous integration pipeline builds the executable JAR beforehand:
1. Place the compiled binary in `target/app.jar` or in the workspace root directory.
2. The container detects the `.jar` file and copies it directly into `/app/app.jar`.

---

## 3. Integrated Diagnostic Probes

| Route | Method | Description |
|:---|:---:|:---|
| `/` | `GET` | Service status, `3.0.0` revision, project/tenant metadata, Valkey RESP readiness, and uptime. |
| `/health` | `GET` | High-frequency container health probe. |
| `/ready` | `GET` | Readiness probe for boundary router traffic dispatch. |
| `/actuator/health` | `GET` | Spring Boot Actuator health probe (`show-details: never`, liveness & readiness enabled). |
