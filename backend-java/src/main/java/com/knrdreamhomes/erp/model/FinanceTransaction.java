package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.LocalDate;

@Entity
@Table(name = "finance_transactions")
public class FinanceTransaction {
  @Id
  @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Integer id;

  @Column(name = "project_id")
  private String projectId;

  private String title;
  private String note;
  private long amount;

  @Column(name = "is_income")
  private boolean income;

  @Column(name = "txn_date")
  private LocalDate txnDate = LocalDate.now();

  private String status = "approved";

  @Column(name = "created_by")
  private String createdBy;

  public Integer getId() { return id; }
  public void setId(Integer id) { this.id = id; }
  public String getProjectId() { return projectId; }
  public void setProjectId(String projectId) { this.projectId = projectId; }
  public String getTitle() { return title; }
  public void setTitle(String title) { this.title = title; }
  public String getNote() { return note; }
  public void setNote(String note) { this.note = note; }
  public long getAmount() { return amount; }
  public void setAmount(long amount) { this.amount = amount; }
  public boolean isIncome() { return income; }
  public void setIncome(boolean income) { this.income = income; }
  public LocalDate getTxnDate() { return txnDate; }
  public void setTxnDate(LocalDate txnDate) { this.txnDate = txnDate; }
  public String getStatus() { return status; }
  public void setStatus(String status) { this.status = status; }
  public String getCreatedBy() { return createdBy; }
  public void setCreatedBy(String createdBy) { this.createdBy = createdBy; }
}
