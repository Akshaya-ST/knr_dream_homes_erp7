package com.knrdreamhomes.erp.service;

import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.stereotype.Service;

@Service
public class EmailService {

  private final JavaMailSender mailSender;

  public EmailService(JavaMailSender mailSender) {
    this.mailSender = mailSender;
  }

  public void sendWelcomeEmail(String to, String fullName, String username, String password) {
    try {
      SimpleMailMessage msg = new SimpleMailMessage();
      msg.setTo(to);
      msg.setSubject("Welcome to KNR Dream Homes ERP – Account Created");
      msg.setText(
          "Hello " + fullName + ",\n\n" +
          "Your account has been created.\n" +
          "Username: " + username + "\n" +
          "Password: " + password + "\n\n" +
          "An OTP will be emailed on your first login every 12 hours."
      );
      mailSender.send(msg);
    } catch (Exception e) {
      System.out.println("[EmailService] Welcome email skipped (SMTP not configured): " + e.getMessage());
    }
  }

  public void sendOtpEmail(String to, String otp) {
    try {
      SimpleMailMessage msg = new SimpleMailMessage();
      msg.setTo(to);
      msg.setSubject("KNR ERP Login OTP");
      msg.setText("Your 6-digit OTP is: " + otp + "\nValid for 10 minutes.");
      mailSender.send(msg);
    } catch (Exception e) {
      System.out.println("[EmailService] OTP email skipped (SMTP not configured): " + e.getMessage());
    }
  }
}