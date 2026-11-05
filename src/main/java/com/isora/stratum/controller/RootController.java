package com.isora.stratum.controller;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.lang.management.ManagementFactory;
import java.time.Instant;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Enterprise Root Controller and Diagnostics Probes
 * Provides standard JSON discovery and readiness signals for Stratum-Org router.
 */
@RestController
public class RootController {

    @Value("${TENANT_ORG:default-tenant}")
    private String tenantOrg;

    @Value("${server.port:8080}")
    private String serverPort;

    @GetMapping(value = "/", produces = "application/json")
    public ResponseEntity<Map<String, Object>> index() {
        Map<String, Object> response = new LinkedHashMap<>();
        response.put("status", "UP");
        response.put("component", "stratum-spring");
        response.put("revision", "2.0.0");
        response.put("architecture", "Stratum Sovereign Multi-Tenant Tier 3 Workload");
        response.put("tenant", tenantOrg);
        response.put("port", serverPort);
        response.put("runtime", System.getProperty("java.runtime.name") + " " + System.getProperty("java.runtime.version"));
        response.put("vm_vendor", System.getProperty("java.vm.vendor"));
        response.put("timestamp", Instant.now().toString());
        response.put("uptime_ms", ManagementFactory.getRuntimeMXBean().getUptime());
        return ResponseEntity.ok(response);
    }

    @GetMapping(value = "/health", produces = "application/json")
    public ResponseEntity<Map<String, String>> health() {
        Map<String, String> status = new LinkedHashMap<>();
        status.put("status", "UP");
        status.put("tenant", tenantOrg);
        status.put("timestamp", Instant.now().toString());
        return ResponseEntity.ok(status);
    }

    @GetMapping(value = "/ready", produces = "application/json")
    public ResponseEntity<Map<String, String>> ready() {
        Map<String, String> status = new LinkedHashMap<>();
        status.put("status", "READY");
        status.put("tenant", tenantOrg);
        status.put("timestamp", Instant.now().toString());
        return ResponseEntity.ok(status);
    }
}
