package com.observabilidad.order.model;

import java.time.Instant;

public record Order(
    String id,
    String customer,
    String product,
    int quantity,
    double totalAmount,
    String instanceId,
    Instant createdAt
) {}
