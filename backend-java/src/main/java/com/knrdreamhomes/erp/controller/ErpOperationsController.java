package com.knrdreamhomes.erp.controller;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.service.ProjectService;
import com.knrdreamhomes.erp.service.RbacService;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/erp")
public class ErpOperationsController {
  private final JdbcTemplate jdbc;
  private final RbacService rbac;
  private final ProjectService projects;

  public ErpOperationsController(JdbcTemplate jdbc, RbacService rbac, ProjectService projects) {
    this.jdbc = jdbc;
    this.rbac = rbac;
    this.projects = projects;
  }

  private String actor(Authentication a) { return SecurityUtils.userId(a); }
  private String role(Authentication a) { return SecurityUtils.role(a); }
  private void require(Authentication a, String module, String action) {
    rbac.requirePermission(role(a), module, action);
  }
  private void projectAccess(String id, Authentication a) {
    projects.requireProjectAccess(id, actor(a), role(a));
  }
  private String text(Map<String,Object> b, String key, int max) {
    String v = Objects.toString(b.get(key), "").trim();
    if (v.isEmpty() || v.length() > max) throw new IllegalArgumentException(key + " is required (maximum " + max + " characters).");
    return v;
  }
  private String optional(Map<String,Object> b, String key, int max) {
    String v = Objects.toString(b.get(key), "").trim();
    if (v.length() > max) throw new IllegalArgumentException(key + " is too long.");
    return v.isEmpty() ? null : v;
  }
  private BigDecimal decimal(Map<String,Object> b, String key, boolean positive) {
    try {
      BigDecimal v = new BigDecimal(Objects.toString(b.get(key), ""));
      if (positive ? v.signum() <= 0 : v.signum() < 0) throw new Exception();
      if (v.scale() > 3 || v.precision() > 16) throw new Exception();
      return v;
    } catch (Exception e) { throw new IllegalArgumentException(key + (positive ? " must be greater than zero." : " must be non-negative.")); }
  }
  private LocalDate date(Map<String,Object> b, String key, boolean required) {
    String v = Objects.toString(b.get(key), "").trim();
    if (v.isEmpty() && !required) return null;
    try { return LocalDate.parse(v); }
    catch (Exception e) { throw new IllegalArgumentException(key + " must be a valid YYYY-MM-DD date."); }
  }
  private List<Map<String,Object>> rows(String sql, Object... args) {
    return jdbc.queryForList(sql, args);
  }
  private Map<String,Object> row(String sql, Object... args) {
    return jdbc.queryForMap(sql, args);
  }

  // 1. Employee training management
  @GetMapping("/training/courses")
  public List<Map<String,Object>> trainingCourses(Authentication a) {
    require(a, "hr", "view");
    return rows("SELECT * FROM training_courses ORDER BY active DESC,title");
  }
  @PostMapping("/training/courses")
  public ResponseEntity<Map<String,Object>> createTrainingCourse(@RequestBody Map<String,Object> b, Authentication a) {
    require(a, "hr", "create");
    Map<String,Object> saved = row("INSERT INTO training_courses(title,description,provider,duration_hours,mandatory,created_by) VALUES (?,?,?,?,?,?) RETURNING *",
        text(b,"title",160), optional(b,"description",2000), optional(b,"provider",160),
        decimal(b,"durationHours",false), Boolean.parseBoolean(Objects.toString(b.get("mandatory"),"false")), actor(a));
    return ResponseEntity.status(HttpStatus.CREATED).body(saved);
  }
  @GetMapping("/training/assignments")
  public List<Map<String,Object>> trainingAssignments(@RequestParam(required=false) String userId, Authentication a) {
    boolean hr = rbac.hasPermission(role(a),"hr","view");
    if (hr && (userId == null || userId.isBlank())) {
      return rows("SELECT r.*,c.title AS course_title,c.provider,c.duration_hours,u.full_name AS employee_name FROM employee_training_records r JOIN training_courses c ON c.id=r.course_id JOIN users u ON u.id=r.user_id ORDER BY r.created_at DESC");
    }
    String target = userId == null || userId.isBlank() ? actor(a) : userId;
    if (!hr && !target.equals(actor(a))) throw new SecurityException("You may only view your own training.");
    return rows("SELECT r.*,c.title AS course_title,c.provider,c.duration_hours,u.full_name AS employee_name FROM employee_training_records r JOIN training_courses c ON c.id=r.course_id JOIN users u ON u.id=r.user_id WHERE r.user_id=? ORDER BY r.created_at DESC", target);
  }
  @PostMapping("/training/assignments")
  public ResponseEntity<Map<String,Object>> assignTraining(@RequestBody Map<String,Object> b, Authentication a) {
    require(a,"hr","edit");
    long courseId = Long.parseLong(text(b,"courseId",20));
    String userId = text(b,"userId",20);
    LocalDate due = date(b,"dueDate",false);
    Map<String,Object> saved = row("INSERT INTO employee_training_records(course_id,user_id,assigned_by,due_date) VALUES (?,?,?,?) RETURNING *",
        courseId,userId,actor(a),due);
    return ResponseEntity.status(HttpStatus.CREATED).body(saved);
  }
  @PatchMapping("/training/assignments/{id}")
  public Map<String,Object> updateTraining(@PathVariable long id,@RequestBody Map<String,Object> b,Authentication a) {
    String status = text(b,"status",20).toUpperCase();
    if (!Set.of("ASSIGNED","IN_PROGRESS","COMPLETED","WAIVED").contains(status)) throw new IllegalArgumentException("Invalid training status.");
    Map<String,Object> current = row("SELECT * FROM employee_training_records WHERE id=?",id);
    if (!rbac.hasPermission(role(a),"hr","edit")) {
      if (!Objects.equals(current.get("user_id"),actor(a)) || !Set.of("IN_PROGRESS","COMPLETED").contains(status))
        throw new SecurityException("You may only update your own training progress.");
    }
    return row("UPDATE employee_training_records SET status=?,completed_at=CASE WHEN ?='COMPLETED' THEN NOW() WHEN ?='IN_PROGRESS' THEN NULL ELSE completed_at END,remarks=? WHERE id=? RETURNING *",
        status,status,status,optional(b,"remarks",500),id);
  }

  // 2. Purchase requests and approval
  @GetMapping("/purchase-requests")
  public List<Map<String,Object>> purchaseRequests(@RequestParam(required=false) String projectId,Authentication a) {
    require(a,"purchase","view");
    if (projectId == null || projectId.isBlank()) {
      if (!rbac.isAtLeast(role(a),"projectManager") && !Set.of("storePurchaseOfficer","siteEngineer").contains(role(a)))
        throw new SecurityException("Project filter is required.");
      return rows("SELECT pr.*,v.name AS vendor_name,p.name AS project_name,u.full_name AS requester_name FROM purchase_requests pr JOIN projects p ON p.id=pr.project_id JOIN users u ON u.id=pr.requested_by LEFT JOIN vendors v ON v.id=pr.vendor_id ORDER BY pr.created_at DESC");
    }
    projectAccess(projectId,a);
    return rows("SELECT pr.*,v.name AS vendor_name,p.name AS project_name,u.full_name AS requester_name FROM purchase_requests pr JOIN projects p ON p.id=pr.project_id JOIN users u ON u.id=pr.requested_by LEFT JOIN vendors v ON v.id=pr.vendor_id WHERE pr.project_id=? ORDER BY pr.created_at DESC",projectId);
  }
  @PostMapping("/purchase-requests")
  public ResponseEntity<Map<String,Object>> createPurchaseRequest(@RequestBody Map<String,Object> b,Authentication a) {
    require(a,"purchase","create");
    String projectId=text(b,"projectId",20); projectAccess(projectId,a);
    BigDecimal qty=decimal(b,"quantity",true), rate=decimal(b,"estimatedUnitCost",false);
    BigDecimal total=qty.multiply(rate).setScale(2,java.math.RoundingMode.HALF_UP);
    Map<String,Object> saved=row("INSERT INTO purchase_requests(project_id,vendor_id,requested_by,item_name,quantity,unit,estimated_unit_cost,estimated_total,needed_by,justification) VALUES (?,?,?,?,?,?,?,?,?,?) RETURNING *",
      projectId,b.get("vendorId")==null || b.get("vendorId").toString().isBlank()?null:Long.valueOf(b.get("vendorId").toString()),actor(a),text(b,"itemName",160),qty,text(b,"unit",30),rate,total,date(b,"neededBy",false),optional(b,"justification",1000));
    return ResponseEntity.status(HttpStatus.CREATED).body(saved);
  }
  @PatchMapping("/purchase-requests/{id}/review")
  public Map<String,Object> reviewPurchaseRequest(@PathVariable long id,@RequestBody Map<String,Object> b,Authentication a) {
    require(a,"purchase","approve");
    String requestProject = Objects.toString(row("SELECT project_id FROM purchase_requests WHERE id=?",id).get("project_id"));
    projectAccess(requestProject,a);
    String status=text(b,"status",20).toUpperCase();
    if (!Set.of("APPROVED","REJECTED").contains(status)) throw new IllegalArgumentException("Review status must be APPROVED or REJECTED.");
    if ("REJECTED".equals(status) && optional(b,"remarks",500)==null) throw new IllegalArgumentException("Rejection remarks are required.");
    return row("UPDATE purchase_requests SET status=?,reviewed_by=?,reviewed_at=NOW(),review_remarks=? WHERE id=? AND status='SUBMITTED' RETURNING *",
      status,actor(a),optional(b,"remarks",500),id);
  }
  @PatchMapping("/purchase-requests/{id}/status")
  public Map<String,Object> updatePurchaseStatus(@PathVariable long id,@RequestBody Map<String,Object> b,Authentication a) {
    require(a,"purchase","edit");
    String requestProject = Objects.toString(row("SELECT project_id FROM purchase_requests WHERE id=?",id).get("project_id"));
    projectAccess(requestProject,a);
    String status=text(b,"status",20).toUpperCase();
    if (!Set.of("ORDERED","RECEIVED","CANCELLED").contains(status)) throw new IllegalArgumentException("Invalid purchase request status.");
    return row("UPDATE purchase_requests SET status=? WHERE id=? AND status IN ('APPROVED','ORDERED') RETURNING *",status,id);
  }

  // 3. Vendor management
  @GetMapping("/vendors")
  public List<Map<String,Object>> vendors(Authentication a) { require(a,"purchase","view"); return rows("SELECT * FROM vendors ORDER BY name"); }
  @PostMapping("/vendors")
  public ResponseEntity<Map<String,Object>> createVendor(@RequestBody Map<String,Object> b,Authentication a) {
    require(a,"purchase","create");
    Map<String,Object> saved=row("INSERT INTO vendors(name,contact_person,phone,email,address,tax_reference,category,notes,created_by) VALUES (?,?,?,?,?,?,?,?,?) RETURNING *",
      text(b,"name",160),optional(b,"contactPerson",120),optional(b,"phone",30),optional(b,"email",160),optional(b,"address",500),optional(b,"taxReference",40),optional(b,"category",80),optional(b,"notes",1000),actor(a));
    return ResponseEntity.status(HttpStatus.CREATED).body(saved);
  }
  @PatchMapping("/vendors/{id}/status")
  public Map<String,Object> vendorStatus(@PathVariable long id,@RequestBody Map<String,Object> b,Authentication a) {
    require(a,"purchase","edit");
    String status=text(b,"status",20).toUpperCase();
    if (!Set.of("ACTIVE","INACTIVE","BLOCKED").contains(status)) throw new IllegalArgumentException("Invalid vendor status.");
    return row("UPDATE vendors SET status=? WHERE id=? RETURNING *",status,id);
  }

  // 4. Material consumption
  @GetMapping("/projects/{projectId}/consumption")
  public List<Map<String,Object>> consumption(@PathVariable String projectId,Authentication a) {
    require(a,"materials","view"); projectAccess(projectId,a);
    return rows("SELECT * FROM material_consumptions WHERE project_id=? ORDER BY consumed_on DESC,id DESC",projectId);
  }
  @PostMapping("/projects/{projectId}/consumption")
  public ResponseEntity<Map<String,Object>> recordConsumption(@PathVariable String projectId,@RequestBody Map<String,Object> b,Authentication a) {
    require(a,"materials","create"); projectAccess(projectId,a);
    Map<String,Object> saved=row("INSERT INTO material_consumptions(project_id,material_name,quantity,unit,unit_cost,stage_number,consumed_on,recorded_by,remarks) VALUES (?,?,?,?,?,?,?,?,?) RETURNING *",
      projectId,text(b,"materialName",120),decimal(b,"quantity",true),text(b,"unit",30),decimal(b,"unitCost",false),
      b.get("stageNumber")==null || b.get("stageNumber").toString().isBlank()?null:Integer.valueOf(b.get("stageNumber").toString()),date(b,"consumedOn",false)==null?LocalDate.now():date(b,"consumedOn",false),actor(a),optional(b,"remarks",500));
    return ResponseEntity.status(HttpStatus.CREATED).body(saved);
  }

  // 5. Equipment and maintenance
  @GetMapping("/equipment")
  public List<Map<String,Object>> equipment(@RequestParam(required=false) String projectId,Authentication a) {
    require(a,"site","view");
    if (projectId != null && !projectId.isBlank()) { projectAccess(projectId,a); return rows("SELECT * FROM equipment_assets WHERE project_id=? OR project_id IS NULL ORDER BY asset_name",projectId); }
    if (!rbac.isAtLeast(role(a),"projectManager")) throw new SecurityException("A project filter is required.");
    return rows("SELECT * FROM equipment_assets ORDER BY asset_name");
  }
  @PostMapping("/equipment")
  public ResponseEntity<Map<String,Object>> createEquipment(@RequestBody Map<String,Object> b,Authentication a) {
    require(a,"site","create");
    String projectId=optional(b,"projectId",20); if(projectId!=null) projectAccess(projectId,a);
    String condition=Objects.toString(b.getOrDefault("conditionStatus","GOOD")).toUpperCase();
    if(!Set.of("NEW","GOOD","FAIR","POOR","OUT_OF_SERVICE").contains(condition)) throw new IllegalArgumentException("Invalid equipment condition.");
    Map<String,Object> saved=row("INSERT INTO equipment_assets(project_id,asset_name,asset_code,category,serial_number,location,condition_status,acquired_on,next_maintenance_on,notes,created_by) VALUES (?,?,?,?,?,?,?,?,?,?,?) RETURNING *",
      projectId,text(b,"assetName",160),optional(b,"assetCode",60),optional(b,"category",80),optional(b,"serialNumber",100),optional(b,"location",160),condition,date(b,"acquiredOn",false),date(b,"nextMaintenanceOn",false),optional(b,"notes",500),actor(a));
    return ResponseEntity.status(HttpStatus.CREATED).body(saved);
  }
  @GetMapping("/equipment/{id}/maintenance")
  public List<Map<String,Object>> equipmentMaintenance(@PathVariable long id,Authentication a) {
    require(a,"site","view");
    return rows("SELECT m.* FROM equipment_maintenance m JOIN equipment_assets e ON e.id=m.equipment_id WHERE e.id=? ORDER BY m.maintenance_date DESC",id);
  }
  @PostMapping("/equipment/{id}/maintenance")
  public ResponseEntity<Map<String,Object>> addMaintenance(@PathVariable long id,@RequestBody Map<String,Object> b,Authentication a) {
    require(a,"site","create");
    Map<String,Object> asset = row("SELECT project_id FROM equipment_assets WHERE id=?",id);
    if (asset.get("project_id") != null) projectAccess(asset.get("project_id").toString(),a);
    Map<String,Object> saved=row("INSERT INTO equipment_maintenance(equipment_id,maintenance_date,maintenance_type,cost,performed_by,next_due_date,remarks,recorded_by) VALUES (?,?,?,?,?,?,?,?) RETURNING *",
      id,date(b,"maintenanceDate",false)==null?LocalDate.now():date(b,"maintenanceDate",false),text(b,"maintenanceType",80),decimal(b,"cost",false),optional(b,"performedBy",120),date(b,"nextDueDate",false),optional(b,"remarks",500),actor(a));
    return ResponseEntity.status(HttpStatus.CREATED).body(saved);
  }

  // 6. Site inspection scheduling
  @GetMapping("/projects/{projectId}/inspections")
  public List<Map<String,Object>> inspections(@PathVariable String projectId,Authentication a) {
    require(a,"site","view"); projectAccess(projectId,a);
    return rows("SELECT i.*,u.full_name AS inspector_name FROM site_inspections i LEFT JOIN users u ON u.id=i.inspector_id WHERE i.project_id=? ORDER BY i.scheduled_on DESC",projectId);
  }
  @PostMapping("/projects/{projectId}/inspections")
  public ResponseEntity<Map<String,Object>> scheduleInspection(@PathVariable String projectId,@RequestBody Map<String,Object> b,Authentication a) {
    require(a,"site","create"); projectAccess(projectId,a);
    Map<String,Object> saved=row("INSERT INTO site_inspections(project_id,title,inspection_type,scheduled_on,inspector_id,created_by) VALUES (?,?,?,?,?,?) RETURNING *",
      projectId,text(b,"title",160),text(b,"inspectionType",80),date(b,"scheduledOn",true),optional(b,"inspectorId",20),actor(a));
    return ResponseEntity.status(HttpStatus.CREATED).body(saved);
  }
  @PatchMapping("/inspections/{id}")
  public Map<String,Object> updateInspection(@PathVariable long id,@RequestBody Map<String,Object> b,Authentication a) {
    require(a,"site","edit");
    String inspectionProject = Objects.toString(row("SELECT project_id FROM site_inspections WHERE id=?",id).get("project_id"));
    projectAccess(inspectionProject,a);
    String status=text(b,"status",20).toUpperCase();
    if(!Set.of("SCHEDULED","IN_PROGRESS","PASSED","FAILED","FOLLOW_UP").contains(status)) throw new IllegalArgumentException("Invalid inspection status.");
    return row("UPDATE site_inspections SET status=?,findings=?,corrective_action=?,completed_at=CASE WHEN ? IN ('PASSED','FAILED','FOLLOW_UP') THEN NOW() ELSE NULL END WHERE id=? RETURNING *",
      status,optional(b,"findings",2000),optional(b,"correctiveAction",1000),status,id);
  }

  // 7. Supplier invoice and payment records
  @GetMapping("/invoices")
  public List<Map<String,Object>> invoices(@RequestParam(required=false) String projectId,Authentication a) {
    require(a,"finance","view");
    if(projectId==null||projectId.isBlank()) return rows("SELECT i.*,v.name AS vendor_name,p.name AS project_name FROM supplier_invoices i LEFT JOIN vendors v ON v.id=i.vendor_id LEFT JOIN projects p ON p.id=i.project_id ORDER BY i.due_date NULLS LAST");
    projectAccess(projectId,a);
    return rows("SELECT i.*,v.name AS vendor_name FROM supplier_invoices i LEFT JOIN vendors v ON v.id=i.vendor_id WHERE i.project_id=? ORDER BY i.due_date NULLS LAST",projectId);
  }
  @PostMapping("/invoices")
  public ResponseEntity<Map<String,Object>> createInvoice(@RequestBody Map<String,Object> b,Authentication a) {
    require(a,"finance","create");
    String projectId=optional(b,"projectId",20); if(projectId!=null) projectAccess(projectId,a);
    Map<String,Object> saved=row("INSERT INTO supplier_invoices(project_id,vendor_id,invoice_number,invoice_date,due_date,amount,notes,created_by) VALUES (?,?,?,?,?,?,?,?) RETURNING *",
      projectId,b.get("vendorId")==null || b.get("vendorId").toString().isBlank()?null:Long.valueOf(b.get("vendorId").toString()),text(b,"invoiceNumber",80),date(b,"invoiceDate",true),date(b,"dueDate",false),decimal(b,"amount",true),optional(b,"notes",500),actor(a));
    return ResponseEntity.status(HttpStatus.CREATED).body(saved);
  }
  @GetMapping("/invoices/{id}/payments")
  public List<Map<String,Object>> invoicePayments(@PathVariable long id,Authentication a) {
    require(a,"finance","view");
    Map<String,Object> invoice=row("SELECT project_id FROM supplier_invoices WHERE id=?",id);
    if(invoice.get("project_id")!=null) projectAccess(invoice.get("project_id").toString(),a);
    return rows("SELECT * FROM supplier_invoice_payments WHERE invoice_id=? ORDER BY payment_date DESC,id DESC",id);
  }

  @Transactional
  @PatchMapping("/invoices/{id}/payment")
  public Map<String,Object> recordInvoicePayment(@PathVariable long id,@RequestBody Map<String,Object> b,Authentication a) {
    require(a,"finance","edit");
    BigDecimal payment=decimal(b,"paymentAmount",true);
    Map<String,Object> invoice=row("SELECT * FROM supplier_invoices WHERE id=?",id);
    if(invoice.get("project_id")!=null) projectAccess(invoice.get("project_id").toString(),a);
    if(Set.of("CANCELLED","PAID").contains(invoice.get("status").toString()))
      throw new IllegalArgumentException("This invoice cannot accept another payment.");
    BigDecimal outstanding=new BigDecimal(invoice.get("amount").toString())
        .subtract(new BigDecimal(invoice.get("paid_amount").toString()));
    if(payment.compareTo(outstanding)>0) throw new IllegalArgumentException("Payment exceeds the outstanding invoice balance.");
    Map<String,Object> saved=row("UPDATE supplier_invoices SET paid_amount=paid_amount+?,status=CASE WHEN paid_amount+? >= amount THEN 'PAID' ELSE 'PART_PAID' END WHERE id=? RETURNING *",payment,payment,id);
    jdbc.update("INSERT INTO supplier_invoice_payments(invoice_id,amount,payment_date,reference,remarks,recorded_by) VALUES (?,?,?,?,?,?)",
        id,payment,date(b,"paymentDate",false)==null?LocalDate.now():date(b,"paymentDate",false),
        optional(b,"reference",120),optional(b,"remarks",500),actor(a));
    return saved;
  }

  // 8. Cash flow summary from recorded finance transactions and supplier invoices
  @GetMapping("/cash-flow")
  public Map<String,Object> cashFlow(@RequestParam String from,@RequestParam String to,Authentication a) {
    require(a,"finance","view");
    LocalDate start=LocalDate.parse(from),end=LocalDate.parse(to);
    if(start.isAfter(end)||start.plusYears(2).isBefore(end)) throw new IllegalArgumentException("Choose a date range up to two years.");
    Map<String,Object> tx=row("SELECT COALESCE(SUM(CASE WHEN is_income THEN amount ELSE 0 END),0) AS recorded_inflow,COALESCE(SUM(CASE WHEN NOT is_income THEN amount ELSE 0 END),0) AS recorded_outflow FROM finance_transactions WHERE txn_date BETWEEN ? AND ? AND LOWER(status)='approved'",start,end);
    Map<String,Object> inv=row("SELECT COALESCE(SUM(amount-paid_amount),0) AS outstanding_payables,COALESCE(SUM(CASE WHEN due_date<CURRENT_DATE AND status NOT IN ('PAID','CANCELLED') THEN amount-paid_amount ELSE 0 END),0) AS overdue_payables FROM supplier_invoices WHERE invoice_date<=? AND status NOT IN ('PAID','CANCELLED')",end);
    Map<String,Object> payments=row("SELECT COALESCE(SUM(amount),0) AS invoice_payment_outflow FROM supplier_invoice_payments WHERE payment_date BETWEEN ? AND ?",start,end);
    BigDecimal inflow=new BigDecimal(tx.get("recorded_inflow").toString());
    BigDecimal transactionOutflow=new BigDecimal(tx.get("recorded_outflow").toString());
    BigDecimal invoiceOutflow=new BigDecimal(payments.get("invoice_payment_outflow").toString());
    return Map.of("from",start.toString(),"to",end.toString(),"recordedInflow",inflow,"transactionOutflow",transactionOutflow,"invoicePaymentOutflow",invoiceOutflow,"netRecordedCashFlow",inflow.subtract(transactionOutflow).subtract(invoiceOutflow),"outstandingPayables",inv.get("outstanding_payables"),"overduePayables",inv.get("overdue_payables"),"note","Net cash flow includes approved finance transactions and separately logged supplier invoice payments. Do not also record the same invoice payment as a finance transaction.");
  }

  // 9. Project profitability view; contract value less recorded approved outflows and material consumption
  @GetMapping("/projects/{projectId}/profitability")
  public Map<String,Object> profitability(@PathVariable String projectId,Authentication a) {
    require(a,"finance","view"); projectAccess(projectId,a);
    Map<String,Object> project=row("SELECT id,name,contract_value,revised_contract_value FROM projects WHERE id=?",projectId);
    Map<String,Object> tx=row("SELECT COALESCE(SUM(amount),0) AS expense FROM finance_transactions WHERE project_id=? AND is_income=FALSE AND LOWER(status)='approved'",projectId);
    Map<String,Object> material=row("SELECT COALESCE(SUM(quantity*unit_cost),0) AS consumption_cost,COALESCE(SUM(quantity),0) AS consumed_quantity FROM material_consumptions WHERE project_id=?",projectId);
    BigDecimal revenue=new BigDecimal(Objects.toString(project.get("revised_contract_value"),"0"));
    if(revenue.signum()==0) revenue=new BigDecimal(Objects.toString(project.get("contract_value"),"0"));
    BigDecimal expenses=new BigDecimal(tx.get("expense").toString());
    BigDecimal consumption=new BigDecimal(material.get("consumption_cost").toString());
    BigDecimal margin=revenue.subtract(expenses).subtract(consumption);
    return Map.of("projectId",projectId,"projectName",project.get("name"),"contractRevenue",revenue,"recordedFinanceExpenses",expenses,"materialConsumptionCost",consumption,"estimatedProfit",margin,"profitMarginPercent",revenue.signum()==0?BigDecimal.ZERO:margin.multiply(BigDecimal.valueOf(100)).divide(revenue,2,java.math.RoundingMode.HALF_UP),"basis","Contract value less approved finance outflows and separately recorded material consumption. Avoid double-counting material costs in finance transactions.");
  }

  // 10. Cross-module ERP analytics summary
  @GetMapping("/analytics")
  public Map<String,Object> analytics(Authentication a) {
    require(a,"reports","view");
    Map<String,Object> p=row("SELECT COUNT(*) AS project_count,COUNT(*) FILTER (WHERE UPPER(status) NOT IN ('COMPLETED','CANCELLED')) AS active_projects FROM projects");
    Map<String,Object> t=row("SELECT COUNT(*) AS open_purchase_requests,COALESCE(SUM(estimated_total) FILTER (WHERE status='SUBMITTED'),0) AS pending_purchase_value FROM purchase_requests WHERE status='SUBMITTED'");
    Map<String,Object> f=row("SELECT COUNT(*) FILTER (WHERE status NOT IN ('PAID','CANCELLED')) AS unpaid_invoices,COALESCE(SUM(amount-paid_amount) FILTER (WHERE status NOT IN ('PAID','CANCELLED')),0) AS unpaid_invoice_value FROM supplier_invoices");
    Map<String,Object> s=row("SELECT COUNT(*) AS scheduled_inspections,COUNT(*) FILTER (WHERE status IN ('FAILED','FOLLOW_UP')) AS inspection_follow_ups FROM site_inspections WHERE scheduled_on>=CURRENT_DATE-30");
    Map<String,Object> m=row("SELECT COUNT(*) AS equipment_count,COUNT(*) FILTER (WHERE condition_status='OUT_OF_SERVICE') AS equipment_out_of_service FROM equipment_assets");
    Map<String,Object> h=row("SELECT COUNT(*) FILTER (WHERE status IN ('ASSIGNED','IN_PROGRESS')) AS training_incomplete FROM employee_training_records");
    return Map.of("projects",p,"procurement",t,"finance",f,"siteInspectionsLast30Days",s,"equipment",m,"training",h,"asOfDate",LocalDate.now().toString());
  }
}
