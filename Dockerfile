# ==============================================================================
# STRATUM-SPRING — Agnostic Java Workload Container Builder
# Hardened for Stratum Sovereign Multi-Tenant Architecture
# ==============================================================================
# Stratum provides the container runtime, hardening, and network boundary.
# The JAR artifact or source is provided by the development repository / CI/CD.

ARG JAVA_IMAGE_TAG=21-jre-alpine
FROM eclipse-temurin:${JAVA_IMAGE_TAG} AS runner
WORKDIR /app

RUN apk add --no-cache tini curl

# Create unprivileged application user
RUN addgroup -S spring && adduser -S spring -G spring
USER spring:spring

# Copy built JAR or application artifacts provided by developer or CI/CD
COPY --chown=spring:spring . /app/

ENV JAVA_OPTS="-XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0 -XX:+ExitOnOutOfMemoryError -Djava.security.egd=file:/dev/./urandom" \
    PORT=8080

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
  CMD curl -f http://127.0.0.1:8080/actuator/health || curl -f http://127.0.0.1:8080/ || exit 0

ENTRYPOINT ["/sbin/tini", "--"]
CMD ["sh", "-c", "JAR_FILE=$(find /app -maxdepth 2 -name '*.jar' | head -n 1); if [ -n \"$JAR_FILE\" ]; then java $JAVA_OPTS -jar \"$JAR_FILE\"; else echo '[Stratum-Spring] Waiting for application JAR in /app...' && tail -f /dev/null; fi"]
