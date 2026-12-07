# Plataforma Local de CI/CD, Observabilidad y Seguridad (DevSecOps)

Proyecto final implementado con arquitectura de microservicios en **Java 17 + Spring Boot 3.3**, descubrimiento con **Netflix Eureka**, configuración centralizada con **Spring Cloud Config**, pipeline CI/CD local con **Jenkins**, seguridad **DevSecOps** con **Trivy + gestión de secretos**, balanceo de carga con **Nginx** y observabilidad completa mediante **Prometheus, Grafana, OpenTelemetry y ELK Stack**.

---
## 0. Demo
![Demostración de la instalación](demo1.png)
![Ejecución de Jenkins](demo2.png)

## 1. Arquitectura del Sistema

```
                   +-----------------------+
                   |   GitHub Repo / Git   |
                   +-----------+-----------+
                               | Webhook / Poll
                               v
                   +-----------------------+
                   |    Jenkins (Local)    |
                   |  Build -> Test ->     |
                   |  Trivy Scan -> Deploy |
                   +-----------+-----------+
                               |
                               v
+-------------------------------------------------------------+
|                 Infraestructura Docker Local                |
|                                                             |
|  [Nginx LB :8090] ---> [API Gateway :8080]                  |
|                               |                             |
|              +----------------+----------------+            |
|              v                                 v            |
|    [Order Service #1]                [Order Service #2]     |
|              |                                 |            |
|              +-----> [Eureka Server :8761] <---+            |
|              +-----> [Config Server :8888] <---+            |
|                                                             |
|  Observabilidad & Seguridad:                                |
|  - Métricas: Actuator -> Prometheus (:9090) -> Grafana(:3000)|
|  - Logs: Logback JSON -> Filebeat -> Logstash -> ES -> Kibana(:5601)|
|  - Trazas: Micrometer OTel -> OTel Collector (:4318)        |
|  - Host/Contenedores: Node Exporter + cAdvisor              |
+-------------------------------------------------------------+
```

---

## 2. Decisiones Técnicas y Control de Memoria

1. **Separación de Compose (`docker-compose.core.yml` vs `docker-compose.observability.yml`)**: Para evitar saturación de RAM en el servidor 103, los microservicios cuentan con límites explícitos (`320M` - `384M` y `-XX:MaxRAMPercentage=75.0`) y Elasticsearch/Logstash tienen heap acotado (`512m` y `256m`).
2. **Jenkins Local**: Ejecuta compilación Maven, escaneo Trivy en contenedor efímero y despliegue local sin depender de runners en la nube.
3. **DevSecOps**:
   - **Gestión de secretos**: `secrets.enc.env` almacena valores codificados; `scripts/load-secrets.sh` genera `.secrets.runtime.env` con permisos `600` (excluido en `.gitignore`).
   - **Security Gate con Trivy**: El pipeline bloquea el despliegue (`--exit-code 1`) si detecta vulnerabilidades `CRITICAL` con parche disponible.
   - **Hardening**: Todos los Dockerfiles ejecutan la JVM bajo un usuario sin privilegios (`spring:spring`).
4. **Operaciones en Producción**:
   - **Alta disponibilidad y auto-recuperación**: Política `restart: unless-stopped` y `HEALTHCHECK` en contenedores.
   - **Escalabilidad y balanceo**: 2 réplicas de `order-service` balanceadas por Eureka + Spring Cloud Gateway + Nginx (`:8090`).

---

## 3. Guía Rápida de Ejecución (Paso a Paso)

### Paso 1: Verificar el estado del servidor 103 antes de ejecutar
```bash
free -h && df -h && docker ps && docker network ls
```

### Paso 2: Dar permisos y ejecutar despliegue escalonado
```bash
chmod +x scripts/*.sh
./scripts/deploy-staged.sh
```

### Paso 3: Configurar el Pipeline en Jenkins
1. Ingrese a Jenkins (`http://<IP-SERVIDOR>:8085` o puerto asignado a Jenkins).
2. Cree un nuevo ítem tipo **Pipeline** llamado `proyecto-observabilidad-cicd`.
3. En la sección **Pipeline**, seleccione *Pipeline script from SCM* -> **Git**, coloque la URL de su repositorio público de GitHub y rama `main` (o `master`), con Script Path `Jenkinsfile`.
4. Ejecute **Construir ahora (Build Now)** y verifique cada etapa (Checkout, Detección de Secretos, Maven, Trivy FS, Docker Build, Trivy Security Gate, Despliegue y Smoke Test).

---

## 4. Endpoints y Accesos de Verificación

| Servicio | URL Local | Credenciales / Notas |
| :--- | :--- | :--- |
| **Nginx Load Balancer** | `http://localhost:8090/api/orders` | Punto de entrada balanceado |
| **API Gateway** | `http://localhost:8080/api/orders` | Enrutamiento dinámico con Eureka |
| **Eureka Dashboard** | `http://localhost:8761` | Muestra instancias registradas |
| **Config Server** | `http://localhost:8888/order-service/default` | Configuración centralizada |
| **Prometheus** | `http://localhost:9090` | Targets y Alertas (`/alerts`) |
| **Grafana** | `http://localhost:3000` | Usuario: `admin` / Pass: `AdminObs2026!` |
| **Kibana (ELK)** | `http://localhost:5601` | Index pattern: `microservices-logs-*` |

---

## 5. Pruebas de Caos, Alertas y Evidencias

Ejecute el script automatizado de pruebas en producción:
```bash
./scripts/smoke-test.sh
./scripts/simulate-chaos.sh
```
Esto demostrará en vivo:
1. Distribución de peticiones entre las 2 réplicas de `order-service` (observe el campo `instance` en el JSON de respuesta).
2. Generación de logs estructurados JSON con `traceId` y `spanId` visibles en **Kibana**.
3. Disparo de alertas en **Prometheus** (`ErroresSimuladosDetectados`, `AltaLatenciaOrdenes`) y visualización en **Grafana**.
4. Auto-recuperación automática del contenedor tras ejecutar `/api/orders/simulate-crash`.