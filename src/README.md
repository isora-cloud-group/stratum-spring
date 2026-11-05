# Stratum-Spring · Código Fuente y Artefactos de la Aplicación

Este directorio (`src/`) contiene la estructura de código fuente estándar para aplicaciones corporativas en **Java 21 LTS** basadas en el framework **Spring Boot 3.3+**, adaptadas para operar como **Carga de Trabajo Consumidora (Tier 3)** en la Arquitectura Soberana Stratum.

---

## 1. Estructura de Directorios

```text
stratum-spring/
├── pom.xml                                   # Configuración de dependencias Maven y plugins
├── Dockerfile                                # Construcción multi-etapa endurecida (Temurin 21 JRE)
├── docker-compose.yml                        # Orquestación Stratum (Producción & Standalone)
├── .env.example                              # Plantilla de variables de entorno
└── src/
    ├── main/
    │   ├── java/com/isora/stratum/
    │   │   ├── StratumSpringApplication.java # Entrypoint Spring Boot
    │   │   └── controller/
    │   │       └── RootController.java       # Endpoints de sondeo (/, /health, /ready)
    │   └── resources/
    │       └── application.yml               # Configuración de Actuator y logging JSON
    └── test/
        └── java/com/isora/stratum/
            └── StratumSpringApplicationTests.java # Pruebas unitarias de contexto y HTTP
```

---

## 2. Modos de Compilación y Despliegue

### Modo 1: Compilación Automática en Contenedor (Multi-Stage Build)
El `Dockerfile` incluye una etapa `builder` basada en `maven:3.9-eclipse-temurin-21-alpine`. Al ejecutar:
```bash
docker compose up -d --build
```
Maven descargará las dependencias necesarias, compilará el código fuente, ejecutará el empaquetado del archivo JAR y copiará exclusivamente el artefacto final a la etapa de ejecución (`runner`) de Eclipse Temurin JRE Alpine.

### Modo 2: Despliegue de Artefacto JAR Pre-compilado en CI/CD
Si su tubería de integración continua (GitHub Actions, GitLab CI, Jenkins) compila previamente el JAR ejecutable:
1. Deposite el archivo compilado en `target/app.jar` o en la raíz del repositorio.
2. El contenedor detectará automáticamente el archivo `.jar` y lo ejecutará sin necesidad de recompilar en el host.

---

## 3. Endpoints de Diagnóstico Integrados

| Ruta | Método | Descripción |
|:---|:---:|:---|
| `/` | `GET` | Información del servicio, versión, tiempo de actividad (*uptime*) y metadatos de la JVM. |
| `/health` | `GET` | Sondeo rápido de salud (*Health Probe*). |
| `/ready` | `GET` | Sondeo de preparación (*Readiness Probe*) para enrutamiento L7. |
| `/actuator/health` | `GET` | Sondeo detallado de Spring Boot Actuator con estado de componentes. |
| `/actuator/info` | `GET` | Metadatos de la aplicación e información de compilación. |
