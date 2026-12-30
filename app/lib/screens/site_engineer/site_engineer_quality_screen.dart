import 'package:flutter/material.dart';
import '../../core/theme_toggle_button.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';

class SiteEngineerQualityScreen extends StatefulWidget {
  const SiteEngineerQualityScreen({super.key});
  @override
  State<SiteEngineerQualityScreen> createState() =>
      _SiteEngineerQualityScreenState();
}

class _SiteEngineerQualityScreenState extends State<SiteEngineerQualityScreen>
    with SingleTickerProviderStateMixin {
  String? projectId;
  late final TabController tabs;
  @override
  void initState() {
    super.initState();
    tabs = TabController(length: 6, vsync: this);
    appState.refreshProjectsRemote().then((_) {
      if (!mounted || appState.remoteProjects.isEmpty) return;
      final id = appState.remoteProjects.first['id']?.toString();
      if (id != null && id.isNotEmpty) {
        setState(() => projectId = id);
        appState.refreshQualityRemote(id);
      }
    });
  }

  @override
  void dispose() {
    tabs.dispose();
    super.dispose();
  }

  Future<void> _addRecord(
      String kind,
      String title,
      List<(String, String)> fields,
      Set<String> numeric,
      Map<String, dynamic> Function(Map<String, String>, DateTime)
          makePayload) async {
    final controllers = {for (final f in fields) f.$1: TextEditingController()};
    var date = DateTime.now(), saving = false;
    String? error;
    await showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
            builder: (ctx, setDialog) => AlertDialog(
                  title: Text(title),
                  content: SizedBox(
                      width: 440,
                      child: SingleChildScrollView(
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                        for (final f in fields)
                          Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: TextField(
                                  controller: controllers[f.$1],
                                  keyboardType: numeric.contains(f.$1)
                                      ? const TextInputType.numberWithOptions(
                                          decimal: true)
                                      : TextInputType.text,
                                  decoration: InputDecoration(
                                      labelText: f.$2,
                                      border: const OutlineInputBorder()))),
                        if (kind != 'incidents' &&
                            kind != 'snags' &&
                            kind != 'certificates')
                          Row(children: [
                            Expanded(
                                child: Text(
                                    'Date: ${date.day}/${date.month}/${date.year}')),
                            TextButton(
                                onPressed: saving
                                    ? null
                                    : () async {
                                        final d = await showDatePicker(
                                            context: ctx,
                                            initialDate: date,
                                            firstDate: DateTime(2000),
                                            lastDate: DateTime(2100));
                                        if (d != null) {
                                          setDialog(() => date = d);
                                        }
                                      },
                                child: const Text('Choose date'))
                          ]),
                        if (error != null)
                          Text(error!,
                              style: const TextStyle(color: Colors.red)),
                      ]))),
                  actions: [
                    TextButton(
                        onPressed: saving ? null : () => Navigator.pop(ctx),
                        child: const Text('Cancel')),
                    FilledButton(
                        onPressed: saving
                            ? null
                            : () async {
                                final values = {
                                  for (final e in controllers.entries)
                                    e.key: e.value.text.trim()
                                };
                                Map<String, dynamic> payload;
                                try {
                                  payload = makePayload(values, date);
                                } on FormatException catch (e) {
                                  setDialog(() => error = e.message);
                                  return;
                                }
                                setDialog(() => saving = true);
                                final result =
                                    await appState.saveQualityRecordRemote(
                                        projectId: projectId!,
                                        kind: kind,
                                        data: payload);
                                if (!mounted) return;
                                if (result != null) {
                                  setDialog(() {
                                    saving = false;
                                    error = result;
                                  });
                                } else {
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('$title saved.')));
                                }
                              },
                        child: saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Save')),
                  ],
                )));
    for (final c in controllers.values) {
      c.dispose();
    }
  }

  int? _stage(Map<String, String> v) {
    final raw = v['stageNumber'] ?? '';
    if (raw.isEmpty) return null;
    final n = int.tryParse(raw);
    if (n == null || n < 1) {
      throw const FormatException('Stage number must be a positive integer.');
    }
    return n;
  }

  double? _optionalNumber(Map<String, String> v, String key) {
    final raw = v[key] ?? '';
    if (raw.isEmpty) return null;
    final n = double.tryParse(raw);
    if (n == null || n < 0) {
      throw FormatException('Enter a valid non-negative $key value.');
    }
    return n;
  }

  Future<void> _cube() => _addRecord('cube-tests', 'Concrete cube test', const [
        ('stageNumber', 'Stage number (optional)'),
        ('mixGrade', 'Mix grade *'),
        ('slumpMm', 'Slump (mm)'),
        ('strength7Day', '7-day strength (MPa)'),
        ('strength28Day', '28-day strength (MPa)'),
        ('testedBy', 'Tested by'),
        ('remarks', 'Remarks')
      ], const {
        'stageNumber',
        'slumpMm',
        'strength7Day',
        'strength28Day'
      }, (v, d) {
        if ((v['mixGrade'] ?? '').isEmpty) {
          throw const FormatException('Mix grade is required.');
        }
        return {
          'stageNumber': _stage(v),
          'mixGrade': v['mixGrade'],
          'slumpMm': _optionalNumber(v, 'slumpMm'),
          'strength7Day': _optionalNumber(v, 'strength7Day'),
          'strength28Day': _optionalNumber(v, 'strength28Day'),
          'testedBy': v['testedBy'],
          'remarks': v['remarks'],
          'testDate': d.toIso8601String().split('T').first
        };
      });
  Future<void> _certificate() =>
      _addRecord('certificates', 'Material test certificate', const [
        ('material', 'Material *'),
        ('batchNo', 'Batch number'),
        ('certificateNo', 'Certificate number *'),
        ('supplier', 'Supplier'),
        ('testResult', 'Test result')
      ], const {}, (v, d) {
        if ((v['material'] ?? '').isEmpty ||
            (v['certificateNo'] ?? '').isEmpty) {
          throw const FormatException(
              'Material and certificate number are required.');
        }
        return {
          'material': v['material'],
          'batchNo': v['batchNo'],
          'certificateNo': v['certificateNo'],
          'supplier': v['supplier'],
          'testResult': v['testResult'],
          'certDate': d.toIso8601String().split('T').first
        };
      });
  Future<void> _leak() => _addRecord('leak-tests', 'Leak test record', const [
        ('stageNumber', 'Stage number'),
        ('area', 'Area / location *'),
        ('method', 'Test method'),
        ('passed', 'Passed? true / false'),
        ('testedBy', 'Tested by'),
        ('remarks', 'Remarks')
      ], const {
        'stageNumber'
      }, (v, d) {
        final p = (v['passed'] ?? '').toLowerCase();
        if ((v['area'] ?? '').isEmpty || !['true', 'false'].contains(p)) {
          throw const FormatException(
              'Area and a true/false result are required.');
        }
        return {
          'stageNumber': _stage(v),
          'area': v['area'],
          'method': v['method'],
          'passed': p == 'true',
          'testedBy': v['testedBy'],
          'remarks': v['remarks'],
          'testDate': d.toIso8601String().split('T').first
        };
      });
  Future<void> _incident() => _addRecord('incidents', 'Safety incident', const [
        ('stageNumber', 'Stage number'),
        ('severity', 'Severity (LOW / MEDIUM / HIGH) *'),
        ('description', 'Description *'),
        ('correctiveAction', 'Corrective action'),
        ('reportedBy', 'Reported by')
      ], const {
        'stageNumber'
      }, (v, d) {
        if ((v['severity'] ?? '').isEmpty || (v['description'] ?? '').isEmpty) {
          throw const FormatException('Severity and description are required.');
        }
        return {
          'stageNumber': _stage(v),
          'severity': v['severity']!.toUpperCase(),
          'description': v['description'],
          'correctiveAction': v['correctiveAction'],
          'reportedBy': v['reportedBy'],
          'incidentDate': d.toIso8601String().split('T').first
        };
      });
  Future<void> _snag() => _addRecord('snags', 'Create snag item', const [
        ('stageNumber', 'Stage number'),
        ('location', 'Location *'),
        ('description', 'Description *'),
        ('severity', 'Severity')
      ], const {
        'stageNumber'
      }, (v, d) {
        if ((v['location'] ?? '').isEmpty || (v['description'] ?? '').isEmpty) {
          throw const FormatException('Location and description are required.');
        }
        return {
          'stageNumber': _stage(v),
          'location': v['location'],
          'description': v['description'],
          'severity': v['severity'],
          'status': 'open'
        };
      });

  Future<void> _handover(Map<String, dynamic> current) async {
    const flags = [
      'finalInspectionDone',
      'finalCleaningDone',
      'asBuiltDrawingsHandedOver',
      'occupancyCertificateProvided',
      'warrantiesAndManualsHandedOver',
      'keyHandoverAcknowledged',
      'customerFeedbackReceived',
      'closureApprovedByMd'
    ];
    const labels = [
      'Final inspection',
      'Final cleaning',
      'As-built drawings',
      'Occupancy certificate',
      'Warranties and manuals',
      'Key handover',
      'Customer feedback received',
      'MD closure approval'
    ];
    final values = {for (final f in flags) f: current[f] == true};
    final feedback = TextEditingController(
        text: current['customerFeedback']?.toString() ?? '');
    final remarks =
        TextEditingController(text: current['mdRemarks']?.toString() ?? '');
    var saving = false;
    String? error;
    await showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
            builder: (ctx, setDialog) => AlertDialog(
                  title: const Text('Project handover checklist'),
                  content: SizedBox(
                      width: 440,
                      child: SingleChildScrollView(
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                        for (var i = 0; i < flags.length; i++)
                          CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(labels[i]),
                              value: values[flags[i]],
                              onChanged: saving
                                  ? null
                                  : (v) => setDialog(
                                      () => values[flags[i]] = v ?? false)),
                        TextField(
                            controller: feedback,
                            decoration: const InputDecoration(
                                labelText: 'Customer feedback',
                                border: OutlineInputBorder()),
                            maxLines: 2),
                        const SizedBox(height: 10),
                        TextField(
                            controller: remarks,
                            decoration: const InputDecoration(
                                labelText: 'MD remarks',
                                border: OutlineInputBorder()),
                            maxLines: 2),
                        if (error != null)
                          Text(error!,
                              style: const TextStyle(color: Colors.red)),
                      ]))),
                  actions: [
                    TextButton(
                        onPressed: saving ? null : () => Navigator.pop(ctx),
                        child: const Text('Cancel')),
                    FilledButton(
                        onPressed: saving
                            ? null
                            : () async {
                                setDialog(() => saving = true);
                                final payload = <String, dynamic>{
                                  'projectId': projectId,
                                  ...values,
                                  'customerFeedback': feedback.text.trim(),
                                  'mdRemarks': remarks.text.trim()
                                };
                                final result = await appState
                                    .saveHandoverRemote(projectId!, payload);
                                if (!mounted) return;
                                if (result != null) {
                                  setDialog(() {
                                    saving = false;
                                    error = result;
                                  });
                                } else {
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              'Handover checklist saved.')));
                                }
                              },
                        child: saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Save checklist')),
                  ],
                )));
    feedback.dispose();
    remarks.dispose();
  }

  Widget _list(List<Map<String, dynamic>> rows, String empty, VoidCallback add,
          String label, Widget Function(Map<String, dynamic>) tile) =>
      ListView(padding: const EdgeInsets.all(14), children: [
        Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
                onPressed: add,
                icon: const Icon(Icons.add),
                label: Text(label))),
        if (rows.isEmpty)
          Card(
              child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Text(empty, textAlign: TextAlign.center)))
        else
          ...rows.map((r) =>
              Card(margin: const EdgeInsets.only(bottom: 10), child: tile(r))),
      ]);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: const Text('Quality & Safety'),
            bottom: TabBar(controller: tabs, isScrollable: true, tabs: const [
              Tab(text: 'Cube Tests'),
              Tab(text: 'Certificates'),
              Tab(text: 'Leak Tests'),
              Tab(text: 'Incidents'),
              Tab(text: 'Snags'),
              Tab(text: 'Handover')
            ]),
            actions: const [KnrThemeToggleButton()],
        ),
        body: ListenableBuilder(
            listenable: appState,
            builder: (context, _) {
              final projects = appState.remoteProjects, id = projectId;
              final loading =
                  id != null && appState.qualityLoading.contains(id);
              final error = id == null ? null : appState.qualityErrors[id];
              final records = id == null
                  ? const <String, List<Map<String, dynamic>>>{}
                  : appState.remoteQualityRecords[id] ?? const {};
              final handover = id == null
                  ? const <String, dynamic>{}
                  : appState.remoteHandoverChecklists[id] ?? const {};
              final canUpdateHandover =
                  appState.currentUser?.role == UserRole.projectManager ||
                      appState.currentUser?.role == UserRole.managingDirector;
              List<Map<String, dynamic>> rows(String kind) =>
                  records[kind] ?? const [];
              return Column(children: [
                Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      Expanded(
                          child: projects.isEmpty
                              ? const Text('No projects available.')
                              : DropdownButtonFormField<String>(
                                  value: projects
                                          .any((p) => p['id']?.toString() == id)
                                      ? id
                                      : null,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                      labelText: 'Select project',
                                      border: OutlineInputBorder()),
                                  items: projects.map((p) {
                                    final pid = p['id']?.toString() ?? '';
                                    return DropdownMenuItem(
                                        value: pid,
                                        child: Text(
                                            p['name']?.toString() ?? pid,
                                            overflow: TextOverflow.ellipsis));
                                  }).toList(),
                                  onChanged: (v) {
                                    if (v == null) return;
                                    setState(() => projectId = v);
                                    appState.refreshQualityRemote(v);
                                  })),
                      IconButton(
                          tooltip: 'Refresh',
                          onPressed: id == null || loading
                              ? null
                              : () => appState.refreshQualityRemote(id),
                          icon: const Icon(Icons.refresh)),
                    ])),
                if (error != null)
                  MaterialBanner(content: Text(error), actions: [
                    TextButton(
                        onPressed: () => appState.refreshQualityRemote(id!),
                        child: const Text('Retry'))
                  ]),
                Expanded(
                    child: id == null
                        ? const Center(
                            child: Text(
                                'Select a project to view quality records.'))
                        : loading && records.isEmpty && handover.isEmpty
                            ? const Center(child: CircularProgressIndicator())
                            : TabBarView(controller: tabs, children: [
                                _list(
                                    rows('cube-tests'),
                                    'No cube tests recorded.',
                                    _cube,
                                    'Add cube test',
                                    (r) => ListTile(
                                        leading:
                                            const Icon(Icons.science_outlined),
                                        title: Text(
                                            '${r['mixGrade'] ?? 'Concrete'} • ${r['id'] ?? ''}'),
                                        subtitle: Text(
                                            'Stage: ${r['stageNumber'] ?? '—'} • Slump: ${r['slumpMm'] ?? '—'} mm\n7-day: ${r['strength7Day'] ?? '—'} MPa • 28-day: ${r['strength28Day'] ?? '—'} MPa\nDate: ${r['testDate'] ?? '—'} • By: ${r['testedBy'] ?? '—'}'),
                                        isThreeLine: true)),
                                _list(
                                    rows('certificates'),
                                    'No material certificates.',
                                    _certificate,
                                    'Add certificate',
                                    (r) => ListTile(
                                        leading:
                                            const Icon(Icons.verified_outlined),
                                        title: Text(
                                            '${r['material'] ?? 'Material'} • ${r['certificateNo'] ?? ''}'),
                                        subtitle: Text(
                                            'Batch: ${r['batchNo'] ?? '—'} • Supplier: ${r['supplier'] ?? '—'}\nResult: ${r['testResult'] ?? '—'} • Date: ${r['certDate'] ?? '—'}'),
                                        isThreeLine: true)),
                                _list(
                                    rows('leak-tests'),
                                    'No leak tests recorded.',
                                    _leak,
                                    'Add leak test',
                                    (r) => ListTile(
                                        leading: Icon(r['passed'] == true
                                            ? Icons.check_circle_outline
                                            : Icons.warning_amber_outlined),
                                        title: Text(r['area']?.toString() ??
                                            'Test area'),
                                        subtitle: Text(
                                            'Method: ${r['method'] ?? '—'} • Result: ${r['passed'] == true ? 'PASSED' : 'FAILED'}\nStage: ${r['stageNumber'] ?? '—'} • Date: ${r['testDate'] ?? '—'} • By: ${r['testedBy'] ?? '—'}'),
                                        isThreeLine: true)),
                                _list(
                                    rows('incidents'),
                                    'No safety incidents reported.',
                                    _incident,
                                    'Report incident',
                                    (r) => ListTile(
                                        leading: const Icon(
                                            Icons.health_and_safety_outlined),
                                        title: Text(
                                            '${r['severity'] ?? 'Incident'} • ${r['id'] ?? ''}'),
                                        subtitle: Text(
                                            '${r['description'] ?? ''}\nAction: ${r['correctiveAction'] ?? '—'}\nDate: ${r['incidentDate'] ?? '—'} • By: ${r['reportedBy'] ?? '—'}'),
                                        isThreeLine: true)),
                                _list(
                                    rows('snags'),
                                    'No snag items recorded.',
                                    _snag,
                                    'Create snag',
                                    (r) => ListTile(
                                        leading: const Icon(
                                            Icons.construction_outlined),
                                        title: Text(
                                            '${r['location'] ?? 'Location'} • ${r['status'] ?? 'open'}'),
                                        subtitle: Text(
                                            '${r['description'] ?? ''}\nSeverity: ${r['severity'] ?? '—'} • Stage: ${r['stageNumber'] ?? '—'} • ID: ${r['id'] ?? ''}'),
                                        isThreeLine: true)),
                                ListView(
                                    padding: const EdgeInsets.all(16),
                                    children: [
                                      Card(
                                          child: Padding(
                                              padding: const EdgeInsets.all(16),
                                              child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    const Text(
                                                        'Project handover readiness',
                                                        style: TextStyle(
                                                            fontSize: 18,
                                                            fontWeight:
                                                                FontWeight
                                                                    .bold)),
                                                    for (final entry in const [
                                                      (
                                                        'finalInspectionDone',
                                                        'Final inspection'
                                                      ),
                                                      (
                                                        'finalCleaningDone',
                                                        'Final cleaning'
                                                      ),
                                                      (
                                                        'asBuiltDrawingsHandedOver',
                                                        'As-built drawings'
                                                      ),
                                                      (
                                                        'occupancyCertificateProvided',
                                                        'Occupancy certificate'
                                                      ),
                                                      (
                                                        'warrantiesAndManualsHandedOver',
                                                        'Warranties and manuals'
                                                      ),
                                                      (
                                                        'keyHandoverAcknowledged',
                                                        'Key handover'
                                                      ),
                                                      (
                                                        'customerFeedbackReceived',
                                                        'Customer feedback'
                                                      ),
                                                      (
                                                        'closureApprovedByMd',
                                                        'MD closure approval'
                                                      )
                                                    ])
                                                      Row(children: [
                                                        Icon(
                                                            handover[entry
                                                                        .$1] ==
                                                                    true
                                                                ? Icons
                                                                    .check_circle
                                                                : Icons
                                                                    .radio_button_unchecked,
                                                            color: handover[entry
                                                                        .$1] ==
                                                                    true
                                                                ? Colors.green
                                                                : Colors.grey),
                                                        const SizedBox(
                                                            width: 8),
                                                        Expanded(
                                                            child:
                                                                Text(entry.$2))
                                                      ]),
                                                    const Divider(),
                                                    Text(
                                                        'Customer feedback: ${handover['customerFeedback'] ?? 'Not provided'}'),
                                                    Text(
                                                        'MD remarks: ${handover['mdRemarks'] ?? 'Not provided'}'),
                                                    const SizedBox(height: 12),
                                                    Align(
                                                        alignment: Alignment
                                                            .centerRight,
                                                        child: FilledButton.icon(
                                                            onPressed:
                                                                canUpdateHandover
                                                                    ? () => _handover(
                                                                        handover)
                                                                    : null,
                                                            icon: const Icon(
                                                                Icons.edit),
                                                            label: Text(canUpdateHandover
                                                                ? 'Update checklist'
                                                                : 'Project Manager approval required'))),
                                                  ])))
                                    ])
                              ]))
              ]);
            }),
      );
}
