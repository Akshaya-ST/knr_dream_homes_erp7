package com.knrdreamhomes.erp.controller;

import org.springframework.dao.DataAccessException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;

@RestController
public class HealthController {

  private final JdbcTemplate jdbcTemplate;

  public HealthController(JdbcTemplate jdbcTemplate) {
    this.jdbcTemplate = jdbcTemplate;
  }

  @GetMapping("/api/health")
  public ResponseEntity<Map<String, Object>> health() {
    try {
      jdbcTemplate.queryForObject("SELECT 1", Integer.class);
      return ResponseEntity.ok(Map.of(
          "status", "ok",
          "service", "knr-erp-backend",
          "database", "knr_erp_db",
          "databaseStatus", "connected"
      ));
    } catch (DataAccessException ex) {
      return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE).body(Map.of(
          "status", "degraded",
          "service", "knr-erp-backend",
          "database", "knr_erp_db",
          "databaseStatus", "disconnected"
      ));
    }
  }
}
