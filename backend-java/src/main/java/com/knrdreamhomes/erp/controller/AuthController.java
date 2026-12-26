package com.knrdreamhomes.erp.controller;

import java.util.Map;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.knrdreamhomes.erp.service.AuthService;

@RestController
@RequestMapping("/api/auth")
public class AuthController {

  private final AuthService auth;

  public AuthController(AuthService auth) {
    this.auth = auth;
  }

  @PostMapping("/login")
  public ResponseEntity<?> login(@RequestBody Map<String, String> body) {
    try {
      String identifier = body.get("identifier");
      String password = body.get("password");
      return ResponseEntity.ok(auth.login(identifier, password, false));
    } catch (RuntimeException e) {
      return ResponseEntity.status(401).body(Map.of("message", e.getMessage()));
    }
  }

  @PostMapping("/client-login")
  public ResponseEntity<?> clientLogin(@RequestBody Map<String, String> body) {
    try {
      String identifier = body.get("identifier");
      String password = body.get("password");
      return ResponseEntity.ok(auth.login(identifier, password, true));
    } catch (RuntimeException e) {
      return ResponseEntity.status(401).body(Map.of("message", e.getMessage()));
    }
  }

  @PostMapping("/verify-otp")
  public ResponseEntity<?> verifyOtp(@RequestBody Map<String, String> body) {
    try {
      String identifier = body.get("identifier");
      String otp = body.get("otp");
      return ResponseEntity.ok(auth.verifyOtp(identifier, otp));
    } catch (RuntimeException e) {
      return ResponseEntity.status(400).body(Map.of("message", e.getMessage()));
    }
  }
}