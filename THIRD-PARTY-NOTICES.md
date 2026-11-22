# Third-Party Notices & Upstream Licenses — Stratum-Spring

> **Informational Notice — Not Legal Advice:**  
> `stratum-spring` (the Java 21 LTS / Spring Boot application wrapper, Compose orchestration, Dockerfile, and documentation created by **Sandra Gabriela Puerto Torres (SGPT)** / **Isora Cloud Group**) is distributed under the **Apache License, Version 2.0 (Apache-2.0)**. When building or deploying `stratum-spring`, operators pull and execute upstream third-party software images and dependencies from their respective distributors under each project's own license terms.  
>  
> This inventory summarizes declared upstream licenses for planning and transparency **without offering legal opinions**. Before redistributing modified container images or offering hosted commercial managed services, review flagged items with qualified intellectual property counsel.

---

## 1. Container Images Orchestrated Directly by `stratum-spring`

| Image / Project | Role in `stratum-spring` | Upstream License | Managed Commercial / Redistribution Notes |
| :--- | :--- | :--- | :--- |
| **`eclipse-temurin:21-jre-alpine`** | Hardened runtime stage (`Dockerfile` Stage 2) | **GPLv2 with Classpath Exception** | The Classpath Exception allows running Apache-2.0 / proprietary JVM applications on Temurin; review GPL source-offer obligations if redistributing the JRE base image directly. |
| **`maven:3.9-eclipse-temurin-21-alpine`** | Build-time stage (`Dockerfile` Stage 1 only) | **Apache-2.0** + Temurin JDK | Used exclusively at build time; not included in the final runtime container image. |
| **`postgres:16-alpine`** | Dedicated PostgreSQL 16 engine (`*-dedicated` & `standalone` profiles) | **PostgreSQL License** (Permissive, MIT/BSD-style) | Permissive OSI license. Retain upstream copyright notice. |
| **`valkey/valkey:8.1-alpine`** | Dedicated Valkey 8.1 ACL cache (`*-dedicated` & `standalone` profiles) | **BSD-3-Clause** (Linux Foundation) | Permissive OSI license. Replaces source-available Redis >= 7.4 (RSALv2/SSPLv1/AGPLv3). Retain upstream copyright and BSD-3-Clause notices. |
| **`alpine` base / `tini` / `curl`** | Runtime Alpine Linux userland, PID 1 init, healthcheck CLI | **MIT** / **curl license** *(BusyBox/musl utilities include GPLv2/LGPL/MIT)* | Review standard Alpine/GPL redistribution terms if distributing custom binary images. |

---

## 2. Java / Maven Runtime Dependencies (`pom.xml`)

| Artifact | Purpose | Upstream License |
| :--- | :--- | :--- |
| `org.springframework.boot:spring-boot-starter-web` | Spring MVC & embedded Tomcat runtime | **Apache-2.0** |
| `org.springframework.boot:spring-boot-starter-actuator` | Health, liveness, and readiness probes | **Apache-2.0** |
| `org.springframework.boot:spring-boot-starter-data-redis` | Optional RESP2/RESP3 client (Lettuce) connecting to Valkey | **Apache-2.0** |
| `org.postgresql:postgresql` | Optional PostgreSQL JDBC driver | **BSD-2-Clause** |

---

## 3. Nominative Trademark Fair Use Notice

All references to third-party trademarks (including **Redis®**, which is cited strictly in a nominative, descriptive sense when documenting Spring Boot property keys such as `SPRING_DATA_REDIS_*`, `spring-boot-starter-data-redis`, historical architecture ADRs, migration queue-drain notices, or the `redis` compatibility alias in `app_internal` for **RESP2/RESP3** wire-protocol clients connecting to **Valkey**) remain the exclusive property of their respective trademark owners and do not imply endorsement, sponsorship, or affiliation.
