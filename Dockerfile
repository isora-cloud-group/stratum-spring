# ==============================================================================
# STRATUM-SPRING — Enterprise Java 21 / Spring Boot Workload Builder
# Hardened for Stratum Sovereign Multi-Tenant Architecture (Tier 3)
# ==============================================================================

ARG JAVA_IMAGE_TAG=21-jre-alpine
ARG MAVEN_IMAGE_TAG=3.9-eclipse-temurin-21-alpine

# ------------------------------------------------------------------------------
# Stage 1: Build & Packaging Stage (Maven)
# ------------------------------------------------------------------------------
FROM maven:${MAVEN_IMAGE_TAG} AS builder
WORKDIR /workspace

# Cache Maven dependencies before copying full source when pom.xml is present
COPY pom.xml* ./
RUN if [ -f "pom.xml" ]; then \
      mvn dependency:go-offline -B --no-transfer-progress || true; \
    fi

# Copy build descriptor and source code
COPY . .

# Compile source to executable JAR or capture existing pre-built artifact
# hadolint ignore=DL4006
RUN if [ -f "pom.xml" ]; then \
      echo "[Stratum-Spring] Building executable JAR via Maven..." && \
      mvn clean package -DskipTests --no-transfer-progress && \
      JAR_TARGET=$(find target -maxdepth 1 -name '*.jar' ! -name '*original*' ! -name '*-sources*' ! -name '*-javadoc*' | head -n 1) && \
      cp "$JAR_TARGET" /app.jar; \
    elif [ -n "$(find . -maxdepth 1 -name '*.jar' | head -n 1)" ]; then \
      echo "[Stratum-Spring] Using pre-built root JAR..." && \
      JAR_ROOT=$(find . -maxdepth 1 -name '*.jar' | head -n 1) && \
      cp "$JAR_ROOT" /app.jar; \
    elif [ -n "$(find target -maxdepth 1 -name '*.jar' ! -name '*original*' 2>/dev/null | head -n 1)" ]; then \
      echo "[Stratum-Spring] Using pre-built target JAR..." && \
      JAR_TARGET=$(find target -maxdepth 1 -name '*.jar' ! -name '*original*' | head -n 1) && \
      cp "$JAR_TARGET" /app.jar; \
    else \
      echo "[Stratum-Spring] FATAL: No pom.xml or pre-built JAR found in workspace." && \
      exit 1; \
    fi

# ------------------------------------------------------------------------------
# Stage 2: Hardened Runtime Stage (Eclipse Temurin JRE Alpine)
# ------------------------------------------------------------------------------
FROM eclipse-temurin:${JAVA_IMAGE_TAG} AS runner
WORKDIR /app

# Install security and diagnostic utilities (tini for signal forwarding, curl for healthchecks)
# hadolint ignore=DL3018
RUN apk add --no-cache tini curl

# Create unprivileged application user and group (UID/GID 1000)
RUN addgroup -S -g 1000 spring && \
    adduser -S -u 1000 -G spring spring && \
    mkdir -p /app /tmp && \
    chown -R spring:spring /app /tmp

# Copy built JAR artifact from builder stage with unprivileged ownership
COPY --from=builder --chown=spring:spring /app.jar /app/app.jar

# Drop root privileges permanently
USER spring:spring

# Modern JVM container flags: cgroup v2 awareness, 75% max RAM limit, fast urandom
ENV JAVA_OPTS="-XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0 -XX:+ExitOnOutOfMemoryError -Djava.security.egd=file:/dev/./urandom" \
    APP_PORT=8080 \
    PORT=8080 \
    TZ=UTC

EXPOSE 8080

# Production readiness & health probe (Spring Actuator / Custom Probe)
HEALTHCHECK --interval=20s --timeout=5s --start-period=30s --retries=5 \
  CMD curl -f -s http://127.0.0.1:${APP_PORT}/actuator/health || curl -f -s http://127.0.0.1:${APP_PORT}/health || curl -f -s http://127.0.0.1:${APP_PORT}/ || exit 1

# Process init with Tini for clean SIGTERM / SIGINT shutdown propagation
ENTRYPOINT ["/sbin/tini", "--"]
CMD ["sh", "-c", "exec java $JAVA_OPTS -jar /app/app.jar \"$@\"", "--"]
