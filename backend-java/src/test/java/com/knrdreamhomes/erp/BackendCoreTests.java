package com.knrdreamhomes.erp;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.knrdreamhomes.erp.config.JwtService;
import com.knrdreamhomes.erp.model.User;
import com.knrdreamhomes.erp.service.RbacService;
import io.jsonwebtoken.Claims;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.config.YamlPropertiesFactoryBean;
import org.springframework.core.io.ClassPathResource;

import java.util.Properties;

import static org.junit.jupiter.api.Assertions.*;

class BackendCoreTests {

  @Test
  void jwtRoundTripPreservesSubjectAndClaims() {
    JwtService jwt = new JwtService("test_secret_key_with_at_least_32_characters!!", 12);
    String token = jwt.generateToken("USR-002", "managingDirector", "EMP-MD");
    Claims claims = jwt.parseToken(token);

    assertEquals("USR-002", claims.getSubject());
    assertEquals("USR-002", claims.get("id", String.class));
    assertEquals("managingDirector", claims.get("role", String.class));
    assertEquals("EMP-MD", claims.get("employeeCode", String.class));
  }

  @Test
  void jwtRejectsShortSecret() {
    assertThrows(IllegalArgumentException.class, () -> new JwtService("too-short", 12));
  }

  @Test
  void rbacEnforcesRolesAndIncludesEmployee() {
    RbacService rbac = new RbacService();
    assertTrue(rbac.hasPermission("managingDirector", "finance", "approve"));
    assertTrue(rbac.hasPermission("managingDirector", "users", "create"));
    assertTrue(rbac.hasPermission("managingDirector", "users", "edit"));
    assertTrue(rbac.hasPermission("managingDirector", "hr", "approve"));
    assertTrue(rbac.hasPermission("hrAdmin", "hr", "view"));
    assertTrue(rbac.hasPermission("hrAdmin", "hr", "edit"));
    assertTrue(rbac.hasPermission("hrAdmin", "hr", "approve"));
    assertFalse(rbac.hasPermission("employee", "hr", "approve"));
    assertTrue(rbac.hasPermission("employee", "projects", "view"));
    assertFalse(rbac.hasPermission("employee", "finance", "create"));
    assertFalse(rbac.hasPermission("client", "users", "view"));
    assertTrue(rbac.hasPermission("client", "projects", "view"));
    assertFalse(rbac.hasPermission("client", "site", "create"));
    assertTrue(rbac.hasPermission("projectManager", "site", "create"));
    assertTrue(rbac.hasPermission("siteEngineer", "site", "create"));
    assertTrue(rbac.isAtLeast("projectManager", "siteEngineer"));
    assertFalse(rbac.isAtLeast("client", "employee"));
    assertThrows(SecurityException.class, () -> rbac.requirePermission("client", "users", "edit"));
  }

  @Test
  void roleChangesCannotSelfEscalateOrGrantEqualHigherRoles() {
    RbacService rbac = new RbacService();
    assertDoesNotThrow(() -> rbac.requireRoleChangeAllowed(
        "MD-1", "EMP-1", "managingDirector", "employee", "siteEngineer"));
    assertThrows(SecurityException.class, () -> rbac.requireRoleChangeAllowed(
        "MD-1", "MD-1", "managingDirector", "managingDirector", "employee"));
    assertThrows(SecurityException.class, () -> rbac.requireRoleChangeAllowed(
        "MD-1", "EMP-1", "managingDirector", "employee", "managingDirector"));
    assertThrows(SecurityException.class, () -> rbac.requireRoleChangeAllowed(
        "MD-1", "EMP-1", "managingDirector", "employee", "superAdmin"));
    assertThrows(IllegalArgumentException.class, () -> rbac.requireRoleChangeAllowed(
        "MD-1", "EMP-1", "managingDirector", "employee", "unknownRole"));
    assertTrue(rbac.permissionsFor("hrAdmin").get("hr").contains("approve"));
    assertTrue(rbac.hasPermission("projectManager", "projects", "view"));
    assertTrue(rbac.hasPermission("projectManager", "projects", "edit"));
    assertFalse(rbac.hasPermission("financeOfficer", "projects", "edit"));
    assertDoesNotThrow(() -> rbac.requireRoleAssignmentAllowed("managingDirector", "employee"));
    assertThrows(SecurityException.class,
        () -> rbac.requireRoleAssignmentAllowed("managingDirector", "superAdmin"));
    assertThrows(SecurityException.class,
        () -> rbac.requireRoleAssignmentAllowed("projectManager", "managingDirector"));
  }

  @Test
  void userJsonSerializationExcludesPasswordHash() throws Exception {
    User user = new User();
    user.setId("USR-001");
    user.setUsername("admin");
    user.setPasswordHash("$2a$10$secretHashValue");

    ObjectMapper mapper = new ObjectMapper().findAndRegisterModules();
    String json = mapper.writeValueAsString(user);
    assertFalse(json.contains("passwordHash"));
    assertFalse(json.contains("secretHashValue"));
    assertTrue(json.contains("admin"));
  }

  @Test
  void applicationYamlParsesCleanlyWithTopLevelLogging() {
    YamlPropertiesFactoryBean factory = new YamlPropertiesFactoryBean();
    factory.setResources(new ClassPathResource("application.yml"));
    Properties props = factory.getObject();
    assertNotNull(props);
    assertTrue(props.containsKey("server.port"));
    assertTrue(props.containsKey("logging.level.org.springframework.security"));
    assertFalse(props.containsKey("knr.upload.logging"));
  }
}
