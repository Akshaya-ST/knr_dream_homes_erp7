package com.knrdreamhomes.erp.config;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import javax.crypto.SecretKey;
import java.util.Date;
import java.util.Map;

@Service
public class JwtService {

  @Value("${knr.jwt.secret}")
  private String secret;

  @Value("${knr.jwt.expiry-hours:12}")
  private long expiryHours;

  private SecretKey key() {
    return Keys.hmacShaKeyFor(secret.getBytes());
  }

  public String generateToken(String userId, String role, String employeeCode) {
    return Jwts.builder()
        .setClaims(Map.of("id", userId, "role", role, "employeeCode", employeeCode))
        .setIssuedAt(new Date())
        .setExpiration(new Date(System.currentTimeMillis() + expiryHours * 3600_000))
        .signWith(key())
        .compact();
  }

  public Claims parseToken(String token) {
    return Jwts.parserBuilder().setSigningKey(key()).build()
        .parseClaimsJws(token).getBody();
  }
}