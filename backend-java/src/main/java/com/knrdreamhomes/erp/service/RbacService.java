
package com.knrdreamhomes.erp.service;

import java.util.Map;
import java.util.Set;

import org.springframework.stereotype.Service;

@Service
public class RbacService {

  private static final Map<String, Integer> HIERARCHY = Map.ofEntries(
      Map.entry("superAdmin", 100),
      Map.entry("managingDirector", 90),
      Map.entry("projectManager", 70),
      Map.entry("financeOfficer", 60),
      Map.entry("hrAdmin", 60),
      Map.entry("siteEngineer", 50),
      Map.entry("storePurchaseOfficer", 45),
      Map.entry("trainee", 20),
      Map.entry("employee", 10),
      Map.entry("client", 0)
  );

  private static final Map<String, Map<String, Set<String>>> MATRIX = Map.ofEntries(
      Map.entry("superAdmin", Map.of(
          "users", Set.of("view", "create", "edit", "deleteCancel", "export"),
          "projects", Set.of("view", "create", "edit", "approve", "export"),
          "finance", Set.of("view", "create", "edit", "approve", "export"),
          "materials", Set.of("view", "create", "edit", "approve", "export"),
          "site", Set.of("view", "create", "edit", "approve", "export"),
          "purchase", Set.of("view", "create", "edit", "approve", "export"),
          "hr", Set.of("view", "create", "edit", "approve", "export"),
          "audit", Set.of("view", "export"),
          "reports", Set.of("view", "export")
      )),

      Map.entry("managingDirector", Map.of(
          "users", Set.of("view", "create", "edit", "approve"),
          "projects", Set.of("view", "create", "edit", "approve", "export"),
          "finance", Set.of("view", "create", "edit", "approve", "export"),
          "materials", Set.of("view", "create", "edit", "approve", "export"),
          "site", Set.of("view", "create", "edit", "approve", "export"),
          "purchase", Set.of("view", "create", "edit", "approve", "export"),
          "hr", Set.of("view", "approve", "export"),
          "approvals", Set.of("view", "create", "approve"),
          "audit", Set.of("view", "export"),
          "reports", Set.of("view", "export")
      )),

      // FIXED: Project Manager can view and create users.
      Map.entry("projectManager", Map.of(
          "users", Set.of("view", "create"),
          "projects", Set.of("view", "create", "edit"),
          "finance", Set.of("view"),
          "site", Set.of("view", "create", "edit", "approve"),
          "materials", Set.of("view", "approve"),
          "purchase", Set.of("view", "create", "approve"),
          "approvals", Set.of("view", "create", "approve"),
          "reports", Set.of("view", "export")
      )),

      Map.entry("financeOfficer", Map.of(
          "finance", Set.of("view", "create", "edit"),
          "projects", Set.of("view"),
          "approvals", Set.of("view", "create"),
          "reports", Set.of("view", "export")
      )),

      Map.entry("hrAdmin", Map.of(
          "users", Set.of("view", "create", "edit"),
          "hr", Set.of("view", "create", "edit", "approve"),
          "projects", Set.of("view"),
          "approvals", Set.of("view", "create"),
          "reports", Set.of("view", "export")
      )),

      Map.entry("siteEngineer", Map.of(
          "projects", Set.of("view"),
          "site", Set.of("view", "create", "edit"),
          "materials", Set.of("view", "create"),
          "purchase", Set.of("view", "create"),
          "approvals", Set.of("view", "create"),
          "reports", Set.of("view", "export")
      )),

      Map.entry("storePurchaseOfficer", Map.of(
          "projects", Set.of("view"),
          "materials", Set.of("view", "create", "edit"),
          "purchase", Set.of("view", "create", "edit"),
          "approvals", Set.of("view", "create"),
          "reports", Set.of("view", "export")
      )),

      Map.entry("trainee", Map.of(
          "projects", Set.of("view"),
          "site", Set.of("view"),
          "reports", Set.of("view")
      )),

      Map.entry("employee", Map.of(
          "projects", Set.of("view"),
          "site", Set.of("view")
      )),

      Map.entry("client", Map.of(
          "projects", Set.of("view"),
          "site", Set.of("view"),
          "reports", Set.of("view", "export")
      ))
  );

  public boolean hasPermission(String role, String module, String action) {
    if (role == null || module == null || action == null) {
      return false;
    }

    return MATRIX.getOrDefault(role, Map.of())
        .getOrDefault(module, Set.of())
        .contains(action);
  }

  public Map<String, Set<String>> permissionsFor(String role) {
    return MATRIX.getOrDefault(role, Map.of());
  }

  public void requireRoleAssignmentAllowed(String actorRole, String newRole) {
    if (!MATRIX.containsKey(newRole)) {
      throw new IllegalArgumentException("Unsupported role: " + newRole);
    }

    int actorLevel = hierarchyLevel(actorRole);
    int newLevel = hierarchyLevel(newRole);

    if (actorLevel < 0 || newLevel < 0
        || newLevel >= actorLevel
        || "superAdmin".equals(newRole)) {
      throw new SecurityException(
          "You may only assign roles below your own access level"
      );
    }
  }

  public void requireRoleChangeAllowed(
      String actorId,
      String targetId,
      String actorRole,
      String currentRole,
      String newRole) {

    if (actorId == null || targetId == null || actorId.equals(targetId)) {
      throw new SecurityException("You cannot change your own role");
    }

    if (!MATRIX.containsKey(newRole)) {
      throw new IllegalArgumentException("Unsupported role: " + newRole);
    }

    if (currentRole.equals(newRole)) {
      throw new IllegalArgumentException("User already has this role");
    }

    int actorLevel = hierarchyLevel(actorRole);
    int currentLevel = hierarchyLevel(currentRole);
    int newLevel = hierarchyLevel(newRole);

    if (actorLevel < 0 || currentLevel < 0 || newLevel < 0
        || currentLevel >= actorLevel
        || newLevel >= actorLevel) {
      throw new SecurityException(
          "You may only change users and assign roles below your own access level"
      );
    }

    if ("superAdmin".equals(newRole)) {
      throw new SecurityException(
          "System Admin role cannot be assigned through this operation"
      );
    }
  }

  public int hierarchyLevel(String role) {
    if (role == null) {
      return -1;
    }

    return HIERARCHY.getOrDefault(role, -1);
  }

  public boolean isAtLeast(String role, String requiredRole) {
    return hierarchyLevel(role) >= hierarchyLevel(requiredRole);
  }

  public void requirePermission(String role, String module, String action) {
    if (!hasPermission(role, module, action)) {
      throw new SecurityException(
          "Role '" + role + "' lacks '" + action
              + "' permission on '" + module + "'"
      );
    }
  }
}
