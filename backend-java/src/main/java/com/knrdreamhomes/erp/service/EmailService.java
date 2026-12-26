package com.knrdreamhomes.erp.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.mail.MailException;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.stereotype.Service;

@Service
public class EmailService {

  private static final Logger log = LoggerFactory.getLogger(EmailService.class);

  private final JavaMailSender mailSender;
  private final String fromAddress;

  public EmailService(
      JavaMailSender mailSender,
      @Value("${spring.mail.username:}") String fromAddress) {
    this.mailSender = mailSender;
    this.fromAddress = fromAddress == null ? "" : fromAddress.trim();
  }

  public void sendWelcomeEmail(String to, String fullName, String username, String password) {
    if (fromAddress.isEmpty() || fromAddress.equals("your_email@gmail.com")) {
      log.info("Welcome email skipped for {} (SMTP not configured)", username);
      return;
    }
    try {
      SimpleMailMessage msg = new SimpleMailMessage();
      msg.setFrom(fromAddress);
      msg.setTo(to);
      msg.setSubject("Welcome to KNR Dream Homes ERP - Account Created");
      msg.setText(
          "Hello " + fullName + ",\n\n"
              + "Your account has been created.\n"
              + "Username: " + username + "\n"
              + "Temporary Password: " + password + "\n\n"
              + "Please change your password after signing in.\n"
              + "An OTP will be emailed on your first login every 12 hours."
      );
      mailSender.send(msg);
    } catch (MailException e) {
      log.warn("Welcome email failed for {}: {}", username, e.getMessage());
    }
  }

  public void sendOtpEmail(String to, String otp) {
    if (fromAddress.isEmpty() || fromAddress.equals("your_email@gmail.com")) {
      log.info("OTP email skipped for {} (SMTP not configured)", to);
      return;
    }
    try {
      SimpleMailMessage msg = new SimpleMailMessage();
      msg.setFrom(fromAddress);
      msg.setTo(to);
      msg.setSubject("KNR ERP Login OTP");
      msg.setText("Your 6-digit OTP is: " + otp + "\nValid for 10 minutes.");
      mailSender.send(msg);
    } catch (MailException e) {
      log.warn("OTP email failed for {}: {}", to, e.getMessage());
    }
  }
}