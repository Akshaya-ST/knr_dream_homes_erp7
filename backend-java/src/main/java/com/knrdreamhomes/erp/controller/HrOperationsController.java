package com.knrdreamhomes.erp.controller;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.*;
import com.knrdreamhomes.erp.repository.*;
import com.knrdreamhomes.erp.service.ProjectDocumentStorageService;
import com.knrdreamhomes.erp.service.RbacService;
import java.io.IOException;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.*;
import org.springframework.core.io.Resource;
import org.springframework.http.*;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api/hr")
public class HrOperationsController {
 private final EmployeeShiftRepository shifts;
 private final EmployeePayrollRepository payroll;
 private final EmployeeSalaryStructureRepository salaryStructures;
 private final EmployeeDocumentRepository documents;
 private final EmployeeOnboardingRepository onboarding;
 private final UserRepository users;
 private final RbacService rbac;
 private final ProjectDocumentStorageService storage;
 public HrOperationsController(EmployeeShiftRepository shifts,EmployeePayrollRepository payroll,
   EmployeeSalaryStructureRepository salaryStructures, EmployeeDocumentRepository documents,EmployeeOnboardingRepository onboarding,UserRepository users,RbacService rbac,
   ProjectDocumentStorageService storage){
  this.shifts=shifts;this.payroll=payroll;this.salaryStructures=salaryStructures;this.documents=documents;this.onboarding=onboarding;this.users=users;this.rbac=rbac;this.storage=storage;
 }
 private String actor(Authentication a){return SecurityUtils.userId(a);}
 private String role(Authentication a){return SecurityUtils.role(a);}
 private void hrView(Authentication a){rbac.requirePermission(role(a),"hr","view");}
 private void hrEdit(Authentication a){rbac.requirePermission(role(a),"hr","edit");}
 private boolean isHr(Authentication a){return rbac.hasPermission(role(a),"hr","view");}
 private User user(String id){return users.findById(id).orElseThrow(()->new NoSuchElementException("Employee not found."));}
 private LocalDate date(Object v,String label){try{return LocalDate.parse(Objects.toString(v,""));}catch(Exception e){throw new IllegalArgumentException("Valid "+label+" date is required (YYYY-MM-DD).");}}
 private BigDecimal money(Object v,String label){try{BigDecimal n=new BigDecimal(Objects.toString(v,"0"));if(n.signum()<0||n.scale()>2)throw new Exception();return n;}catch(Exception e){throw new IllegalArgumentException(label+" must be a non-negative amount with up to 2 decimal places.");}}

 @GetMapping("/shifts")
 public Map<String,Object> listShifts(@RequestParam String from,@RequestParam String to,Authentication auth){
  LocalDate start=date(from,"from"),end=date(to,"to");if(start.isAfter(end)||start.plusDays(92).isBefore(end))throw new IllegalArgumentException("Choose a date range of up to 93 days.");
  List<EmployeeShift> rows=isHr(auth)?shifts.findByShiftDateBetweenOrderByShiftDateAsc(start,end):shifts.findByUserIdAndShiftDateBetweenOrderByShiftDateAsc(actor(auth),start,end);
  return Map.of("items",rows);
 }
 @PostMapping("/shifts")
 public ResponseEntity<EmployeeShift> createShift(@RequestBody Map<String,Object> b,Authentication auth){
  hrEdit(auth);String userId=Objects.toString(b.get("userId"),"").trim();User employee=user(userId);
  if(!employee.isActive())throw new IllegalArgumentException("Cannot schedule an inactive employee.");
  LocalDate d=date(b.get("shiftDate"),"shift");LocalTime start=LocalTime.parse(Objects.toString(b.get("startTime"),"")),end=LocalTime.parse(Objects.toString(b.get("endTime"),""));
  if(shifts.existsByUserIdAndShiftDate(userId,d))throw new IllegalArgumentException("This employee already has a shift on that date.");
  int pause=Integer.parseInt(Objects.toString(b.getOrDefault("breakMinutes",0)));if(pause<0||pause>240)throw new IllegalArgumentException("Break must be between 0 and 240 minutes.");
  EmployeeShift s=new EmployeeShift();s.setUserId(userId);s.setEmployeeName(employee.getFullName());s.setShiftName(required(b,"shiftName",80));s.setShiftDate(d);s.setStartTime(start);s.setEndTime(end);s.setBreakMinutes(pause);s.setNotes(Objects.toString(b.get("notes"),""));s.setCreatedBy(actor(auth));
  return ResponseEntity.status(HttpStatus.CREATED).body(shifts.save(s));
 }
 @DeleteMapping("/shifts/{id}")
 public ResponseEntity<Void> deleteShift(@PathVariable Long id,Authentication auth){hrEdit(auth);shifts.delete(shifts.findById(id).orElseThrow(()->new NoSuchElementException("Shift not found.")));return ResponseEntity.noContent().build();}


 @GetMapping("/salary-structures")
 public Map<String,Object> listSalaryStructures(Authentication auth){
  hrView(auth);
  return Map.of("items",salaryStructures.findAllByOrderByEmployeeNameAsc());
 }
 @PutMapping("/salary-structures/{userId}")
 public EmployeeSalaryStructure saveSalaryStructure(@PathVariable String userId,
   @RequestBody Map<String,Object> b,Authentication auth){
  hrEdit(auth);User employee=user(userId);
  if(!employee.isActive()||"client".equals(employee.getRole()))
   throw new IllegalArgumentException("Salary structures require an active employee account.");
  BigDecimal basic=money(b.get("basicPay"),"Basic pay");
  BigDecimal allowances=money(b.get("allowances"),"Allowances");
  BigDecimal deductions=money(b.get("deductions"),"Deductions");
  if(deductions.compareTo(basic.add(allowances))>0)
   throw new IllegalArgumentException("Default deductions cannot exceed gross salary.");
  EmployeeSalaryStructure row=salaryStructures.findByUserId(userId).orElseGet(EmployeeSalaryStructure::new);
  row.setUserId(userId);row.setEmployeeName(employee.getFullName());
  row.setBasicPay(basic);row.setAllowances(allowances);row.setDeductions(deductions);
  row.setEffectiveFrom(date(b.get("effectiveFrom"),"salary effective"));
  row.setUpdatedBy(actor(auth));row.setUpdatedAt(java.time.LocalDateTime.now());
  return salaryStructures.save(row);
 }
 @PostMapping("/payroll/generate")
 public ResponseEntity<EmployeePayroll> generatePayroll(@RequestBody Map<String,Object> b,Authentication auth){
  hrEdit(auth);
  String uid=Objects.toString(b.get("userId"),"").trim();
  User employee=user(uid);
  if(!employee.isActive()||"client".equals(employee.getRole()))
   throw new IllegalArgumentException("Payroll can only be generated for active employees.");
  String period=Objects.toString(b.get("payPeriod"),"");
  if(!period.matches("\\d{4}-(0[1-9]|1[0-2])"))
   throw new IllegalArgumentException("Pay period must use YYYY-MM format.");
  if(payroll.findByUserIdAndPayPeriod(uid,period).isPresent())
   throw new IllegalArgumentException("Payroll already exists for this employee and period.");
  EmployeeSalaryStructure structure=salaryStructures.findByUserId(uid)
      .orElseThrow(()->new IllegalArgumentException("Configure a salary structure before generating payroll."));
  LocalDate monthEnd=java.time.YearMonth.parse(period).atEndOfMonth();
  if(structure.getEffectiveFrom().isAfter(monthEnd))
   throw new IllegalArgumentException("Salary structure is not effective for this pay period.");
  BigDecimal basic=structure.getBasicPay();
  BigDecimal allowances=b.containsKey("allowances")?money(b.get("allowances"),"Allowances"):structure.getAllowances();
  BigDecimal deductions=b.containsKey("deductions")?money(b.get("deductions"),"Deductions"):structure.getDeductions();
  BigDecimal net=basic.add(allowances).subtract(deductions);
  if(net.signum()<0)throw new IllegalArgumentException("Deductions cannot exceed gross pay.");
  EmployeePayroll row=new EmployeePayroll();row.setUserId(uid);row.setEmployeeName(employee.getFullName());
  row.setPayPeriod(period);row.setBasicPay(basic);row.setAllowances(allowances);
  row.setDeductions(deductions);row.setNetPay(net);row.setStatus("DRAFT");
  row.setRemarks(Objects.toString(b.get("remarks"),"Generated from salary structure."));
  row.setCreatedBy(actor(auth));
  return ResponseEntity.status(HttpStatus.CREATED).body(payroll.save(row));
 }
 @GetMapping("/payroll/{id}/payslip")
 public Map<String,Object> payslip(@PathVariable Long id,Authentication auth){
  EmployeePayroll row=payroll.findById(id).orElseThrow(()->new NoSuchElementException("Payroll record not found."));
  if(!row.getUserId().equals(actor(auth)))hrView(auth);
  Map<String,Object> slip=new LinkedHashMap<>();
  slip.put("company","KNR Dream Homes");slip.put("employeeName",row.getEmployeeName());
  slip.put("employeeId",row.getUserId());slip.put("payPeriod",row.getPayPeriod());
  slip.put("basicPay",row.getBasicPay());slip.put("allowances",row.getAllowances());
  slip.put("deductions",row.getDeductions());slip.put("grossPay",row.getBasicPay().add(row.getAllowances()));
  slip.put("netPay",row.getNetPay());slip.put("status",row.getStatus());
  slip.put("paymentDate",row.getPaymentDate()==null?"":row.getPaymentDate().toString());
  slip.put("remarks",row.getRemarks()==null?"":row.getRemarks());
  return slip;
 }
 @GetMapping("/payroll")
 public Map<String,Object> listPayroll(Authentication auth){List<EmployeePayroll> rows=isHr(auth)?payroll.findAllByOrderByPayPeriodDesc():payroll.findByUserIdOrderByPayPeriodDesc(actor(auth));return Map.of("items",rows);}
 @PostMapping("/payroll")
 public ResponseEntity<EmployeePayroll> createPayroll(@RequestBody Map<String,Object>b,Authentication auth){
  hrEdit(auth);String uid=Objects.toString(b.get("userId"),"");User employee=user(uid);if(!employee.isActive())throw new IllegalArgumentException("Cannot create payroll for an inactive employee.");
  String period=Objects.toString(b.get("payPeriod"),"");if(!period.matches("\\d{4}-(0[1-9]|1[0-2])"))throw new IllegalArgumentException("Pay period must use YYYY-MM format.");
  BigDecimal basic=money(b.get("basicPay"),"Basic pay"),allow=money(b.get("allowances"),"Allowances"),ded=money(b.get("deductions"),"Deductions");
  BigDecimal net=basic.add(allow).subtract(ded);if(net.signum()<0)throw new IllegalArgumentException("Deductions cannot exceed gross pay.");
  EmployeePayroll p=new EmployeePayroll();p.setUserId(uid);p.setEmployeeName(employee.getFullName());p.setPayPeriod(period);p.setBasicPay(basic);p.setAllowances(allow);p.setDeductions(ded);p.setNetPay(net);p.setStatus("DRAFT");p.setRemarks(Objects.toString(b.get("remarks"),""));p.setCreatedBy(actor(auth));
  return ResponseEntity.status(HttpStatus.CREATED).body(payroll.save(p));
 }
 @PatchMapping("/payroll/{id}/status")
 public EmployeePayroll payrollStatus(@PathVariable Long id,@RequestBody Map<String,Object>b,Authentication auth){
  hrEdit(auth);EmployeePayroll p=payroll.findById(id).orElseThrow(()->new NoSuchElementException("Payroll record not found."));
  String status=Objects.toString(b.get("status"),"").toUpperCase(Locale.ROOT);if(!List.of("APPROVED","PAID","CANCELLED").contains(status))throw new IllegalArgumentException("Status must be APPROVED, PAID or CANCELLED.");
  if("PAID".equals(status)&&!"APPROVED".equals(p.getStatus()))throw new IllegalArgumentException("Only approved payroll can be marked paid.");
  if("CANCELLED".equals(status)&&"PAID".equals(p.getStatus()))throw new IllegalArgumentException("Paid payroll cannot be cancelled.");
  if("APPROVED".equals(status)&&!"DRAFT".equals(p.getStatus()))throw new IllegalArgumentException("Only draft payroll can be approved.");
  p.setStatus(status);if("PAID".equals(status))p.setPaymentDate(LocalDate.now());return payroll.save(p);
 }

 @GetMapping("/documents")
 public Map<String,Object> listDocuments(@RequestParam(required=false) String userId,Authentication auth){
  if(isHr(auth)) {
   return Map.of("items", userId==null||userId.isBlank()
       ? documents.findAllByOrderByUploadedAtDesc()
       : documents.findByUserIdOrderByUploadedAtDesc(userId));
  }
  String target=actor(auth);
  if(userId!=null&&!userId.isBlank()&&!target.equals(userId))
   throw new SecurityException("Employees may only view their own documents.");
  return Map.of("items",documents.findByUserIdOrderByUploadedAtDesc(target));
 }
 @PostMapping(value="/documents",consumes=MediaType.MULTIPART_FORM_DATA_VALUE)
 public ResponseEntity<EmployeeDocument> uploadDocument(@RequestParam("file") MultipartFile file,
   @RequestParam("documentType") String type,@RequestParam(required=false) String userId,Authentication auth)throws IOException{
  String target=userId==null||userId.isBlank()?actor(auth):userId;if(!target.equals(actor(auth)))hrEdit(auth);
  if(type==null||type.isBlank()||type.length()>80)throw new IllegalArgumentException("Document type is required (maximum 80 characters).");
  User employee=user(target);ProjectDocumentStorageService.StoredDocument stored=storage.store(target,file);
  EmployeeDocument d=new EmployeeDocument();d.setUserId(target);d.setEmployeeName(employee.getFullName());d.setDocumentType(type.trim());d.setFileName(stored.originalName());d.setStorageKey(stored.storageKey());d.setUploadedBy(actor(auth));return ResponseEntity.status(HttpStatus.CREATED).body(documents.save(d));
 }
 @GetMapping("/documents/{id}/download")
 public ResponseEntity<Resource> downloadDocument(@PathVariable Long id,Authentication auth)throws IOException{
  EmployeeDocument d=documents.findById(id).orElseThrow(()->new NoSuchElementException("Document not found."));
  if(!d.getUserId().equals(actor(auth)))hrView(auth);
  Resource resource=storage.load(d.getUserId(),d.getStorageKey());
  return ResponseEntity.ok().contentType(MediaType.parseMediaType(storage.contentType(d.getStorageKey())))
   .header(HttpHeaders.CONTENT_DISPOSITION,ContentDisposition.attachment().filename(d.getFileName()).build().toString())
   .header(HttpHeaders.CACHE_CONTROL,"no-store").body(resource);
 }

 @PatchMapping("/documents/{id}/expiry")
 public EmployeeDocument updateDocumentExpiry(@PathVariable Long id,
   @RequestBody Map<String,Object> body,Authentication auth){
  hrEdit(auth);
  EmployeeDocument d=documents.findById(id).orElseThrow(()->new NoSuchElementException("Document not found."));
  Object raw=body.get("expiryDate");
  if(raw==null||raw.toString().isBlank()) d.setExpiryDate(null);
  else {
   LocalDate expiry=date(raw,"document expiry");
   if(expiry.isBefore(d.getUploadedAt().toLocalDate()))
    throw new IllegalArgumentException("Expiry date cannot be earlier than the upload date.");
   d.setExpiryDate(expiry);
  }
  return documents.save(d);
 }
 @PatchMapping("/documents/{id}/review")
 public EmployeeDocument reviewDocument(@PathVariable Long id,@RequestBody Map<String,Object>b,Authentication auth){
  hrEdit(auth);EmployeeDocument d=documents.findById(id).orElseThrow(()->new NoSuchElementException("Document not found."));
  String status=Objects.toString(b.get("status"),"").toUpperCase(Locale.ROOT);if(!List.of("VERIFIED","REJECTED","PENDING").contains(status))throw new IllegalArgumentException("Invalid document review status.");
  String remarks=Objects.toString(b.get("remarks"),"");if(remarks.length()>500)throw new IllegalArgumentException("Remarks must be 500 characters or fewer.");
  d.setStatus(status);d.setRemarks(remarks);return documents.save(d);
 }
 private String required(Map<String,Object>b,String key,int max){String v=Objects.toString(b.get(key),"").trim();if(v.isEmpty()||v.length()>max)throw new IllegalArgumentException(key+" is required and must be at most "+max+" characters.");return v;}

 @GetMapping("/onboarding")
 public Map<String,Object> listOnboarding(Authentication auth){
  hrView(auth);
  return Map.of("items",onboarding.findAllByOrderByUpdatedAtDesc());
 }

 @PatchMapping("/onboarding/{userId}")
 public EmployeeOnboarding saveOnboarding(@PathVariable String userId,
   @RequestBody Map<String,Object> body,Authentication auth){
  hrEdit(auth);
  User employee=user(userId);
  if("client".equals(employee.getRole())) throw new IllegalArgumentException("Client accounts cannot be onboarded as employees.");
  LocalDate startDate=date(body.get("startDate"),"employment start");
  String type=Objects.toString(body.get("employmentType"),"").trim().toUpperCase(Locale.ROOT);
  if(!Set.of("FULL_TIME","PART_TIME","CONTRACT","INTERN").contains(type))
   throw new IllegalArgumentException("Choose a valid employment type.");
  EmployeeOnboarding row=onboarding.findByUserId(userId).orElseGet(EmployeeOnboarding::new);
  boolean isNew=row.getId()==null;
  row.setUserId(userId);
  row.setEmployeeName(employee.getFullName());
  row.setStartDate(startDate);
  row.setEmploymentType(type);
  row.setIdentityVerified(Boolean.TRUE.equals(body.get("identityVerified")));
  row.setAddressVerified(Boolean.TRUE.equals(body.get("addressVerified")));
  row.setEducationVerified(Boolean.TRUE.equals(body.get("educationVerified")));
  row.setBankDetailsCollected(Boolean.TRUE.equals(body.get("bankDetailsCollected")));
  row.setPolicyAcknowledged(Boolean.TRUE.equals(body.get("policyAcknowledged")));
  row.setOrientationCompleted(Boolean.TRUE.equals(body.get("orientationCompleted")));
  row.setEquipmentIssued(Boolean.TRUE.equals(body.get("equipmentIssued")));
  row.setNotes(Objects.toString(body.get("notes"),"").trim());
  boolean complete=row.isIdentityVerified()&&row.isAddressVerified()&&row.isEducationVerified()
    &&row.isBankDetailsCollected()&&row.isPolicyAcknowledged()
    &&row.isOrientationCompleted()&&row.isEquipmentIssued();
  row.setStatus(complete?"COMPLETED":"IN_PROGRESS");
  String actorId=actor(auth);
  if(isNew) row.setCreatedBy(actorId);
  row.setUpdatedBy(actorId);
  row.setUpdatedAt(java.time.LocalDateTime.now());
  return onboarding.save(row);
 }
}
