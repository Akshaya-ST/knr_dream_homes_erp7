package com.knrdreamhomes.erp.model;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "contractors")
public class Contractor {
  @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Long id;
  @Column(name = "company_name", nullable = false, length = 160)
  private String companyName;
  @Column(name = "contact_person", length = 120)
  private String contactPerson;
  @Column(length = 30)
  private String phone;
  @Column(length = 160)
  private String email;
  @Column(length = 100)
  private String trade;
  @Column(length = 500)
  private String address;
  @Column(nullable = false, length = 20)
  private String status = "ACTIVE";
  @Column(name = "created_by", length = 20)
  private String createdBy;
  @Column(name = "created_at", nullable = false)
  private LocalDateTime createdAt = LocalDateTime.now();

  public Long getId(){return id;} public void setId(Long v){id=v;}
  public String getCompanyName(){return companyName;} public void setCompanyName(String v){companyName=v;}
  public String getContactPerson(){return contactPerson;} public void setContactPerson(String v){contactPerson=v;}
  public String getPhone(){return phone;} public void setPhone(String v){phone=v;}
  public String getEmail(){return email;} public void setEmail(String v){email=v;}
  public String getTrade(){return trade;} public void setTrade(String v){trade=v;}
  public String getAddress(){return address;} public void setAddress(String v){address=v;}
  public String getStatus(){return status;} public void setStatus(String v){status=v;}
  public String getCreatedBy(){return createdBy;} public void setCreatedBy(String v){createdBy=v;}
  public LocalDateTime getCreatedAt(){return createdAt;} public void setCreatedAt(LocalDateTime v){createdAt=v;}
}
