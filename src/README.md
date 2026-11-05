# Stratum-Spring · Application Source Code & Artifacts

This directory (`src/`) hosts the source code structure for enterprise **Java 21 LTS** applications built on **Spring Boot 3.3+**, engineered to run as a **Tier 3 Consumer Workload** within the Stratum Sovereign Multi-Tenant Architecture.

---

## 1. Directory Structure

```text
stratum-spring/
├── pom.xml                                   # Maven dependency and build configuration
├── Dockerfile                                # Multi-stage hardened builder & runner (Temurin 21 JRE)
├── docker-compose.yml                        # Stratum orchestration (Production & Standalone)
├── .env.example                              # Environment configuration template
└── src/
    ├── main/
    │   ├── java/com/isora/stratum/
    │   │   ├── StratumSpringApplication.java # Spring Boot entrypoint
    │   │   └── controller/
    │   │       └── RootController.java       # Diagnostic probe endpoints (/, /health, /ready)
    │   └── resources/
    │       └── application.yml               # Actuator exposure and structured logging
    └── test/
        └── java/com/isora/stratum/
            └── StratumSpringApplicationTests.java # Unit and HTTP mock integration tests
```

---

## 2. Compilation and Packaging Modes

### Mode 1: Automated In-Container Build (Multi-Stage Build)
The `Dockerfile` includes a `builder` stage based on `maven:3.9-eclipse-temurin-21-alpine`. Executing:
```bash
docker compose up -d --build
```
automatically downloads dependencies, compiles Java classes, packages the executable JAR, and copies only the final artifact to the hardened Eclipse Temurin JRE Alpine runtime stage (`runner`).

### Mode 2: Pre-Built JAR Deployment in CI/CD
If your continuous integration pipeline (GitHub Actions, GitLab CI, Jenkins) builds the executable JAR beforehand:
1. Place the compiled binary in `target/app.jar` or in the workspace root directory.
2. The container will automatically detect the `.jar` file and execute it directly without recompiling on the host.

---

## 3. Integrated Diagnostic Probes

| Route | Method | Description |
|:---|:---:|:---|
| `/` | `GET` | Service status, revision, uptime, and JVM metadata. |
| `/health` | `GET` | High-frequency container health probe. |
| `/ready` | `GET` | Readiness probe for Layer 7 router traffic dispatch. |
| `/actuator/health` | `GET` | Detailed Spring Boot Actuator probe with component statuses. |
| `/actuator/info` | `GET` | Application metadata and build properties. |
