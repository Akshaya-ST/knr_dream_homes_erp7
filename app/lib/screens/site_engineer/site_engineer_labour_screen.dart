import 'package:flutter/material.dart';

import '../../core/theme_toggle_button.dart';
import '../../data/app_state.dart';

class SiteEngineerLabourScreen extends StatefulWidget {
  const SiteEngineerLabourScreen({super.key});

  @override
  State<SiteEngineerLabourScreen> createState() =>
      _SiteEngineerLabourScreenState();
}

class _SiteEngineerLabourScreenState extends State<SiteEngineerLabourScreen> {
  String? projectId;
  bool projectsLoading = true;
  String? projectsError;

  @override
  void initState() {
    super.initState();
    _loadProjects();
  }

  Future<void> _loadProjects() async {
    setState(() {
      projectsLoading = true;
      projectsError = null;
    });
    await appState.refreshProjectsRemote();
    if (!mounted) return;
    final rows = appState.remoteProjects;
    final selected = rows.any((p) => p['id']?.toString() == projectId)
        ? projectId
        : (rows.isEmpty ? null : rows.first['id']?.toString());
    setState(() {
      projectId = selected;
      projectsLoading = false;
      projectsError = appState.projectsError;
    });
    if (selected != null && selected.isNotEmpty) {
      await appState.refreshLabourRemote(selected);
    }
  }

  Future<void> _addRecord() async {
    final id = projectId;
    if (id == null) return;
    final trade = TextEditingController();
    final workers = TextEditingController();
    final contractor = TextEditingController();
    final hours = TextEditingController(text: '8');
    final stage = TextEditingController();
    var date = DateTime.now();
    var saving = false;
    String? error;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Record daily labour'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _field(trade, 'Trade / work category *'),
                  _field(workers, 'Number of workers *',
                      keyboard: TextInputType.number),
                  _field(contractor, 'Contractor (optional)'),
                  _field(hours, 'Hours worked per worker *',
                      keyboard:
                          const TextInputType.numberWithOptions(decimal: true)),
                  _field(stage, 'Stage number (optional)',
                      keyboard: TextInputType.number),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: saving
                          ? null
                          : () async {
                              final picked = await showDatePicker(
                                context: dialogContext,
                                initialDate: date,
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );
                              if (picked != null) {
                                setDialogState(() => date = picked);
                              }
                            },
                      icon: const Icon(Icons.calendar_today),
                      label: Text(
                          'Work date: ${date.day}/${date.month}/${date.year}'),
                    ),
                  ),
                  if (error != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(error!,
                          style: const TextStyle(color: Colors.red)),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      final count = int.tryParse(workers.text.trim());
                      final duration = double.tryParse(hours.text.trim());
                      final stageNumber = stage.text.trim().isEmpty
                          ? null
                          : int.tryParse(stage.text.trim());
                      if (trade.text.trim().isEmpty ||
                          count == null ||
                          count <= 0 ||
                          duration == null ||
                          duration <= 0 ||
                          duration > 24 ||
                          (stage.text.trim().isNotEmpty &&
                              (stageNumber == null || stageNumber < 1))) {
                        setDialogState(() => error =
                            'Enter a trade, valid worker count, hours (up to 24), and optional positive stage number.');
                        return;
                      }
                      setDialogState(() {
                        saving = true;
                        error = null;
                      });
                      final result = await appState.saveLabourRecordRemote(
                        projectId: id,
                        trade: trade.text,
                        workerCount: count,
                        contractor: contractor.text,
                        workDate: date,
                        hours: duration,
                        stageNumber: stageNumber,
                      );
                      if (!mounted || !dialogContext.mounted) return;
                      if (result != null) {
                        setDialogState(() {
                          saving = false;
                          error = result;
                        });
                      } else {
                        Navigator.pop(dialogContext);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Labour record saved.')),
                        );
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save record'),
            ),
          ],
        ),
      ),
    );

    trade.dispose();
    workers.dispose();
    contractor.dispose();
    hours.dispose();
    stage.dispose();
  }

  Widget _field(TextEditingController controller, String label,
      {TextInputType? keyboard}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Labour Management'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: projectsLoading || projectId == null
                ? null
                : () => appState.refreshLabourRemote(projectId!),
            icon: const Icon(Icons.refresh),
          ),
          const KnrThemeToggleButton(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: projectId == null ? null : _addRecord,
        icon: const Icon(Icons.add),
        label: const Text('Add labour record'),
      ),
      body: projectsLoading
          ? const Center(child: CircularProgressIndicator())
          : projectsError != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(projectsError!),
                      const SizedBox(height: 8),
                      FilledButton(
                          onPressed: _loadProjects, child: const Text('Retry')),
                    ],
                  ),
                )
              : appState.remoteProjects.isEmpty
                  ? const Center(child: Text('No projects are available.'))
                  : ListenableBuilder(
                      listenable: appState,
                      builder: (context, _) {
                        final id = projectId!;
                        final loading = appState.labourLoading.contains(id);
                        final error = appState.labourErrors[id];
                        final records =
                            appState.remoteLabourRecords[id] ?? const [];
                        final projects = appState.remoteProjects;
                        return RefreshIndicator(
                          onRefresh: () => appState.refreshLabourRemote(id),
                          child: ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              DropdownButtonFormField<String>(
                                value: id,
                                decoration: const InputDecoration(
                                  labelText: 'Project',
                                  border: OutlineInputBorder(),
                                ),
                                items: [
                                  for (final project in projects)
                                    DropdownMenuItem(
                                      value: project['id']?.toString(),
                                      child: Text(project['name']?.toString() ??
                                          project['id']?.toString() ??
                                          'Project'),
                                    ),
                                ],
                                onChanged: (value) {
                                  if (value == null) return;
                                  setState(() => projectId = value);
                                  appState.refreshLabourRemote(value);
                                },
                              ),
                              const SizedBox(height: 16),
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.groups_outlined,
                                          size: 32),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          '${records.length} daily labour record(s)',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (loading)
                                const Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Center(
                                      child: CircularProgressIndicator()),
                                )
                              else if (error != null)
                                Card(
                                  child: ListTile(
                                    leading: const Icon(Icons.error_outline,
                                        color: Colors.red),
                                    title: Text(error),
                                    trailing: IconButton(
                                      onPressed: () =>
                                          appState.refreshLabourRemote(id),
                                      icon: const Icon(Icons.refresh),
                                    ),
                                  ),
                                )
                              else if (records.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.all(32),
                                  child: Center(
                                    child: Text(
                                        'No labour records for this project yet.'),
                                  ),
                                )
                              else
                                for (final record in records)
                                  Card(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    child: ListTile(
                                      leading: const CircleAvatar(
                                        child: Icon(Icons.engineering_outlined),
                                      ),
                                      title: Text(record['trade']?.toString() ??
                                          'Labour'),
                                      subtitle: Text(
                                        'Date: ${record['workDate'] ?? '—'}'
                                        '\nContractor: ${record['contractor'] ?? '—'}'
                                        '\nWorkers: ${record['workerCount'] ?? 0}'
                                        '  •  Hours: ${record['hours'] ?? '—'}'
                                        '\nStage: ${record['stageNumber'] ?? 'Not specified'}',
                                      ),
                                      isThreeLine: true,
                                    ),
                                  ),
                              const SizedBox(height: 80),
                            ],
                          ),
                        );
                      },
                    ),
    );
  }
}
