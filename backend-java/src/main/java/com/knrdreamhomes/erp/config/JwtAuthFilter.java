package com.knrdreamhomes.erp.config;

import io.jsonwebtoken.Claims;
import com.knrdreamhomes.erp.model.User;
import com.knrdreamhomes.erp.repository.UserRepository;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.lang.NonNull;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.util.List;

@Component
public class JwtAuthFilter extends OncePerRequestFilter {

  private static final Logger log = LoggerFactory.getLogger(JwtAuthFilter.class);
  private final JwtService jwtService;
  private final UserRepository users;

  public JwtAuthFilter(JwtService jwtService, UserRepository users) {
    this.jwtService = jwtService;
    this.users = users;
  }

  @Override
  protected void doFilterInternal(
      @NonNull HttpServletRequest request,
      @NonNull HttpServletResponse response,
      @NonNull FilterChain chain)
      throws ServletException, IOException {

    String header = request.getHeader("Authorization");
    if (header != null && header.startsWith("Bearer ")) {
      String token = header.substring(7).trim();
      if (!token.isEmpty()) {
        try {
          Claims claims = jwtService.parseToken(token);
          String userId = claims.get("id", String.class);
          if (userId != null && !userId.isBlank()) {
            User currentUser = users.findById(userId).orElse(null);
            if (currentUser != null && currentUser.isActive()
                && currentUser.getRole() != null && !currentUser.getRole().isBlank()) {
              var auth = new UsernamePasswordAuthenticationToken(
                  userId,
                  null,
                  List.of(new SimpleGrantedAuthority("ROLE_" + currentUser.getRole()))
              );
              auth.setDetails(claims);
              SecurityContextHolder.getContext().setAuthentication(auth);
            }
          }
        } catch (Exception e) {
          log.debug("Rejected invalid JWT on {}: {}", request.getRequestURI(), e.getMessage());
          SecurityContextHolder.clearContext();
        }
      }
    }

    chain.doFilter(request, response);
  }
}