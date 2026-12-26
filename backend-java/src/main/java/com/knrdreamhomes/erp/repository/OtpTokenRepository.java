package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.OtpToken;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface OtpTokenRepository extends JpaRepository<OtpToken, UUID> {
  List<OtpToken> findByUserId(String userId);
}