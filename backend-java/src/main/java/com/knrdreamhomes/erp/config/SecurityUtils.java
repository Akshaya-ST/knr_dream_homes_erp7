package com.knrdreamhomes.erp.config;

import org.springframework.security.core.Authentication;
import org.springframework.security.core.GrantedAuthority;

public final class SecurityUtils {

  private SecurityUtils() {}

  public static String userId(Authentication auth) {
    if (auth == null || auth.getPrincipal() == null) {
      throw new SecurityException("Authentication required");
    }
    return auth.getPrincipal().toString();
  }

  public static String role(Authentication auth) {
    if (auth == null || auth.getAuthorities() == null) {
      return "";
    }
    return auth.getAuthorities().stream()
        .map(GrantedAuthority::getAuthority)
        .filter(a -> a.startsWith("ROLE_"))
        .map(a -> a.substring(5))
        .findFirst()
        .orElse("");
  }
}
