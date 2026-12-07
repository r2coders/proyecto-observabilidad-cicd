package com.observabilidad.order.controller;

import com.observabilidad.order.model.Order;
import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.MeterRegistry;
import io.micrometer.core.instrument.Timer;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.net.InetAddress;
import java.time.Instant;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.TimeUnit;

@RestController
@RequestMapping("/api/orders")
public class OrderController {

    private static final Logger log = LoggerFactory.getLogger(OrderController.class);
    private final Map<String, Order> orderStore = new ConcurrentHashMap<>();
    private final Counter ordersCreatedCounter;
    private final Counter simulatedErrorsCounter;
    private final Timer orderProcessingTimer;

    @Value("${app.environment:local}")
    private String environment;

    @Value("${APP_SECRET_TOKEN:default-local-token}")
    private String secretToken;

    public OrderController(MeterRegistry meterRegistry) {
        this.ordersCreatedCounter = Counter.builder("app_orders_created_total")
                .description("Total de ordenes creadas en el microservicio")
                .register(meterRegistry);
        this.simulatedErrorsCounter = Counter.builder("app_simulated_errors_total")
                .description("Total de errores simulados para pruebas de alerta")
                .register(meterRegistry);
        this.orderProcessingTimer = Timer.builder("app_order_processing_seconds")
                .description("Tiempo de procesamiento de ordenes")
                .register(meterRegistry);
    }

    private String getInstanceHost() {
        try {
            return InetAddress.getLocalHost().getHostName();
        } catch (Exception e) {
            return "unknown-instance";
        }
    }

    @GetMapping
    public ResponseEntity<Map<String, Object>> listOrders() {
        String instance = getInstanceHost();
        log.info("Listando {} ordenes desde instancia={} entorno={}", orderStore.size(), instance, environment);
        return ResponseEntity.ok(Map.of(
                "instance", instance,
                "environment", environment,
                "secretLoaded", !secretToken.equals("default-local-token"),
                "count", orderStore.size(),
                "orders", orderStore.values()
        ));
    }

    @PostMapping
    public ResponseEntity<Order> createOrder(@RequestBody Map<String, Object> payload) {
        long start = System.nanoTime();
        String id = UUID.randomUUID().toString().substring(0, 8);
        String customer = String.valueOf(payload.getOrDefault("customer", "Cliente Demo"));
        String product = String.valueOf(payload.getOrDefault("product", "Servicio Cloud Local"));
        int quantity = Integer.parseInt(String.valueOf(payload.getOrDefault("quantity", 1)));
        double price = Double.parseDouble(String.valueOf(payload.getOrDefault("price", 100.0)));

        Order order = new Order(
                id,
                customer,
                product,
                quantity,
                quantity * price,
                getInstanceHost(),
                Instant.now()
        );
        orderStore.put(id, order);
        ordersCreatedCounter.increment();
        orderProcessingTimer.record(System.nanoTime() - start, TimeUnit.NANOSECONDS);

        log.info("Orden creada id={} cliente={} total={} instancia={}", id, customer, order.totalAmount(), order.instanceId());
        return ResponseEntity.status(HttpStatus.CREATED).body(order);
    }

    @GetMapping("/simulate-error")
    public ResponseEntity<Map<String, String>> simulateError() {
        simulatedErrorsCounter.increment();
        log.error("ALERTA_SIMULADA: Fallo critico provocado en instancia={} para validacion ELK y Prometheus", getInstanceHost());
        return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                .body(Map.of(
                        "status", "ERROR",
                        "message", "Error interno simulado para pruebas de observabilidad y alertas",
                        "instance", getInstanceHost()
                ));
    }

    @GetMapping("/simulate-latency")
    public ResponseEntity<Map<String, Object>> simulateLatency(@RequestParam(defaultValue = "1500") long ms) throws InterruptedException {
        log.warn("LATENCIA_SIMULADA: Retardo artificial de {} ms en instancia={}", ms, getInstanceHost());
        Thread.sleep(Math.min(ms, 10000));
        return ResponseEntity.ok(Map.of(
                "status", "OK",
                "delayedMs", ms,
                "instance", getInstanceHost()
        ));
    }

    @PostMapping("/simulate-crash")
    public void simulateCrash() {
        log.error("CRASH_SIMULADO: Terminando JVM abruptamente en instancia={} para probar auto-recuperacion Docker", getInstanceHost());
        new Thread(() -> {
            try {
                Thread.sleep(300);
            } catch (InterruptedException ignored) {}
            System.exit(1);
        }).start();
    }
}
