package com.knrdreamhomes.erp.config;

import com.knrdreamhomes.erp.repository.UserRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.CommandLineRunner;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.util.Map;

@Configuration
public class DataSeeder {

  private static final Logger log = LoggerFactory.getLogger(DataSeeder.class);

  @Bean
  @ConditionalOnProperty(name = "knr.seed.demo-passwords", havingValue = "true", matchIfMissing = true)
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
            log.info("Seeded BCrypt hash for demo user: {}", username);
          } else {
            log.debug("Password already set for user: {}", username);
          }
        }, () -> log.warn("Demo user not found in database: {}", username));
      }
    };
  }
}