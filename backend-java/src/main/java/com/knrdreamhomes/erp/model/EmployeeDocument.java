package com.knrdreamhomes.erp.model;

import com.fasterxml.jackson.annotation.JsonIgnore;
import jakarta.persistence.*;
import java.time.LocalDateTime;
import java.time.LocalDate;

@Entity
@Table(name="employee_documents")
public class EmployeeDocument {
 @Id @GeneratedValue(strategy=GenerationType.IDENTITY) private Long id;
 @Column(name="user_id",nullable=false,length=20) private String userId;
 @Column(name="employee_name",nullable=false,length=120) private String employeeName;
 @Column(name="document_type",nullable=false,length=80) private String documentType;
 @Column(name="file_name",nullable=false,length=255) private String fileName;
 @Column(name="storage_key",nullable=false,length=80) private String storageKey;
 @Column(name="uploaded_by",nullable=false,length=20) private String uploadedBy;
 @Column(nullable=false,length=20) private String status="PENDING";
 @Column(length=500) private String remarks;
 @Column(name="uploaded_at",nullable=false) private LocalDateTime uploadedAt=LocalDateTime.now();
 @Column(name="expiry_date") private LocalDate expiryDate;
 public Long getId(){return id;} public String getUserId(){return userId;} public void setUserId(String v){userId=v;}
 public String getEmployeeName(){return employeeName;} public void setEmployeeName(String v){employeeName=v;}
 public String getDocumentType(){return documentType;} public void setDocumentType(String v){documentType=v;}
 public String getFileName(){return fileName;} public void setFileName(String v){fileName=v;}
 @JsonIgnore public String getStorageKey(){return storageKey;} public void setStorageKey(String v){storageKey=v;}
 public String getUploadedBy(){return uploadedBy;} public void setUploadedBy(String v){uploadedBy=v;}
 public String getStatus(){return status;} public void setStatus(String v){status=v;}
 public String getRemarks(){return remarks;} public void setRemarks(String v){remarks=v;}
 public LocalDateTime getUploadedAt(){return uploadedAt;}
 public LocalDate getExpiryDate(){return expiryDate;} public void setExpiryDate(LocalDate v){expiryDate=v;}
 @Transient public String getExpiryStatus(){if(expiryDate==null)return "NOT_SET";if(expiryDate.isBefore(LocalDate.now()))return "EXPIRED";if(!expiryDate.isAfter(LocalDate.now().plusDays(30)))return "EXPIRING_SOON";return "VALID";}
}