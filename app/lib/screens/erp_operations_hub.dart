import 'package:flutter/material.dart';
import '../data/app_state.dart';
import '../models/models.dart';

class ErpOperationsHub extends StatefulWidget {
  const ErpOperationsHub({super.key});
  @override
  State<ErpOperationsHub> createState() => _ErpOperationsHubState();
}

class _ErpOperationsHubState extends State<ErpOperationsHub>
    with SingleTickerProviderStateMixin {
  late final TabController tabs;
  String? projectId;
  bool loading = false;
  String? error;
  List<Map<String,dynamic>> projects = [];
  List<Map<String,dynamic>> items = [];
  Map<String,dynamic> summary = {};
  List<Map<String,dynamic>> courses = [];
  List<Map<String,dynamic>> employees = [];

  static const labels = [
    'Training','Purchase','Vendors','Consumption','Equipment',
    'Inspections','Invoices','Cash Flow','Profitability','Analytics','Contractors'
  ];

  @override
  void initState() {
    super.initState();
    tabs = TabController(length: labels.length, vsync: this)
      ..addListener(() { if (!tabs.indexIsChanging) _loadTab(); });
    _initialise();
  }

  @override
  void dispose() { tabs.dispose(); super.dispose(); }

  Future<void> _initialise() async {
    setState(() { loading = true; error = null; });
    try {
      projects = await appState.api.listProjects();
      if (projects.isNotEmpty) projectId = projects.first['id']?.toString();
      if (!mounted) return;
      setState(() {});
      await _loadTab();
    } catch (e) {
      if (!mounted) return;
      setState(() { error = e.toString(); loading = false; });
    }
  }

  Future<void> _loadTab() async {
    if (!mounted) return;
    setState(() { loading = true; error = null; items = []; summary = {}; });
    try {
      final api = appState.api;
      switch (tabs.index) {
        case 0:
          items = await api.listTrainingAssignments();
          try { courses = await api.listTrainingCourses(); } catch (_) { courses = []; }
          break;
        case 1:
          if (projectId == null) throw Exception('Select a project first.');
          items = await api.listPurchaseRequests(projectId: projectId);
          break;
        case 2: items = await api.listVendors(); break;
        case 3:
          if (projectId == null) throw Exception('Select a project first.');
          items = await api.listMaterialConsumption(projectId!);
          break;
        case 4: items = await api.listEquipment(projectId: projectId); break;
        case 5:
          if (projectId == null) throw Exception('Select a project first.');
          items = await api.listSiteInspections(projectId!);
          break;
        case 6: items = await api.listSupplierInvoices(projectId: projectId); break;
        case 7:
          final now = DateTime.now();
          summary = await api.getCashFlowSummary(DateTime(now.year,now.month,1),now);
          break;
        case 8:
          if (projectId == null) throw Exception('Select a project first.');
          summary = await api.getProjectProfitability(projectId!);
          break;
        case 9: summary = await api.getErpAnalytics(); break;
        case 10:
          items = await api.listContractors();
          if (projectId != null) {
            final assignments = await api.listProjectContractors(projectId!);
            final byContractor = <String, Map<String,dynamic>>{
              for (final a in assignments) a['contractorId'].toString(): a,
            };
            for (final contractor in items) {
              final assignment = byContractor[contractor['id'].toString()];
              contractor['projectAssignmentId'] = assignment?['id'];
              contractor['projectAssignmentStatus'] = assignment?['status'];
            }
          }
          break;
      }
      if (!mounted) return;
      setState(() { loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { loading = false; error = e.toString(); });
    }
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<Map<String,String>?> _form(String title, List<String> fields) async {
    final controllers = {for (final f in fields) f: TextEditingController()};
    Map<String,String>? result;
    await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: Text(title),
      content: SizedBox(width: 440, child: SingleChildScrollView(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: fields.map((f) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TextField(controller: controllers[f],
            decoration: InputDecoration(labelText: f, border: const OutlineInputBorder()),
          ),
        )).toList(),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () {
          final values = {for (final f in fields) f: controllers[f]!.text.trim()};
          final empty = values.entries.where((e) => e.value.isEmpty && !e.key.toLowerCase().contains('optional')).map((e) => e.key).toList();
          if (empty.isNotEmpty) {
            ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('Enter: ${empty.join(', ')}')));
            return;
          }
          result = values;
          Navigator.pop(ctx);
        }, child: const Text('Save')),
      ],
    ));
    for (final c in controllers.values) { c.dispose(); }
    return result;
  }

  Future<void> _add() async {
    try {
      final api = appState.api;
      final p = projectId;
      switch (tabs.index) {
        case 0:
          if (courses.isEmpty) {
            final f = await _form('Create training course',['title','description (optional)','provider (optional)','durationHours','mandatory (true/false)']);
            if (f == null) return;
            await api.createTrainingCourse({'title':f['title'],'description':f['description (optional)'],'provider':f['provider (optional)'],'durationHours':f['durationHours'],'mandatory':f['mandatory (true/false)'] == 'true'});
          } else {
            final f = await _form('Assign training',['courseId','employeeUserId','dueDate (YYYY-MM-DD optional)']);
            if (f == null) return;
            await api.assignTraining({'courseId':f['courseId'],'userId':f['employeeUserId'],'dueDate':f['dueDate (YYYY-MM-DD optional)']});
          }
          break;
        case 1:
          if (p == null) throw Exception('Select a project first.');
          final f = await _form('New purchase request',['itemName','quantity','unit','estimatedUnitCost','neededBy (YYYY-MM-DD optional)','justification (optional)']);
          if (f == null) return;
          await api.createPurchaseRequest({'projectId':p,'itemName':f['itemName'],'quantity':f['quantity'],'unit':f['unit'],'estimatedUnitCost':f['estimatedUnitCost'],'neededBy':f['neededBy (YYYY-MM-DD optional)'],'justification':f['justification (optional)']});
          break;
        case 2:
          final f = await _form('Add vendor',['name','contactPerson (optional)','phone (optional)','email (optional)','category (optional)','address (optional)','taxReference (optional)']);
          if (f == null) return;
          await api.createVendor({'name':f['name'],'contactPerson':f['contactPerson (optional)'],'phone':f['phone (optional)'],'email':f['email (optional)'],'category':f['category (optional)'],'address':f['address (optional)'],'taxReference':f['taxReference (optional)']});
          break;
        case 3:
          if (p == null) throw Exception('Select a project first.');
          final f = await _form('Record material consumption',['materialName','quantity','unit','unitCost','consumedOn (YYYY-MM-DD optional)','stageNumber (optional)','remarks (optional)']);
          if (f == null) return;
          await api.recordMaterialConsumption(p,{'materialName':f['materialName'],'quantity':f['quantity'],'unit':f['unit'],'unitCost':f['unitCost'],'consumedOn':f['consumedOn (YYYY-MM-DD optional)'],'stageNumber':f['stageNumber (optional)'],'remarks':f['remarks (optional)']});
          break;
        case 4:
          final f = await _form('Register equipment',['assetName','assetCode (optional)','category (optional)','serialNumber (optional)','location (optional)','conditionStatus (NEW/GOOD/FAIR/POOR/OUT_OF_SERVICE)']);
          if (f == null) return;
          await api.createEquipment({'projectId':p,'assetName':f['assetName'],'assetCode':f['assetCode (optional)'],'category':f['category (optional)'],'serialNumber':f['serialNumber (optional)'],'location':f['location (optional)'],'conditionStatus':f['conditionStatus (NEW/GOOD/FAIR/POOR/OUT_OF_SERVICE)']});
          break;
        case 5:
          if (p == null) throw Exception('Select a project first.');
          final f = await _form('Schedule site inspection',['title','inspectionType','scheduledOn (YYYY-MM-DD)','inspectorId (optional)']);
          if (f == null) return;
          await api.scheduleSiteInspection(p,{'title':f['title'],'inspectionType':f['inspectionType'],'scheduledOn':f['scheduledOn (YYYY-MM-DD)'],'inspectorId':f['inspectorId (optional)']});
          break;
        case 10:
          final f = await _form('Register contractor',['companyName','contactPerson (optional)','phone (optional)','email (optional)','trade (optional)','address (optional)']);
          if (f == null) return;
          await api.createContractor({'companyName':f['companyName'],'contactPerson':f['contactPerson (optional)'],'phone':f['phone (optional)'],'email':f['email (optional)'],'trade':f['trade (optional)'],'address':f['address (optional)']});
          break;
        case 6:
          final f = await _form('Record supplier invoice',['invoiceNumber','invoiceDate (YYYY-MM-DD)','dueDate (YYYY-MM-DD optional)','amount','vendorId (optional)']);
          if (f == null) return;
          await api.createSupplierInvoice({'projectId':p,'invoiceNumber':f['invoiceNumber'],'invoiceDate':f['invoiceDate (YYYY-MM-DD)'],'dueDate':f['dueDate (YYYY-MM-DD optional)'],'amount':f['amount'],'vendorId':f['vendorId (optional)']});
          break;
        default: return;
      }
      _message('Saved successfully.');
      await _loadTab();
    } catch (e) { _message(e.toString()); }
  }

  Future<void> _action(Map<String,dynamic> item, String action) async {
    try {
      final id = int.parse(item['id'].toString());
      switch (tabs.index) {
        case 0:
          await appState.api.updateTrainingStatus(id,action);
          break;
        case 1:
          if (action == 'APPROVED' || action == 'REJECTED') {
            String? remarks;
            if (action == 'REJECTED') {
              final f = await _form('Rejection reason',['remarks']);
              if (f == null) return;
              remarks = f['remarks'];
            }
            await appState.api.reviewPurchaseRequest(id,action,remarks:remarks);
          } else {
            await appState.api.updatePurchaseRequestStatus(id,action);
          }
          break;
        case 2: await appState.api.updateVendorStatus(id,action); break;
        case 4:
          final f = await _form('Record equipment maintenance',['maintenanceType','maintenanceDate (YYYY-MM-DD optional)','cost','performedBy (optional)','nextDueDate (YYYY-MM-DD optional)','remarks (optional)']);
          if (f == null) return;
          await appState.api.addEquipmentMaintenance(id,{'maintenanceType':f['maintenanceType'],'maintenanceDate':f['maintenanceDate (YYYY-MM-DD optional)'],'cost':f['cost'],'performedBy':f['performedBy (optional)'],'nextDueDate':f['nextDueDate (YYYY-MM-DD optional)'],'remarks':f['remarks (optional)']});
          break;
        case 5:
          await appState.api.updateSiteInspection(id,{'status':action});
          break;
        case 10:
          if (action.startsWith('ASSIGNMENT_')) {
            if (projectId == null || item['projectAssignmentId'] == null) {
              throw Exception('Select a project with an existing contractor assignment.');
            }
            await appState.api.updateProjectContractorStatus(
              projectId!, int.parse(item['projectAssignmentId'].toString()),
              action.substring('ASSIGNMENT_'.length));
          } else if (action == 'ASSIGN') {
            if (projectId == null) throw Exception('Select a project first.');
            final f = await _form('Assign contractor to project',['workScope','contractReference (optional)','agreedAmount','startDate (YYYY-MM-DD optional)','endDate (YYYY-MM-DD optional)','notes (optional)']);
            if (f == null) return;
            await appState.api.assignContractorToProject(projectId!, {'contractorId':id,'workScope':f['workScope'],'contractReference':f['contractReference (optional)'],'agreedAmount':((f['agreedAmount'] as String?) ?? '').trim().isEmpty ? '0' : (f['agreedAmount'] as String).trim(),'startDate':f['startDate (YYYY-MM-DD optional)'],'endDate':f['endDate (YYYY-MM-DD optional)'],'notes':f['notes (optional)']});
          } else {
            await appState.api.updateContractorStatus(id, action);
          }
          break;
        case 6:
          final f = await _form('Record invoice payment',['paymentAmount']);
          if (f == null) return;
          await appState.api.recordSupplierInvoicePayment(id,num.parse(f['paymentAmount']!));
          break;
      }
      _message('Updated successfully.');
      await _loadTab();
    } catch (e) { _message(e.toString()); }
  }

  bool get _canAdd => switch (tabs.index) {
    0 => [UserRole.hrAdmin,UserRole.superAdmin].contains(appState.currentUser?.role),
    1 => [UserRole.storePurchaseOfficer,UserRole.siteEngineer,UserRole.projectManager,UserRole.managingDirector,UserRole.superAdmin].contains(appState.currentUser?.role),
    2 => [UserRole.storePurchaseOfficer,UserRole.siteEngineer,UserRole.projectManager,UserRole.managingDirector,UserRole.superAdmin].contains(appState.currentUser?.role),
    3 => [UserRole.siteEngineer,UserRole.storePurchaseOfficer,UserRole.superAdmin,UserRole.managingDirector].contains(appState.currentUser?.role),
    4 || 5 => [UserRole.siteEngineer,UserRole.projectManager,UserRole.managingDirector,UserRole.superAdmin].contains(appState.currentUser?.role),
    6 => [UserRole.financeOfficer,UserRole.managingDirector,UserRole.superAdmin].contains(appState.currentUser?.role),
    10 => [UserRole.projectManager,UserRole.managingDirector,UserRole.superAdmin].contains(appState.currentUser?.role),
    _ => false,
  };

  List<Widget> _summaryCards() {
    final cards = <Widget>[];
    void add(Map<String,dynamic> values, [String prefix = '']) {
      for (final entry in values.entries) {
        final key = prefix.isEmpty ? entry.key : '$prefix / ${entry.key}';
        if (entry.value is Map) {
          add((entry.value as Map).map((k,v)=>MapEntry(k.toString(),v)),key);
        } else {
          cards.add(Card(child: ListTile(title: Text(key),subtitle: Text(entry.value.toString()))));
        }
      }
    }
    add(summary);
    return cards;
  }

  Widget _list() {
    if ([7,8,9].contains(tabs.index)) return ListView(padding: const EdgeInsets.all(12),children: _summaryCards());
    if (items.isEmpty) return const Center(child: Text('No records found.'));
    return ListView.builder(padding: const EdgeInsets.all(12),itemCount: items.length,itemBuilder: (context,index) {
      final item=items[index];
      final title = item['title'] ?? item['item_name'] ?? item['name'] ?? item['companyName'] ?? item['asset_name'] ?? item['material_name'] ?? item['invoice_number'] ?? item['course_title'] ?? 'Record #${item['id']}';
      final status = item['status'] ?? item['condition_status'] ?? '';
      final details = item.entries.where((e) => !['id','title','item_name','name','asset_name','material_name','invoice_number','course_title','status','created_at'].contains(e.key) && e.value != null).take(4).map((e) => '${e.key}: ${e.value}').join(' • ');
      return Card(child: ListTile(
        title: Text(title.toString(),maxLines:2,overflow:TextOverflow.ellipsis),
        subtitle: Text('${status.toString()}  ${details.isEmpty?'':'• $details'}',maxLines:3,overflow:TextOverflow.ellipsis),
        trailing: _actionsFor(item),
      ));
    });
  }

  Widget? _actionsFor(Map<String,dynamic> item) {
    final status=(item['status'] ?? '').toString();
    final role=appState.currentUser?.role;
    final canApprovePurchase=[UserRole.projectManager,UserRole.managingDirector,UserRole.superAdmin].contains(role);
    final canManagePurchase=[UserRole.storePurchaseOfficer,UserRole.managingDirector,UserRole.superAdmin].contains(role);
    final canManageSite=[UserRole.siteEngineer,UserRole.projectManager,UserRole.managingDirector,UserRole.superAdmin].contains(role);
    final canManageFinance=[UserRole.financeOfficer,UserRole.managingDirector,UserRole.superAdmin].contains(role);
    final canManageContractors=[UserRole.projectManager,UserRole.managingDirector,UserRole.superAdmin].contains(role);
    List<String> actions=[];
    if(tabs.index==0 && ['ASSIGNED','IN_PROGRESS'].contains(status)) actions=['IN_PROGRESS','COMPLETED'];
    if(tabs.index==1 && status=='SUBMITTED' && canApprovePurchase) actions=['APPROVED','REJECTED'];
    if(tabs.index==1 && status=='APPROVED' && canManagePurchase) actions=['ORDERED'];
    if(tabs.index==1 && status=='ORDERED' && canManagePurchase) actions=['RECEIVED'];
    if(tabs.index==2 && status=='ACTIVE' && canManagePurchase) actions=['INACTIVE','BLOCKED'];
    if(tabs.index==2 && status=='INACTIVE' && canManagePurchase) actions=['ACTIVE'];
    if(tabs.index==10 && canManageContractors && status=='ACTIVE') {
      final assignmentStatus=(item['projectAssignmentStatus'] ?? '').toString();
      if (projectId != null && (assignmentStatus.isEmpty || ['COMPLETED','CANCELLED'].contains(assignmentStatus))) actions.add('ASSIGN');
      if (['PLANNED','ACTIVE','ON_HOLD'].contains(assignmentStatus)) {
        actions.addAll(['ASSIGNMENT_ACTIVE','ASSIGNMENT_ON_HOLD','ASSIGNMENT_COMPLETED','ASSIGNMENT_CANCELLED']);
      }
      actions.addAll(['INACTIVE','BLOCKED']);
    }
    if(tabs.index==10 && canManageContractors && status=='INACTIVE') actions=['ACTIVE'];
    if(tabs.index==5 && ['SCHEDULED','IN_PROGRESS'].contains(status) && canManageSite) actions=['IN_PROGRESS','PASSED','FAILED','FOLLOW_UP'];
    if(tabs.index==4 && canManageSite) actions=['MAINTENANCE'];
    if(tabs.index==6 && !['PAID','CANCELLED'].contains(status) && canManageFinance) actions=['PAY'];
    if(actions.isEmpty) return null;
    return PopupMenuButton<String>(onSelected:(v)=>_action(item,v),itemBuilder:(_)=>actions.map((a)=>PopupMenuItem(value:a,child:Text(a))).toList());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ERP Operations'),actions:[
      IconButton(onPressed:_loadTab,icon:const Icon(Icons.refresh)),
    ],bottom: PreferredSize(preferredSize: const Size.fromHeight(120),child: Column(children:[
      if(projects.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(horizontal:12),child: DropdownButtonFormField<String>(
        value: projectId, isExpanded:true, decoration: const InputDecoration(labelText:'Project filter',isDense:true),
        items: projects.map((p)=>DropdownMenuItem(value:p['id'].toString(),child:Text('${p['name']} (${p['id']})',overflow:TextOverflow.ellipsis))).toList(),
        onChanged:(v){setState(()=>projectId=v);_loadTab();},
      )),
      TabBar(controller:tabs,isScrollable:true,tabs:labels.map((l)=>Tab(text:l)).toList()),
    ]))),
    floatingActionButton: _canAdd ? FloatingActionButton.extended(onPressed:_add,icon:const Icon(Icons.add),label:Text(tabs.index==0?'Add / Assign': 'Add record')) : null,
    body: loading ? const Center(child:CircularProgressIndicator()) :
      error != null ? Center(child:Padding(padding:const EdgeInsets.all(20),child:Text(error!,textAlign:TextAlign.center))) :
      TabBarView(controller:tabs,children:List.generate(labels.length,(i)=>i==tabs.index?_list():const SizedBox.shrink())),
  );
}
