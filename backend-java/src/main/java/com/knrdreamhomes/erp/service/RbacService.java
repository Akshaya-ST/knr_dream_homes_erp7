package com.knrdreamhomes.erp.service;

import org.springframework.stereotype.Service;
import java.util.Map;
import java.util.Set;

@Service
public class RbacService {

  private static final Map<String, Map<String, Set<String>>> MATRIX = Map.of(
      "superAdmin", Map.of(
          "users", Set.of("view", "create", "edit", "deleteCancel", "export"),
          "reports", Set.of("view", "export")
      ),
      "managingDirector", Map.of(
          "users", Set.of("view", "approve"),
          "projects", Set.of("view", "create", "edit", "approve", "export"),
          "finance", Set.of("view", "create", "edit", "approve", "export"),
          "materials", Set.of("view", "approve", "export"),
          "site", Set.of("view", "create", "approve", "export"),
          "hr", Set.of("view", "approve", "export"),
          "reports", Set.of("view", "export")
      ),
      "projectManager", Map.of(
          "projects", Set.of("view", "create", "edit"),
          "site", Set.of("view", "approve"),
          "materials", Set.of("view", "approve"),
          "purchase", Set.of("view", "create", "approve"),
          "reports", Set.of("view", "export")
      ),
      "financeOfficer", Map.of(
          "finance", Set.of("view", "create", "edit"),
          "reports", Set.of("view", "export")
      ),
      "hrAdmin", Map.of(
          "users", Set.of("view", "create", "edit"),
          "hr", Set.of("view", "create", "edit"),
          "reports", Set.of("view", "export")
      ),
      "siteEngineer", Map.of(
          "site", Set.of("view", "create", "edit"),
          "materials", Set.of("view", "create"),
          "purchase", Set.of("view", "create"),
          "reports", Set.of("view", "export")
      ),
      "storePurchaseOfficer", Map.of(
          "materials", Set.of("view", "create", "edit"),
          "purchase", Set.of("view", "create", "edit"),
          "reports", Set.of("view", "export")
      ),
      "trainee", Map.of(
          "projects", Set.of("view"),
          "site", Set.of("view"),
          "reports", Set.of("view")
      ),
      "client", Map.of(
          "projects", Set.of("view"),
          "site", Set.of("view"),
          "reports", Set.of("view", "export")
      )
  );

  public boolean hasPermission(String role, String module, String action) {
    return MATRIX.getOrDefault(role, Map.of())
        .getOrDefault(module, Set.of())
        .contains(action);
  }
}