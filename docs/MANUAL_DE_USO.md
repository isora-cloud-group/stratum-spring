# Manual de Operación y Despliegue Paso a Paso — Stratum-Spring
### Stratum Sovereign Multi-Tenant Architecture — Isolation-by-Design Tooling Suite

> **«Aislamiento por diseño, no por disciplina»**  
> *(“Isolation by design, not by discipline”)*
>
> *Stratum es una arquitectura de referencia y un conjunto de herramientas para operar múltiples organizaciones (inquilinos) sobre una misma infraestructura, con aislamiento de red por organización y un plano de control administrativo en línea de comandos. Está diseñada para reducir la dependencia de la disciplina operativa en el aislamiento entre inquilinos, y no constituye garantía de resultado.*

**Componente:** Carga de Trabajo de Aplicación Empresarial (Java 21 LTS / Spring Boot 3 — Tier 3)  
**Versión:** 1.0.0  
**Licencia:** Apache License, Version 2.0 (Apache-2.0)  
**Titularidad:** Sandra Gabriela Puerto Torres / Isora Cloud Group  
**Contacto y Soporte:** `contact@isora.com.co` | [https://sandrapuerto.com](https://sandrapuerto.com)

---

## 📋 Tabla de Contenidos
1. [Introducción y Rol en la Arquitectura](#1-introducción-y-rol-en-la-arquitectura)
2. [Requisitos Previos Indispensables](#2-requisitos-previos-indispensables)
3. [Paso 1: Aprovisionar Base de Datos con Stratum-CLI](#3-paso-1-aprovisionar-base-de-datos-con-stratum-cli)
4. [Paso 2: Configuración del Archivo .env](#4-paso-2-configuración-del-archivo-env)
5. [Paso 3: Construcción y Despliegue](#5-paso-3-construcción-y-despliegue)
6. [Paso 4: Publicación de la Ruta L7 en la Isla Organizacional](#6-paso-4-publicación-de-la-ruta-l7-en-la-isla-organizacional)
7. [Paso 5: Verificación de Salud con Spring Actuator](#7-paso-5-verificación-de-salud-con-spring-actuator)
8. [Ajuste de Memoria de la JVM (RAM Tuning)](#8-ajuste-de-memoria-de-la-jvm-ram-tuning)
9. [Resolución de Problemas Frecuentes (Troubleshooting)](#9-resolución-de-problemas-frecuentes-troubleshooting)

---

## 1. Introducción y Rol en la Arquitectura

`stratum-spring` implementa el patrón de **Carga de Trabajo Consumidora (Tier 3)** optimizada para aplicaciones corporativas en Java 21 y Spring Boot 3.

```
                  [stratum-org Router (Nginx L7)]
                                 │
  ┌──────────────────────────────┴─────────────────────────────┐
  │ Red Interna: stratum_<org>_internal                        │
  │                                                            │
  │  ┌──────────────────────────┐    ┌──────────────────────┐  │
  │  │ stratum-app-<org>-spring │    │ Redis Soberano       │  │
  │  │ (Java 21 JRE + Temurin)  │◄──►│ (Spring Data Redis)  │  │
  │  └─────────────┬────────────┘    └──────────────────────┘  │
  │                │                                           │
  │                ▼ Conecta a: stratum-database-nginx:5432    │
  │  [Enrutado vía Split-Horizon hacia PostgreSQL en DMZ]      │
  └────────────────────────────────────────────────────────────┘
```

---

## 2. Requisitos Previos Indispensables

1. **Stratum-Core en Ejecución:** PostgreSQL activo en la capa de datos.
2. **Isla Organizacional Activa:** Red privada `stratum_${TENANT_ORG}_internal` desplegada.
3. **Memoria Recomendada:** 2 GB de RAM libres en el host para el heap de Java y la compilación Maven.

---

## 3. Paso 1: Aprovisionar Base de Datos con Stratum-CLI

```bash
stratum db create <TENANT_ORG> spring-app --engine postgres
```

---

## 4. Paso 2: Configuración del Archivo .env

```bash
cp .env.example .env
nano .env
```

Ajuste las variables `TENANT_ORG`, `DB_PASSWORD` y `REDIS_PASSWORD` con las credenciales emitidas.

---

## 5. Paso 3: Construcción y Despliegue

### Modo A: Producción Soberana en Stratum (Recomendado)
En producción, Spring Boot se conecta automáticamente al Redis soberano provisto por `stratum-org` y a la base de datos relacional del Core:

```bash
docker compose up -d --build
```

*(Si utiliza una imagen pre-compilada desde un registro CI/CD, defina `SPRING_IMAGE=ghcr.io/org/app:v1` en su `.env` y ejecute `docker compose up -d` sin `--build`).*

### Modo B: Staging / Pruebas Locales Autónomas (`--profile standalone`)
Si desea probar el servicio en su máquina local sin la isla `stratum-org`:
1. Descomente la sección `ports:` en `docker-compose.yml` (`- "8080:8080"`).
2. Ejecute con el perfil `standalone` (levanta un Redis local exclusivo):
```bash
docker compose --profile standalone up -d --build
```

---

## 6. Paso 4: Publicación de la Ruta L7 en la Isla Organizacional

```bash
stratum route add <TENANT_ORG> spring-app stratum-app-<TENANT_ORG>-spring:8080 --domain api.<TENANT_ORG>.example.com
```

---

## 7. Paso 5: Verificación de Salud con Spring Actuator

```bash
# Comprobar estado de salud
docker compose exec app curl -s http://127.0.0.1:8080/actuator/health
# Salida esperada: {"status":"UP"}

# Comprobar endpoint de información
docker compose exec app curl -s http://127.0.0.1:8080/api/ping
```

---

## 8. Ajuste de Memoria de la JVM (RAM Tuning)

El contenedor está configurado con directivas modernas de la JVM para respetar los límites de Docker:
* `-XX:+UseContainerSupport`: Detecta los límites de CPU y memoria de cgroups.
* `-XX:MaxRAMPercentage=75.0`: Asigna automáticamente hasta el 75% del límite del contenedor al Heap de Java.
* En `.env`, puede ajustar los límites según los recursos de su VPS:
  ```ini
  SPRING_MEM_LIMIT=1536M
  SPRING_MEM_RESERVATION=512M
  ```

---

## 9. Resolución de Problemas Frecuentes (Troubleshooting)

### Error: `OutOfMemoryError: Java heap space`
* **Solución:** Aumente `SPRING_MEM_LIMIT` en `.env` (ej. a `2G`) o verifique fugas de memoria en su código.
