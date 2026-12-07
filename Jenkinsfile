pipeline {
    agent any

    environment {
        PROJECT_VERSION = "1.0.${BUILD_NUMBER}"
        IMAGE_PREFIX    = "local-obs"
        COMPOSE_CORE    = "docker-compose.core.yml"
        COMPOSE_OBS     = "docker-compose.observability.yml"
    }

    options {
        timestamps()
        buildDiscarder(logRotator(numToKeepStr: '5'))
    }

    stages {
        stage('1. Checkout & Validacion de Entorno') {
            steps {
                echo "=== Iniciando Pipeline CI/CD v${PROJECT_VERSION} ==="
                sh '''
                    java -version
                    mvn -version
                    docker --version
                    free -h
                '''
            }
        }

        stage('2. Deteccion de Secretos Expuestos (DevSecOps)') {
            steps {
                echo "=== Verificando que no existan secretos planos en el codigo ==="
                sh '''
                    if grep -rnE "(password|secret|token|api_key)\s*[:=]\s*['\"][A-Za-z0-9_\-]{12,}['\"]" --exclude-dir=.git --exclude="*.enc.env" .; then
                        echo "ERROR DE SEGURIDAD: Se detectaron posibles credenciales hardcodeadas."
                        exit 1
                    else
                        echo "OK: No se detectaron secretos expuestos en el repositorio."
                    fi
                '''
            }
        }

        stage('3. Compilacion y Pruebas Unitarias (Maven)') {
            steps {
                echo "=== Compilando microservicios Spring Boot y ejecutando tests ==="
                sh 'mvn clean package -B'
            }
        }

        stage('4. Escaneo de Dependencias y Filesystem (Trivy FS)') {
            steps {
                echo "=== Ejecutando Trivy en modo local sobre dependencias Maven ==="
                sh '''
                    docker run --rm -v "$WORKSPACE:/workspace" -v /tmp/trivy-cache:/root/.cache/                       aquasec/trivy:latest fs --severity HIGH,CRITICAL --exit-code 0 /workspace
                '''
            }
        }

        stage('5. Construccion de Imagenes Docker') {
            steps {
                echo "=== Construyendo imagenes locales versionadas v${PROJECT_VERSION} ==="
                sh '''
                    docker build -t ${IMAGE_PREFIX}/config-server:${PROJECT_VERSION} -t ${IMAGE_PREFIX}/config-server:latest ./config-server
                    docker build -t ${IMAGE_PREFIX}/eureka-server:${PROJECT_VERSION} -t ${IMAGE_PREFIX}/eureka-server:latest ./eureka-server
                    docker build -t ${IMAGE_PREFIX}/api-gateway:${PROJECT_VERSION} -t ${IMAGE_PREFIX}/api-gateway:latest ./api-gateway
                    docker build -t ${IMAGE_PREFIX}/order-service:${PROJECT_VERSION} -t ${IMAGE_PREFIX}/order-service:latest ./order-service
                '''
            }
        }

        stage('6. Security Gate - Escaneo de Imagenes (Trivy Image)') {
            steps {
                echo "=== Bloqueando despliegue si existen vulnerabilidades CRITICAL sin parche ==="
                sh '''
                    for svc in config-server eureka-server api-gateway order-service; do
                        echo "Escaneando ${IMAGE_PREFIX}/${svc}:${PROJECT_VERSION}..."
                        docker run --rm -v /var/run/docker.sock:/var/run/docker.sock -v /tmp/trivy-cache:/root/.cache/                           aquasec/trivy:latest image --severity CRITICAL --ignore-unfixed --exit-code 1                           ${IMAGE_PREFIX}/${svc}:${PROJECT_VERSION}
                    done
                '''
            }
        }

        stage('7. Despliegue Controlado en Produccion Local') {
            steps {
                echo "=== Desplegando secretos locales y levantando stack con control de memoria ==="
                sh '''
                    chmod +x scripts/*.sh
                    ./scripts/load-secrets.sh
                    docker compose -f ${COMPOSE_CORE} up -d --remove-orphans
                    docker compose -f ${COMPOSE_OBS} up -d
                '''
            }
        }

        stage('8. Smoke Test & Verificacion Post-Despliegue') {
            steps {
                echo "=== Verificando salud de microservicios y balanceo de carga ==="
                sh '''
                    sleep 20
                    ./scripts/smoke-test.sh
                '''
            }
        }
    }

    post {
        success {
            echo "Pipeline v${PROJECT_VERSION} completado con exito."
        }
        failure {
            echo "Pipeline detenido por fallo en compilacion, seguridad o verificacion."
        }
    }
}
