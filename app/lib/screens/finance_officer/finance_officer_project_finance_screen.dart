import 'package:flutter/material.dart';

import '../../core/theme_toggle_button.dart';
import '../../data/app_state.dart';

class FinanceOfficerProjectFinanceScreen extends StatefulWidget {
  const FinanceOfficerProjectFinanceScreen({super.key, this.initialProjectId, this.readOnly = false});

  final String? initialProjectId;
  final bool readOnly;

  @override
  State<FinanceOfficerProjectFinanceScreen> createState() =>
      _FinanceOfficerProjectFinanceScreenState();
}

class _FinanceOfficerProjectFinanceScreenState
    extends State<FinanceOfficerProjectFinanceScreen> {
  String? _projectId;

  @override
  void initState() {
    super.initState();
    _projectId = widget.initialProjectId;
    appState.refreshProjectsRemote().then((_) {
      if (!mounted) return;
      if (appState.remoteProjects.isNotEmpty && _projectId == null) {
        final first = appState.remoteProjects.first;
        final id = first['id']?.toString();
        if (id != null && id.isNotEmpty) setState(() => _projectId = id);
      }
      if (_projectId != null) appState.refreshProjectFinanceRemote(_projectId!);
    });
  }

  String _money(dynamic value) {
    final amount = int.tryParse(value?.toString() ?? '') ?? 0;
    return '₹ ${amount.toString()}';
  }

  int _readAmount(TextEditingController controller) =>
      int.tryParse(controller.text.trim()) ?? -1;

  Future<void> _addCostItem() => _showCostItemDialog();

  Future<void> _editCostItem(Map<String, dynamic> row) =>
      _showCostItemDialog(existing: row);

  Future<void> _showCostItemDialog({Map<String, dynamic>? existing}) async {
    final category = TextEditingController(text: existing?['category']?.toString() ?? '');
    final estimate = TextEditingController(text: existing?['estimatedCost']?.toString() ?? '');
    final actual = TextEditingController(text: existing?['actualCost']?.toString() ?? '0');
    final remarks = TextEditingController(text: existing?['remarks']?.toString() ?? '');
    final itemId = int.tryParse(existing?['id']?.toString() ?? '');
    var saving = false;
    String? error;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add project cost item' : 'Update project cost item'),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            _field(category, 'Cost category *'),
            _field(estimate, 'Estimated cost (₹) *', numeric: true),
            _field(actual, 'Actual cost (₹)', numeric: true),
            _field(remarks, 'Remarks', maxLines: 2),
            if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
          ])),
          actions: [
            TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(
              onPressed: saving ? null : () async {
                final e = _readAmount(estimate);
                final a = actual.text.trim().isEmpty ? 0 : _readAmount(actual);
                if (category.text.trim().isEmpty || e < 0 || a < 0 || (existing != null && itemId == null)) {
                  setDialogState(() => error = 'Enter a category and valid non-negative amounts.');
                  return;
                }
                setDialogState(() { saving = true; error = null; });
                final message = existing == null
                    ? await appState.saveProjectCostItemRemote(projectId: _projectId!, category: category.text, estimatedCost: e, actualCost: a, remarks: remarks.text)
                    : await appState.updateProjectCostItemRemote(projectId: _projectId!, itemId: itemId!, category: category.text, estimatedCost: e, actualCost: a, remarks: remarks.text);
                if (!mounted) return;
                if (message != null) {
                  setDialogState(() { saving = false; error = message; });
                } else {
                  Navigator.pop(dialogContext);
                  _toast(existing == null ? 'Cost item saved.' : 'Cost item updated.');
                }
              },
              child: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Text(existing == null ? 'Save' : 'Update'),
            ),
          ],
        ),
      ),
    );
    category.dispose(); estimate.dispose(); actual.dispose(); remarks.dispose();
  }

  Future<void> _addVariation() async {
    final description = TextEditingController();
    final amount = TextEditingController();
    var date = DateTime.now();
    var saving = false;
    String? error;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Submit BOQ variation'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _field(description, 'Variation description *', maxLines: 3),
              _field(amount, 'Variation amount (₹) *', numeric: true),
              Row(
                children: [
                  Expanded(
                      child: Text(
                          'Date: ${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}')),
                  TextButton(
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
                    child: const Text('Choose'),
                  ),
                ],
              ),
              if (error != null)
                Text(error!, style: const TextStyle(color: Colors.red)),
              const Text('New variations are submitted as pending approval.',
                  style: TextStyle(fontSize: 12, color: Colors.black54)),
            ],
          ),
          actions: [
            TextButton(
                onPressed: saving ? null : () => Navigator.pop(dialogContext),
                child: const Text('Cancel')),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      final value = _readAmount(amount);
                      if (description.text.trim().isEmpty || value <= 0) {
                        setDialogState(() => error =
                            'Enter a description and amount greater than zero.');
                        return;
                      }
                      setDialogState(() {
                        saving = true;
                        error = null;
                      });
                      final message = await appState.saveProjectVariationRemote(
                        projectId: _projectId!,
                        description: description.text,
                        amount: value,
                        variationDate: date,
                      );
                      if (!mounted) return;
                      if (message != null) {
                        setDialogState(() {
                          saving = false;
                          error = message;
                        });
                      } else {
                        Navigator.pop(dialogContext);
                        _toast('Variation submitted.');
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Submit'),
            ),
          ],
        ),
      ),
    );
    description.dispose();
    amount.dispose();
  }

  Future<void> _editClosure(Map<String, dynamic> current) async {
    final original = TextEditingController(
        text: current['originalContractValue']?.toString() ?? '0');
    final revised = TextEditingController(
        text: current['revisedContractValue']?.toString() ?? '0');
    final receipts = TextEditingController(
        text: current['customerReceipts']?.toString() ?? '0');
    final supplier =
        TextEditingController(text: current['supplierDues']?.toString() ?? '0');
    final subcontractor = TextEditingController(
        text: current['subcontractorDues']?.toString() ?? '0');
    var saving = false;
    String? error;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Project financial closure'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _field(original, 'Original contract value (₹)',
                      numeric: true),
                  _field(revised, 'Revised contract value (₹)', numeric: true),
                  _field(receipts, 'Customer receipts (₹)', numeric: true),
                  _field(supplier, 'Supplier dues (₹)', numeric: true),
                  _field(subcontractor, 'Subcontractor dues (₹)',
                      numeric: true),
                  if (error != null)
                    Text(error!, style: const TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: saving ? null : () => Navigator.pop(dialogContext),
                child: const Text('Cancel')),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      final values = [
                        original,
                        revised,
                        receipts,
                        supplier,
                        subcontractor
                      ].map(_readAmount).toList();
                      if (values.any((value) => value < 0)) {
                        setDialogState(() => error =
                            'Enter valid non-negative amounts in every field.');
                        return;
                      }
                      setDialogState(() {
                        saving = true;
                        error = null;
                      });
                      final message = await appState.saveProjectClosureRemote(
                        projectId: _projectId!,
                        originalContractValue: values[0],
                        revisedContractValue: values[1],
                        customerReceipts: values[2],
                        supplierDues: values[3],
                        subcontractorDues: values[4],
                      );
                      if (!mounted) return;
                      if (message != null) {
                        setDialogState(() {
                          saving = false;
                          error = message;
                        });
                      } else {
                        Navigator.pop(dialogContext);
                        _toast('Financial closure saved.');
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save closure'),
            ),
          ],
        ),
      ),
    );
    original.dispose();
    revised.dispose();
    receipts.dispose();
    supplier.dispose();
    subcontractor.dispose();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _field(TextEditingController controller, String label,
      {bool numeric = false, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: numeric ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
            labelText: label, border: const OutlineInputBorder()),
      ),
    );
  }

  Widget _sectionTitle(
      String title, String buttonLabel, VoidCallback onPressed, {bool showAction = true}) {
    return Row(
      children: [
        Expanded(
            child: Text(title,
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.bold))),
        if (showAction)
          TextButton.icon(
              onPressed: onPressed,
              icon: const Icon(Icons.add),
              label: Text(buttonLabel)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.readOnly ? 'Project Budget & Forecast' : 'Project Finance'),
        actions: const [KnrThemeToggleButton()],
      ),
      body: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final projects = appState.remoteProjects;
          final id = _projectId;
          final loading =
              id != null && appState.projectFinanceLoading.contains(id);
          final error = id == null ? null : appState.projectFinanceErrors[id];
          final costs = id == null
              ? const <Map<String, dynamic>>[]
              : appState.remoteProjectCostItems[id] ?? const [];
          final forecast = id == null
              ? const <String, dynamic>{}
              : appState.remoteProjectBudgetForecast[id] ?? const <String, dynamic>{};
          final variations = id == null
              ? const <Map<String, dynamic>>[]
              : appState.remoteProjectVariations[id] ?? const [];
          final closure = id == null
              ? const <String, dynamic>{}
              : appState.remoteProjectClosures[id] ?? const <String, dynamic>{};
          final estimated = costs.fold<int>(
              0,
              (sum, row) =>
                  sum +
                  (int.tryParse(row['estimatedCost']?.toString() ?? '') ?? 0));
          final actual = costs.fold<int>(
              0,
              (sum, row) =>
                  sum +
                  (int.tryParse(row['actualCost']?.toString() ?? '') ?? 0));
          return RefreshIndicator(
            onRefresh: () async {
              await appState.refreshProjectsRemote();
              if (_projectId != null) {
                await appState.refreshProjectFinanceRemote(_projectId!);
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                if (projects.isEmpty)
                  const Card(
                      child: Padding(
                          padding: EdgeInsets.all(18),
                          child: Text(
                              'No projects are available. Refresh after projects have been created.')))
                else
                  DropdownButtonFormField<String>(
                    value: projects.any((p) => p['id']?.toString() == id)
                        ? id
                        : null,
                    isExpanded: true,
                    decoration: const InputDecoration(
                        labelText: 'Select project',
                        border: OutlineInputBorder()),
                    items: projects.map((project) {
                      final projectId = project['id']?.toString() ?? '';
                      final name = project['name']?.toString() ?? projectId;
                      return DropdownMenuItem(
                          value: projectId,
                          child: Text('$name ($projectId)',
                              overflow: TextOverflow.ellipsis));
                    }).toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _projectId = value);
                      appState.refreshProjectFinanceRemote(value);
                    },
                  ),
                const SizedBox(height: 14),
                if (id == null && projects.isNotEmpty)
                  const Card(
                      child: Padding(
                          padding: EdgeInsets.all(18),
                          child: Text(
                              'Choose a project to view its financial records.')))
                else if (loading && costs.isEmpty && variations.isEmpty)
                  const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()))
                else if (error != null)
                  Card(
                      child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(children: [
                      Text(error, textAlign: TextAlign.center),
                      TextButton(
                          onPressed: () =>
                              appState.refreshProjectFinanceRemote(id!),
                          child: const Text('Retry')),
                    ]),
                  ))
                else if (id != null) ...[
                  Row(
                    children: [
                      Expanded(
                          child: _MetricCard(
                              title: 'Estimated cost',
                              value: _money(estimated),
                              icon: Icons.calculate_outlined)),
                      const SizedBox(width: 10),
                      Expanded(
                          child: _MetricCard(
                              title: 'Actual cost',
                              value: _money(actual),
                              icon: Icons.receipt_long_outlined)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('BUDGET VS ACTUAL & COST FORECAST', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    const SizedBox(height: 12),
                    Wrap(spacing: 10, runSpacing: 10, children: [
                      _ForecastMetric('Approved budget', _money(forecast['approvedBudget'] ?? estimated)),
                      _ForecastMetric('Remaining budget', _money(forecast['remainingBudget'] ?? (estimated - actual))),
                      _ForecastMetric('Forecast at completion', _money(forecast['forecastAtCompletion'] ?? actual)),
                      _ForecastMetric('Projected variance', _money(forecast['projectedVariance'] ?? (estimated - actual))),
                    ]),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(value: ((((forecast['budgetUtilizationPercent'] as num?)?.toDouble() ?? (estimated == 0 ? 0 : actual * 100 / estimated)) / 100).clamp(0.0, 1.0).toDouble()), minHeight: 8),
                    const SizedBox(height: 6),
                    Text('Budget utilization: ${((forecast['budgetUtilizationPercent'] as num?)?.toDouble() ?? (estimated == 0 ? 0 : actual * 100 / estimated)).toStringAsFixed(1)}%'),
                    const SizedBox(height: 6),
                    Row(children: [
                      Icon((forecast['overBudgetRisk'] == true) ? Icons.warning_amber_rounded : Icons.info_outline, color: (forecast['overBudgetRisk'] == true) ? Colors.deepOrange : Colors.blueGrey, size: 18),
                      const SizedBox(width: 6),
                      Expanded(child: Text((forecast['overBudgetRisk'] == true) ? 'Current spend trend projects a cost above the approved budget.' : 'The current projection is within the approved budget.', style: const TextStyle(fontSize: 12))),
                    ]),
                    const SizedBox(height: 6),
                    Text('Method: ${forecast['forecastMethod'] ?? 'Waiting for forecast'} • As of ${forecast['asOfDate'] ?? '—'}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
                    const SizedBox(height: 4),
                    const Text('Forecast uses recorded cost-item actuals and project schedule dates; it is a planning estimate, not an accounting close.', style: TextStyle(fontSize: 11, color: Colors.black54)),
                  ]))),
                  const SizedBox(height: 20),
                  _sectionTitle('Project cost items', 'Add item', _addCostItem, showAction: !widget.readOnly),
                  if (costs.isEmpty)
                    const _EmptyCard(
                        text: 'No cost items recorded for this project.')
                  else
                    ...costs.map((row) => Card(
                          child: ListTile(
                            title: Text(
                                row['category']?.toString() ?? 'Cost item'),
                            subtitle: Text(
                                'Estimated: ${_money(row['estimatedCost'])} • Actual: ${_money(row['actualCost'])}\n${row['remarks'] ?? ''}'),
                            isThreeLine: true,
                            leading: const Icon(Icons.receipt_long_outlined),
                            trailing: widget.readOnly ? null : IconButton(
                              tooltip: 'Edit cost item',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _editCostItem(row),
                            ),
                          ),
                        )),
                  const SizedBox(height: 16),
                  _sectionTitle(
                      'BOQ variations', 'Add variation', _addVariation, showAction: !widget.readOnly),
                  if (variations.isEmpty)
                    const _EmptyCard(
                        text: 'No BOQ variations recorded for this project.')
                  else
                    ...variations.map((row) {
                      final approved = row['approved'] == true;
                      return Card(
                        child: ListTile(
                          leading: Icon(
                              approved
                                  ? Icons.verified_outlined
                                  : Icons.pending_actions,
                              color: approved ? Colors.green : Colors.orange),
                          title: Text(
                              row['description']?.toString() ?? 'Variation'),
                          subtitle: Text(
                              '${row['variationDate'] ?? ''} • ${approved ? 'Approved' : 'Pending approval'}'),
                          trailing: Text(_money(row['amount']),
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      );
                    }),
                  const SizedBox(height: 16),
                  _sectionTitle(
                      'Financial closure', 'Edit', () => _editClosure(closure), showAction: !widget.readOnly),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _ClosureLine(
                              label: 'Original contract value',
                              value: _money(closure['originalContractValue'])),
                          _ClosureLine(
                              label: 'Revised contract value',
                              value: _money(closure['revisedContractValue'])),
                          _ClosureLine(
                              label: 'Customer receipts',
                              value: _money(closure['customerReceipts'])),
                          _ClosureLine(
                              label: 'Supplier dues',
                              value: _money(closure['supplierDues'])),
                          _ClosureLine(
                              label: 'Subcontractor dues',
                              value: _money(closure['subcontractorDues'])),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ForecastMetric extends StatelessWidget {
  const _ForecastMetric(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => SizedBox(width: 145, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54)),
    const SizedBox(height: 3),
    Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
  ]));
}

class _MetricCard extends StatelessWidget {
  const _MetricCard(
      {required this.title, required this.value, required this.icon});
  final String title;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 4),
            Text(value,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          ]),
        ),
      );
}

class _ClosureLine extends StatelessWidget {
  const _ClosureLine({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          Expanded(child: Text(label)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
      );
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54)),
        ),
      );
}
