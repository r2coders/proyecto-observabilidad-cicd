# Documentación Técnica: Seguridad, Monitoreo y Operaciones

## 1. Prácticas DevSecOps Implementadas
1. **Prevención de fuga de credenciales**:
   - Se implementa una etapa dedicada en `Jenkinsfile` (`2. Deteccion de Secretos Expuestos`) que inspecciona el árbol de archivos antes de compilar.
   - Las variables sensibles (`APP_SECRET_TOKEN`, `GRAFANA_ADMIN_PASSWORD`) residen codificadas en `secrets.enc.env` y se materializan solo en tiempo de despliegue mediante `scripts/load-secrets.sh` en `.secrets.runtime.env` (`chmod 600`), archivo bloqueado por `.gitignore`.
2. **Análisis de Vulnerabilidades con Trivy**:
   - **Escaneo de dependencias (FS)**: Analiza `pom.xml` y librerías Java.
   - **Escaneo de imágenes (Image Gate)**: Analiza cada imagen Docker construida (`config-server`, `eureka-server`, `api-gateway`, `order-service`). Si existen fallos `CRITICAL` corregibles, el pipeline falla y bloquea el paso a producción.
3. **Hardening de Contenedores y Host**:
   - Imágenes base minimalistas (`eclipse-temurin:17-jre-alpine`).
   - Ejecución con usuario no-root (`USER spring:spring`) para mitigar escalada de privilegios en caso de compromiso de la aplicación.
   - Límites estrictos de memoria (`deploy.resources.limits.memory`) para evitar ataques de denegación de servicio por agotamiento de RAM (OOM Killer).

## 2. Observabilidad Integral (Los 3 Pilares)
- **Métricas**: `Spring Boot Actuator` + `Micrometer Prometheus` expone métricas JVM y de negocio (`app_orders_created_total`, `app_simulated_errors_total`). `Node Exporter` y `cAdvisor` recolectan métricas del host Linux y contenedores Docker.
- **Logs**: `Logback` con `logstash-logback-encoder` escribe logs en formato NDJSON incluyendo `traceId` y `spanId`. `Filebeat` los recolecta y envía a `Logstash`, que etiqueta eventos `ERROR` y los indexa en `Elasticsearch` para su consulta en `Kibana`.
- **Trazas Distribuidas**: `micrometer-tracing-bridge-otel` exporta trazas mediante protocolo OTLP HTTP (`4318`) hacia `OpenTelemetry Collector`, permitiendo correlacionar peticiones entre `api-gateway` y `order-service`.
