package com.knrdreamhomes.erp.controller;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;

@RestController
public class HealthController {
  private final JdbcTemplate jdbc;

  public HealthController(JdbcTemplate jdbc) {
    this.jdbc = jdbc;
  }

  @GetMapping("/api/health")
  public Map<String, String> health() {
    try {
      jdbc.queryForObject("SELECT 1", Integer.class);
      return Map.of("status", "ok", "service", "knr-erp-backend",
          "databaseStatus", "connected");
    } catch (Exception ex) {
      return Map.of("status", "degraded", "service", "knr-erp-backend",
          "databaseStatus", "disconnected");
    }
  }
}
