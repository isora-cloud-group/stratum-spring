# Directorio de Artefactos de la Aplicación Java (src/ o target/)

Este repositorio de integración está diseñado para recibir el artefacto compilado (`.jar`) o código fuente de tu aplicación Spring Boot / Java.

### Modos de Uso:
1. **Despliegue con Artefacto JAR (Recomendado en CI/CD):**  
   Tu tubería de compilación (Maven / Gradle / GitHub Actions) compila el JAR y lo deposita en la raíz del repositorio o dentro de `target/` como `app.jar`.
2. **Punto de Ejecución:**  
   El contenedor detecta automáticamente cualquier archivo `.jar` presente y lo ejecuta con optimizaciones de memoria para contenedores (`-XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0`).
