# Manual de Operación y Despliegue Paso a Paso — Stratum-Spring
### Stratum Sovereign Multi-Tenant Architecture — Isolation-by-Design Tooling Suite

> **«Aislamiento por diseño, no por disciplina»**  
> *(“Isolation by design, not by discipline”)*
>
> *Stratum es una arquitectura de referencia y un conjunto de herramientas para operar múltiples organizaciones (inquilinos) sobre una misma infraestructura, con aislamiento de red por organización y un plano de control administrativo en línea de comandos. Está diseñada para reducir la dependencia de la disciplina operativa en el aislamiento entre inquilinos, y no constituye garantía de resultado.*

**Componente:** Carga de Trabajo de Aplicación Empresarial (Java 21 LTS / Spring Boot 3.3+ — Tier 3)  
**Revisión:** 2.0.0  
**Licencia:** Apache License, Version 2.0 (Apache-2.0)  
**Titularidad:** Sandra Gabriela Puerto Torres / Isora Cloud Group  
**Contacto y Soporte:** `contact@isora.com.co` | [https://stratum.isora.com.co](https://stratum.isora.com.co)

---

## 📋 Tabla de Contenidos
1. [Introducción y Rol en la Arquitectura](#1-introducción-y-rol-en-la-arquitectura)
2. [Diagrama de Arquitectura de Red y Flujo de Peticiones](#2-diagrama-de-arquitectura-de-red-y-flujo-de-peticiones)
3. [Requisitos Previos Indispensables](#3-requisitos-previos-indispensables)
4. [Paso 1: Aprovisionar Base de Datos con Stratum-CLI](#4-paso-1-aprovisionar-base-de-datos-con-stratum-cli)
5. [Paso 2: Configuración del Archivo .env](#5-paso-2-configuración-del-archivo-env)
6. [Paso 3: Construcción y Despliegue](#6-paso-3-construcción-y-despliegue)
   - [Modo A: Producción Soberana en Stratum](#modo-a-producción-soberana-en-stratum-recomendado)
   - [Modo B: Pruebas Locales Autónomas (Standalone)](#modo-b-pruebas-locales-autónomas---profile-standalone)
7. [Paso 4: Publicación de la Ruta L7 en la Isla Organizacional](#7-paso-4-publicación-de-la-ruta-l7-en-la-isla-organizacional)
8. [Paso 5: Verificación de Salud con Spring Actuator](#8-paso-5-verificación-de-salud-con-spring-actuator)
9. [Ajuste de Memoria de la JVM (RAM Tuning)](#9-ajuste-de-memoria-de-la-jvm-ram-tuning)
10. [Resolución de Problemas Frecuentes (Troubleshooting)](#10-resolución-de-problemas-frecuentes-troubleshooting)

---

## 1. Introducción y Rol en la Arquitectura

`stratum-spring` implementa el patrón de **Carga de Trabajo Consumidora (Tier 3)** optimizada para aplicaciones corporativas en Java 21 y Spring Boot 3.3+. La carga de trabajo no publica puertos físicos en el host, delega el enrutamiento público al router de la organización (`stratum-org`), y consume la base de datos relacional PostgreSQL 16 a través del proxy Split-Horizon (`stratum-database-nginx:5432`).

---

## 2. Diagrama de Arquitectura de Red y Flujo de Peticiones

```mermaid
flowchart TD
    subgraph DMZ ["Perímetro Externo (DMZ)"]
        EDGE["Stratum Edge Router<br/>(Traefik / Nginx)"]
    end

    subgraph ISLAND ["Isla Organizacional Privada (stratum_tenant_internal)"]
        ROUTER["Router L7 Organizacional<br/>(stratum-org)"]
        SPRING["Spring Boot Workload (Java 21)<br/>stratum-app-tenant-spring:8080"]
        REDIS["Redis Soberano 7<br/>redis:6379"]
    end

    subgraph PERSISTENCE ["Capa de Persistencia Core (Split-Horizon)"]
        PROXY["Proxy L4 Split-Horizon<br/>stratum-database-nginx:5432"]
        PG["PostgreSQL 16 Cluster"]
    end

    EDGE -->|"HTTPS / SNI"| ROUTER
    ROUTER -->|"HTTP Interno (:8080)"| SPRING
    SPRING <-->|"Cache / Sesiones / Colas"| REDIS
    SPRING -->|"JDBC Conexión Segura"| PROXY
    PROXY -->|"TCP Proxy L4"| PG
```

---

## 3. Requisitos Previos Indispensables

1. **Stratum-Core en Ejecución:** Clúster de base de datos relacional activo en la capa central.
2. **Isla Organizacional Activa:** Red privada `stratum_${TENANT_ORG}_internal` desplegada (`external: true`).
3. **Memoria Recomendada:** Al menos 2 GB de memoria RAM disponibles en el host para permitir la compilación en contenedor y la asignación del heap de Java.

---

## 4. Paso 1: Aprovisionar Base de Datos con Stratum-CLI

Ejecute en el nodo de control administrativo:

```bash
stratum db create <TENANT_ORG> spring-app --engine postgres
```

El CLI generará las credenciales y creará la base de datos `<TENANT_ORG>_db` y el usuario `<TENANT_ORG>_user`.

---

## 5. Paso 2: Configuración del Archivo .env

Cree el archivo de variables a partir de la plantilla:

```bash
cp .env.example .env
nano .env
```

Parámetros fundamentales:
```ini
TENANT_ORG=acme
TZ=UTC
DB_HOST=stratum-database-nginx
DB_PORT=5432
DB_DATABASE=acme_db
DB_USERNAME=acme_user
DB_PASSWORD=clave_segura_generada
REDIS_HOST=redis
REDIS_PORT=6379
REDIS_PASSWORD=clave_soberana_redis
SPRING_MEM_LIMIT=1536M
SPRING_MEM_RESERVATION=512M
```

---

## 6. Paso 3: Construcción y Despliegue

### Modo A: Producción Soberana en Stratum (Recomendado)
En producción, el contenedor compila el código fuente vía Maven en su primera etapa (`builder`) y pasa el binario `.jar` resultante al runtime endurecido de Temurin 21 JRE (`runner`):

```bash
docker compose up -d --build
```

### Modo B: Pruebas Locales Autónomas (`--profile standalone`)
Si desea probar el servicio en una máquina de desarrollo local o en un entorno de integración continua sin la suite completa de Stratum-Core:

```bash
# 1. Crear red aislada del inquilino
docker network create stratum_acme_internal

# 2. Desplegar clúster autónomo (App + Postgres 16 + Redis 7 locales)
docker compose --profile standalone up -d --build
```

---

## 7. Paso 4: Publicación de la Ruta L7 en la Isla Organizacional

Publique la carga de trabajo en el router perimetral de la organización:

```bash
stratum route add <TENANT_ORG> spring-app stratum-app-<TENANT_ORG>-spring:8080 --domain api.example.com
```

---

## 8. Paso 5: Verificación de Salud con Spring Actuator

El servicio incluye endpoints de diagnóstico en tiempo real:

```bash
# Sondeo rápido de salud
docker compose exec app curl -s http://127.0.0.1:8080/health

# Sondeo de Actuator detallado
docker compose exec app curl -s http://127.0.0.1:8080/actuator/health

# Sondeo de preparación (Readiness Probe)
docker compose exec app curl -s http://127.0.0.1:8080/ready
```

---

## 9. Ajuste de Memoria de la JVM (RAM Tuning)

El contenedor está configurado con directivas modernas de la JVM para respetar los límites de Docker:
* `-XX:+UseContainerSupport`: Detecta automáticamente los límites de CPU y memoria de cgroups v1 y v2.
* `-XX:MaxRAMPercentage=75.0`: Asigna dinámicamente hasta el 75% del límite del contenedor al Heap de Java.
* En `.env`, puede ajustar los límites según los recursos de su servidor:
  ```ini
  SPRING_MEM_LIMIT=2048M
  SPRING_MEM_RESERVATION=768M
  ```

---

## 10. Resolución de Problemas Frecuentes (Troubleshooting)

| Síntoma | Causa Probable | Solución Recomendada |
|:---|:---|:---|
| **`OutOfMemoryError: Java heap space`** | El heap de Java superó la memoria asignada. | Incremente `SPRING_MEM_LIMIT` en `.env` (ej. `2048M` o `3072M`). |
| **`Connection refused: stratum-database-nginx:5432`** | Red de datos no inicializada o DNS inaccesible. | En producción, verifique que `stratum-core` esté activo. En local, asegúrese de usar `--profile standalone`. |
| **`WRONGPASS invalid username-password pair`** | Contraseña de Redis desalineada. | Asegúrese de que `REDIS_PASSWORD` en `.env` coincida exactamente entre servicios. |
| **`Container health status: unhealthy`** | La aplicación no respondió dentro de `start_period`. | Revise los logs con `docker compose logs app` para detectar excepciones de inicio o migraciones lentas. |
