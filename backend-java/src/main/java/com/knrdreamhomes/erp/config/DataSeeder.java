package com.knrdreamhomes.erp.config;

import com.knrdreamhomes.erp.repository.UserRepository;
import org.springframework.boot.CommandLineRunner;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.util.Map;

@Configuration
public class DataSeeder {

  @Bean
  public CommandLineRunner seedDemoPasswords(UserRepository users, PasswordEncoder encoder) {
    return args -> {
      Map<String, String> demoPasswords = Map.of(
          "admin", "Admin@123",
          "md", "Md@12345",
          "pm", "Pm@12345",
          "site", "Site@123",
          "stock", "Stock@123",
          "finance", "Fin@12345",
          "hr", "Hr@12345",
          "trainee", "Train@123",
          "client", "Client@123"
      );

      for (var entry : demoPasswords.entrySet()) {
        String username = entry.getKey();
        String plain = entry.getValue();

        users.findByIdentifier(username).ifPresentOrElse(user -> {
          String current = user.getPasswordHash();
          if (current == null
              || current.contains("REPLACE_WITH_BCRYPT_HASH")
              || current.startsWith("$2b$10$placeholder")) {
            user.setPasswordHash(encoder.encode(plain));
            users.save(user);
            System.out.println("✓ Seeded BCrypt hash for user: " + username);
          } else {
            System.out.println("• Password already set for user: " + username);
          }
        }, () -> System.out.println("⚠ Demo user not found: " + username));
      }
    };
  }
}