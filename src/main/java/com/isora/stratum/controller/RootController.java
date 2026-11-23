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
 * Provides standard JSON discovery and readiness signals for Stratum ingress boundaries
 * (stratum-org nginx boundary router).
 */
@RestController
public class RootController {

    @Value("${APP_PROJECT:spring}")
    private String appProject;

    @Value("${TENANT_ORG:default}")
    private String tenantOrg;

    @Value("${CACHE_HOST:${REDIS_HOST:valkey}}")
    private String cacheHost;

    @Value("${CACHE_PORT:${REDIS_PORT:6379}}")
    private String cachePort;

    @Value("${CACHE_USER:${REDIS_USERNAME:}}")
    private String cacheUser;

    @Value("${CACHE_PREFIX:${REDIS_PREFIX:}}")
    private String cachePrefix;

    @Value("${CACHE_PASSWORD:${REDIS_PASSWORD:}}")
    private String cachePassword;

    @GetMapping(value = "/", produces = "application/json")
    public ResponseEntity<Map<String, Object>> index() {
        Map<String, Object> response = new LinkedHashMap<>();
        response.put("status", "UP");
        response.put("component", "stratum-spring");
        response.put("revision", "3.1.0");
        response.put("architecture", "Stratum Sovereign Tier 3 Workload");
        response.put("project", appProject);
        response.put("tenant", tenantOrg);
        response.put("cache_engine", "Valkey RESP");
        response.put("cache_configured", cacheHost != null && !cacheHost.isBlank() && cachePort != null && !cachePort.isBlank());
        response.put("cache_user_configured", cacheUser != null && !cacheUser.isBlank());
        response.put("cache_prefix", cachePrefix != null ? cachePrefix : "");
        response.put("cache_auth_configured", cachePassword != null && !cachePassword.isBlank());
        response.put("timestamp", Instant.now().toString());
        response.put("uptime_ms", ManagementFactory.getRuntimeMXBean().getUptime());
        return ResponseEntity.ok(response);
    }

    @GetMapping(value = "/health", produces = "application/json")
    public ResponseEntity<Map<String, String>> health() {
        Map<String, String> status = new LinkedHashMap<>();
        status.put("status", "UP");
        status.put("project", appProject);
        status.put("tenant", tenantOrg);
        status.put("timestamp", Instant.now().toString());
        return ResponseEntity.ok(status);
    }

    @GetMapping(value = "/ready", produces = "application/json")
    public ResponseEntity<Map<String, String>> ready() {
        Map<String, String> status = new LinkedHashMap<>();
        status.put("status", "READY");
        status.put("project", appProject);
        status.put("tenant", tenantOrg);
        status.put("timestamp", Instant.now().toString());
        return ResponseEntity.ok(status);
    }
}
