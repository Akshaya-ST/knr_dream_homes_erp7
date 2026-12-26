package com.knrdreamhomes.erp.config;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.SignatureAlgorithm;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.util.Date;
import java.util.Map;

@Service
public class JwtService {

  private final String secret;
  private final long expiryHours;

  public JwtService(
      @Value("${knr.jwt.secret}") String secret,
      @Value("${knr.jwt.expiry-hours:12}") long expiryHours) {
    if (secret == null || secret.getBytes(StandardCharsets.UTF_8).length < 32) {
      throw new IllegalArgumentException("knr.jwt.secret must be at least 32 UTF-8 bytes for HS256");
    }
    this.secret = secret;
    this.expiryHours = expiryHours;
  }

  private SecretKey key() {
    return Keys.hmacShaKeyFor(secret.getBytes(StandardCharsets.UTF_8));
  }

  public String generateToken(String userId, String role, String employeeCode) {
    long now = System.currentTimeMillis();
    return Jwts.builder()
        .setClaims(Map.of("id", userId, "role", role, "employeeCode", employeeCode))
        .setSubject(userId)
        .setIssuedAt(new Date(now))
        .setExpiration(new Date(now + expiryHours * 3_600_000L))
        .signWith(key(), SignatureAlgorithm.HS256)
        .compact();
  }

  public Claims parseToken(String token) {
    return Jwts.parserBuilder()
        .setSigningKey(key())
        .build()
        .parseClaimsJws(token)
        .getBody();
  }
}