package com.knrdreamhomes.erp.service;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.time.LocalDateTime;
import java.util.HexFormat;
import java.util.Map;
import java.util.Random;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import com.knrdreamhomes.erp.config.JwtService;
import com.knrdreamhomes.erp.model.OtpToken;
import com.knrdreamhomes.erp.model.User;
import com.knrdreamhomes.erp.repository.OtpTokenRepository;
import com.knrdreamhomes.erp.repository.UserRepository;

@Service
public class AuthService {

  private final UserRepository users;
  private final OtpTokenRepository otpRepo;
  private final PasswordEncoder encoder;
  private final JwtService jwt;
  private final EmailService emailService;
  private final AuditService audit;

  @Value("${knr.otp.window-hours:12}")
  private long otpWindowHours;

  public AuthService(UserRepository users,
                     OtpTokenRepository otpRepo,
                     PasswordEncoder encoder,
                     JwtService jwt,
                     EmailService emailService,
                     AuditService audit) {
    this.users = users;
    this.otpRepo = otpRepo;
    this.encoder = encoder;
    this.jwt = jwt;
    this.emailService = emailService;
    this.audit = audit;
  }

  private User findByIdentifier(String identifier) {
    if (identifier == null || identifier.trim().isEmpty()) return null;
    String q = identifier.trim();
    return users.findAll().stream()
        .filter(u -> u.getEmployeeCode().equalsIgnoreCase(q)
            || u.getUsername().equalsIgnoreCase(q)
            || u.getEmail().equalsIgnoreCase(q)
            || (u.getMobile() != null && u.getMobile().equals(q)))
        .findFirst()
        .orElse(null);
  }

  public Map<String, Object> login(String identifier, String password, boolean clientPortal) {
    User user = findByIdentifier(identifier);
    if (user == null) throw new RuntimeException("Account not found");
    if (!user.isActive()) throw new RuntimeException("Account deactivated");

    boolean isClient = "client".equalsIgnoreCase(user.getRole());
    if (clientPortal && !isClient) throw new RuntimeException("Not a client account. Use Employee Login.");
    if (!clientPortal && isClient) throw new RuntimeException("Client accounts must use Client Login.");

    if (password == null || !encoder.matches(password, user.getPasswordHash())) {
      throw new RuntimeException("Invalid credentials");
    }

    boolean otpValid = user.getOtpVerifiedAt() != null
        && user.getOtpVerifiedAt().plusHours(otpWindowHours).isAfter(LocalDateTime.now());

    if (user.isMfaEnabled() && !otpValid) {
      String otp = String.format("%06d", new Random().nextInt(999999));

      OtpToken token = new OtpToken();
      token.setUserId(user.getId());
      token.setOtpHash(sha256(otp));
      token.setExpiresAt(LocalDateTime.now().plusMinutes(10));
      token.setUsed(false);
      otpRepo.save(token);

      // Temporary local testing log (remove in production)
      System.out.println("DEBUG OTP for " + user.getUsername() + ": " + otp);

      emailService.sendOtpEmail(user.getEmail(), otp);
      audit.log(user.getId(), user.getFullName(), "login", "OTP sent to email");

      return Map.of(
          "requiresOtp", true,
          "email", user.getEmail()
      );
    }

    String token = jwt.generateToken(user.getId(), user.getRole(), user.getEmployeeCode());
    audit.log(user.getId(), user.getFullName(), "login", "Password login");

    return Map.of(
        "requiresOtp", false,
        "token", token,
        "user", user
    );
  }

  public Map<String, Object> verifyOtp(String identifier, String otp) {
    User user = findByIdentifier(identifier);
    if (user == null) throw new RuntimeException("User not found");
    if (otp == null || otp.trim().isEmpty()) throw new RuntimeException("OTP is required");

    String hash = sha256(otp.trim());
    OtpToken match = otpRepo.findAll().stream()
        .filter(t -> t.getUserId().equals(user.getId())
            && t.getOtpHash().equals(hash)
            && !t.isUsed()
            && t.getExpiresAt().isAfter(LocalDateTime.now()))
        .findFirst()
        .orElse(null);

    if (match == null) throw new RuntimeException("Invalid or expired OTP");

    match.setUsed(true);
    otpRepo.save(match);

    user.setOtpVerifiedAt(LocalDateTime.now());
    users.save(user);

    String token = jwt.generateToken(user.getId(), user.getRole(), user.getEmployeeCode());
    audit.log(user.getId(), user.getFullName(), "login", "OTP verified");

    return Map.of(
        "token", token,
        "user", user
    );
  }

  private String sha256(String s) {
    try {
      var md = MessageDigest.getInstance("SHA-256");
      return HexFormat.of().formatHex(md.digest(s.getBytes(StandardCharsets.UTF_8)));
    } catch (Exception e) {
      throw new RuntimeException(e);
    }
  }
}