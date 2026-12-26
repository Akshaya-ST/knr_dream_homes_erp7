package com.knrdreamhomes.erp.service;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.LocalDateTime;
import java.util.HexFormat;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.NoSuchElementException;
import java.util.Objects;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.knrdreamhomes.erp.config.JwtService;
import com.knrdreamhomes.erp.model.OtpToken;
import com.knrdreamhomes.erp.model.User;
import com.knrdreamhomes.erp.repository.OtpTokenRepository;
import com.knrdreamhomes.erp.repository.UserRepository;

@Service
public class AuthService {

  private static final Logger log = LoggerFactory.getLogger(AuthService.class);
  private static final SecureRandom SECURE_RANDOM = new SecureRandom();

  private final UserRepository users;
  private final OtpTokenRepository otpRepo;
  private final PasswordEncoder encoder;
  private final JwtService jwt;
  private final EmailService emailService;
  private final AuditService audit;

  @Value("${knr.otp.window-hours:12}")
  private long otpWindowHours;

  @Value("${knr.otp.expiry-minutes:10}")
  private long otpExpiryMinutes;

  @Value("${knr.otp.debug-log:false}")
  private boolean otpDebugLog;

  @Value("${knr.otp.demo-enabled:false}")
  private boolean demoOtpEnabled;

  @Value("${knr.otp.demo-code:123456}")
  private String demoOtpCode;

  public AuthService(
      UserRepository users,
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
    if (identifier == null || identifier.trim().isEmpty()) {
      return null;
    }
    return users.findByIdentifier(identifier.trim()).orElse(null);
  }

  @Transactional
  public Map<String, Object> login(String identifier, String password, boolean clientPortal) {
    User user = findByIdentifier(identifier);
    if (user == null) {
      audit.log(null, identifier, "failedLogin", "Unknown account login attempt");
      throw new SecurityException("Invalid credentials");
    }
    if (!user.isActive()) {
      audit.log(user.getId(), user.getFullName(), "failedLogin", "Inactive account login attempt");
      throw new SecurityException("Account deactivated");
    }

    boolean isClient = "client".equalsIgnoreCase(user.getRole());
    if (clientPortal && !isClient) {
      audit.log(user.getId(), user.getFullName(), "accessDenied", "Non-client tried client portal");
      throw new SecurityException("Not a client account. Use Employee Login.");
    }
    if (!clientPortal && isClient) {
      audit.log(user.getId(), user.getFullName(), "accessDenied", "Client tried employee portal");
      throw new SecurityException("Client accounts must use Client Login.");
    }

    if (password == null || password.isEmpty() || !encoder.matches(password, user.getPasswordHash())) {
      audit.log(user.getId(), user.getFullName(), "failedLogin", "Invalid password");
      throw new SecurityException("Invalid credentials");
    }

    boolean otpValid = user.getOtpVerifiedAt() != null
        && user.getOtpVerifiedAt().plusHours(otpWindowHours).isAfter(LocalDateTime.now());

    if (user.isMfaEnabled() && !otpValid) {
      issueOtp(user);
      Map<String, Object> response = new LinkedHashMap<>();
      response.put("requiresOtp", true);
      response.put("email", user.getEmail());
      return response;
    }

    String token = jwt.generateToken(user.getId(), user.getRole(), user.getEmployeeCode());
    audit.log(user.getId(), user.getFullName(), "login", "Password login");

    Map<String, Object> response = new LinkedHashMap<>();
    response.put("requiresOtp", false);
    response.put("token", token);
    response.put("user", user);
    return response;
  }

  @Transactional
  public Map<String, Object> verifyOtp(String identifier, String otp) {
    User user = findByIdentifier(identifier);
    if (user == null) {
      throw new IllegalArgumentException("User not found");
    }
    if (!user.isActive()) {
      throw new SecurityException("Account deactivated");
    }
    if (otp == null || otp.trim().isEmpty()) {
      throw new IllegalArgumentException("OTP is required");
    }

    byte[] providedHash = sha256Bytes(otp.trim());
    LocalDateTime now = LocalDateTime.now();
    List<OtpToken> candidates = otpRepo.findByUserIdAndUsedFalseOrderByCreatedAtDesc(user.getId());

    OtpToken match = candidates.stream()
        .filter(t -> t.getExpiresAt().isAfter(now))
        .filter(t -> MessageDigest.isEqual(hexToBytes(t.getOtpHash()), providedHash))
        .findFirst()
        .orElse(null);

    if (match == null) {
      audit.log(user.getId(), user.getFullName(), "failedLogin", "Invalid or expired OTP");
      throw new IllegalArgumentException("Invalid or expired OTP");
    }

    match.setUsed(true);
    otpRepo.save(match);

    user.setOtpVerifiedAt(now);
    users.save(user);

    String token = jwt.generateToken(user.getId(), user.getRole(), user.getEmployeeCode());
    audit.log(user.getId(), user.getFullName(), "login", "OTP verified");

    Map<String, Object> response = new LinkedHashMap<>();
    response.put("token", token);
    response.put("user", user);
    return response;
  }

  @Transactional
  public Map<String, Object> resendOtp(String identifier) {
    User user = findByIdentifier(identifier);
    if (user == null) {
      throw new IllegalArgumentException("Account not found");
    }
    if (!user.isActive()) {
      throw new SecurityException("Account deactivated");
    }
    issueOtp(user);
    Map<String, Object> response = new LinkedHashMap<>();
    response.put("sent", true);
    response.put("email", user.getEmail());
    return response;
  }

  public void logout(String userId) {
    if (userId == null || userId.isBlank()) {
      return;
    }
    users.findById(Objects.requireNonNull(userId)).ifPresent(user ->
        audit.log(user.getId(), user.getFullName(), "logout", "User signed out"));
  }

  public User me(String userId) {
    String requiredUserId = Objects.requireNonNull(userId, "User id is required");
    return users.findById(requiredUserId)
        .orElseThrow(() -> new NoSuchElementException("User not found"));
  }

  private void issueOtp(User user) {
    List<OtpToken> previous = otpRepo.findByUserIdAndUsedFalseOrderByCreatedAtDesc(user.getId());
    for (OtpToken old : previous) {
      old.setUsed(true);
    }
    if (!previous.isEmpty()) {
      otpRepo.saveAll(previous);
    }

    String otp = demoOtpEnabled
        ? demoOtpCode
        : String.format("%06d", SECURE_RANDOM.nextInt(1_000_000));
    OtpToken token = new OtpToken();
    token.setUserId(user.getId());
    token.setOtpHash(HexFormat.of().formatHex(sha256Bytes(otp)));
    token.setExpiresAt(LocalDateTime.now().plusMinutes(otpExpiryMinutes));
    token.setUsed(false);
    otpRepo.save(token);

    if (otpDebugLog) {
      log.warn("DEBUG OTP for {}: {}", user.getUsername(), otp);
    }

    if (demoOtpEnabled) {
      audit.log(user.getId(), user.getFullName(), "login", "Development demo OTP issued");
    } else {
      emailService.sendOtpEmail(user.getEmail(), otp);
      audit.log(user.getId(), user.getFullName(), "login", "OTP sent to email");
    }
  }

  private byte[] sha256Bytes(String s) {
    try {
      MessageDigest md = MessageDigest.getInstance("SHA-256");
      return md.digest(s.getBytes(StandardCharsets.UTF_8));
    } catch (NoSuchAlgorithmException e) {
      throw new IllegalStateException("SHA-256 unavailable", e);
    }
  }

  private byte[] hexToBytes(String hex) {
    if (hex == null || hex.isEmpty()) {
      return new byte[0];
    }
    return HexFormat.of().parseHex(hex);
  }
}