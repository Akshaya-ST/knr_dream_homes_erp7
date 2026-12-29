import 'package:flutter/material.dart';
import '../../core/theme_toggle_button.dart';
import '../../data/app_state.dart';

class StockPurchaseMaterialsScreen extends StatefulWidget {
  const StockPurchaseMaterialsScreen({super.key});
  @override
  State<StockPurchaseMaterialsScreen> createState() =>
      _StockPurchaseMaterialsScreenState();
}

class _StockPurchaseMaterialsScreenState
    extends State<StockPurchaseMaterialsScreen>
    with SingleTickerProviderStateMixin {
  String? projectId;
  late final TabController tabs;

  @override
  void initState() {
    super.initState();
    tabs = TabController(length: 3, vsync: this);
    appState.refreshProjectsRemote().then((_) {
      if (!mounted || appState.remoteProjects.isEmpty) return;
      final id = appState.remoteProjects.first['id']?.toString();
      if (id != null && id.isNotEmpty) {
        setState(() => projectId = id);
        appState.refreshMaterialsRemote(id);
      }
    });
  }

  @override
  void dispose() {
    tabs.dispose();
    super.dispose();
  }

  Future<void> _form({
    required String title,
    required List<String> keys,
    required List<String> labels,
    required Set<String> numeric,
    required Future<String?> Function(Map<String, String>, DateTime) submit,
  }) async {
    final fields = {for (final key in keys) key: TextEditingController()};
    var date = DateTime.now();
    var saving = false;
    String? error;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: 450,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                for (var i = 0; i < keys.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextField(
                      controller: fields[keys[i]],
                      keyboardType: numeric.contains(keys[i])
                          ? const TextInputType.numberWithOptions(decimal: true)
                          : TextInputType.text,
                      decoration: InputDecoration(
                          labelText: labels[i],
                          border: const OutlineInputBorder()),
                    ),
                  ),
                Row(children: [
                  Expanded(
                      child:
                          Text('Date: ${date.day}/${date.month}/${date.year}')),
                  TextButton(
                    onPressed: saving
                        ? null
                        : () async {
                            final picked = await showDatePicker(
                                context: ctx,
                                initialDate: date,
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100));
                            if (picked != null) setDialog(() => date = picked);
                          },
                    child: const Text('Choose date'),
                  ),
                ]),
                if (error != null)
                  Text(error!, style: const TextStyle(color: Colors.red)),
              ]),
            ),
          ),
          actions: [
            TextButton(
                onPressed: saving ? null : () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      final values = {
                        for (final e in fields.entries)
                          e.key: e.value.text.trim()
                      };
                      setDialog(() {
                        saving = true;
                        error = null;
                      });
                      final result = await submit(values, date);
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
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
    for (final c in fields.values) {
      c.dispose();
    }
  }

  double _num(Map<String, String> v, String key, {double fallback = 0}) =>
      v[key]?.isEmpty == true ? fallback : double.tryParse(v[key] ?? '') ?? -1;

  Future<void> _addPlan() => _form(
        title: 'Add material plan',
        keys: const [
          'material',
          'unit',
          'plannedQty',
          'issuedQty',
          'actualQty',
          'wastageQty',
          'returnQty',
          'estimatedRate',
          'actualRate'
        ],
        labels: const [
          'Material *',
          'Unit *',
          'Planned quantity *',
          'Issued quantity',
          'Actual quantity',
          'Wastage quantity',
          'Returned quantity',
          'Estimated rate (₹)',
          'Actual rate (₹)'
        ],
        numeric: const {
          'plannedQty',
          'issuedQty',
          'actualQty',
          'wastageQty',
          'returnQty',
          'estimatedRate',
          'actualRate'
        },
        submit: (v, _) {
          final vals = [
            'plannedQty',
            'issuedQty',
            'actualQty',
            'wastageQty',
            'returnQty',
            'estimatedRate',
            'actualRate'
          ].map((k) => _num(v, k)).toList();
          if ((v['material'] ?? '').isEmpty ||
              (v['unit'] ?? '').isEmpty ||
              vals.any((x) => x < 0)) {
            return Future.value(
                'Enter a material, unit and valid non-negative values.');
          }
          return appState.saveMaterialPlanRemote(
              projectId: projectId!,
              material: v['material']!,
              unit: v['unit']!,
              plannedQty: vals[0],
              issuedQty: vals[1],
              actualQty: vals[2],
              wastageQty: vals[3],
              returnQty: vals[4],
              estimatedRate: vals[5],
              actualRate: vals[6]);
        },
      );

  Future<void> _addGrn() => _form(
        title: 'Record goods received (GRN)',
        keys: const [
          'vendor',
          'material',
          'receivedQty',
          'unit',
          'poId',
          'challanNo',
          'remarks'
        ],
        labels: const [
          'Vendor *',
          'Material *',
          'Received quantity *',
          'Unit *',
          'Purchase order ID',
          'Challan number',
          'Remarks'
        ],
        numeric: const {'receivedQty'},
        submit: (v, date) {
          final qty = _num(v, 'receivedQty', fallback: -1);
          if (qty <= 0) {
            return Future.value('Received quantity must be greater than zero.');
          }
          return appState.saveGoodsReceiptRemote(
              projectId: projectId!,
              vendor: v['vendor'] ?? '',
              material: v['material'] ?? '',
              receivedQty: qty,
              unit: v['unit'] ?? '',
              receivedDate: date,
              poId: v['poId'] ?? '',
              challanNo: v['challanNo'] ?? '',
              remarks: v['remarks'] ?? '');
        },
      );

  Future<void> _addIssue() => _form(
        title: 'Issue material to site',
        keys: const [
          'material',
          'quantity',
          'unit',
          'issuedTo',
          'stageNumber',
          'remarks'
        ],
        labels: const [
          'Material *',
          'Quantity *',
          'Unit *',
          'Issued to *',
          'Stage number (optional)',
          'Remarks'
        ],
        numeric: const {'quantity', 'stageNumber'},
        submit: (v, date) {
          final qty = _num(v, 'quantity', fallback: -1);
          final stageText = v['stageNumber'] ?? '';
          final stage = stageText.isEmpty ? null : int.tryParse(stageText);
          if (qty <= 0 ||
              (stageText.isNotEmpty && (stage == null || stage < 1))) {
            return Future.value(
                'Enter a valid quantity and optional positive stage number.');
          }
          return appState.saveMaterialIssueRemote(
              projectId: projectId!,
              material: v['material'] ?? '',
              quantity: qty,
              unit: v['unit'] ?? '',
              issuedTo: v['issuedTo'] ?? '',
              issueDate: date,
              stageNumber: stage,
              remarks: v['remarks'] ?? '');
        },
      );

  Widget _rows(List<Map<String, dynamic>> rows, String empty, VoidCallback add,
          String label, Widget Function(Map<String, dynamic>) tile) =>
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
            ...rows.map((r) => Card(
                margin: const EdgeInsets.only(bottom: 10), child: tile(r))),
        ],
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: const Text('Materials & Inventory'),
            bottom: TabBar(controller: tabs, isScrollable: true, tabs: const [
              Tab(text: 'Material Plans'),
              Tab(text: 'Goods Received'),
              Tab(text: 'Material Issues')
            ]),
            actions: const [KnrThemeToggleButton()],
        ),
        body: ListenableBuilder(
          listenable: appState,
          builder: (context, _) {
            final projects = appState.remoteProjects;
            final id = projectId;
            final loading =
                id != null && appState.materialsLoading.contains(id);
            final error = id == null ? null : appState.materialsErrors[id];
            final plans = id == null
                ? const <Map<String, dynamic>>[]
                : appState.remoteMaterialPlans[id] ?? const [];
            final grns = id == null
                ? const <Map<String, dynamic>>[]
                : appState.remoteGoodsReceipts[id] ?? const [];
            final issues = id == null
                ? const <Map<String, dynamic>>[]
                : appState.remoteMaterialIssues[id] ?? const [];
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
                                      child: Text(p['name']?.toString() ?? pid,
                                          overflow: TextOverflow.ellipsis));
                                }).toList(),
                                onChanged: (v) {
                                  if (v == null) return;
                                  setState(() => projectId = v);
                                  appState.refreshMaterialsRemote(v);
                                })),
                    IconButton(
                        tooltip: 'Refresh',
                        onPressed: id == null || loading
                            ? null
                            : () => appState.refreshMaterialsRemote(id),
                        icon: const Icon(Icons.refresh))
                  ])),
              if (error != null)
                MaterialBanner(content: Text(error), actions: [
                  TextButton(
                      onPressed: () => appState.refreshMaterialsRemote(id!),
                      child: const Text('Retry'))
                ]),
              Expanded(
                  child: id == null
                      ? const Center(
                          child: Text(
                              'Select a project to view material records.'))
                      : loading &&
                              plans.isEmpty &&
                              grns.isEmpty &&
                              issues.isEmpty
                          ? const Center(child: CircularProgressIndicator())
                          : TabBarView(controller: tabs, children: [
                              _rows(
                                  plans,
                                  'No material plans recorded.',
                                  _addPlan,
                                  'Add material plan',
                                  (r) => ListTile(
                                      leading: const Icon(
                                          Icons.inventory_2_outlined),
                                      title: Text(r['material']?.toString() ??
                                          'Material'),
                                      subtitle: Text(
                                          'Planned: ${r['plannedQty']} ${r['unit'] ?? ''} • Issued: ${r['issuedQty']} • Actual: ${r['actualQty']}\nWastage: ${r['wastageQty']} • Returned: ${r['returnQty']}\nEstimated rate: ₹${r['estimatedRate']} • Actual rate: ₹${r['actualRate']}'),
                                      isThreeLine: true)),
                              _rows(
                                  grns,
                                  'No goods receipt notes recorded.',
                                  _addGrn,
                                  'Record GRN',
                                  (r) => ListTile(
                                      leading: const Icon(
                                          Icons.local_shipping_outlined),
                                      title: Text(r['material']?.toString() ??
                                          'Received material'),
                                      subtitle: Text(
                                          'GRN: ${r['id']} • Vendor: ${r['vendor']}\nQuantity: ${r['receivedQty']} ${r['unit']} • Date: ${r['receivedDate']}\nPO: ${r['poId'] ?? '—'} • Challan: ${r['challanNo'] ?? '—'}'),
                                      isThreeLine: true)),
                              _rows(
                                  issues,
                                  'No material issues recorded.',
                                  _addIssue,
                                  'Issue material',
                                  (r) => ListTile(
                                      leading:
                                          const Icon(Icons.outbox_outlined),
                                      title: Text(r['material']?.toString() ??
                                          'Issued material'),
                                      subtitle: Text(
                                          'Issue: ${r['id']} • Quantity: ${r['quantity']} ${r['unit']}\nIssued to: ${r['issuedTo']} • Date: ${r['issueDate']}\nStage: ${r['stageNumber'] ?? '—'} • ${r['remarks'] ?? ''}'),
                                      isThreeLine: true)),
                            ]))
            ]);
          },
        ),
      );
}
