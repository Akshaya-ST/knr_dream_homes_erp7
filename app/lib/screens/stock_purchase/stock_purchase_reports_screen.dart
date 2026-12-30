import 'package:flutter/material.dart';

import '../../core/theme_toggle_button.dart';
import '../../data/app_state.dart';

class StockPurchaseReportsScreen extends StatefulWidget {
  const StockPurchaseReportsScreen({super.key});

  @override
  State<StockPurchaseReportsScreen> createState() =>
      _StockPurchaseReportsScreenState();
}

class _StockPurchaseReportsScreenState
    extends State<StockPurchaseReportsScreen> {
  bool loading = false;
  String? loadError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      loadError = null;
    });
    await appState.refreshProjectsRemote();
    if (!mounted) return;
    final projects = List<Map<String, dynamic>>.from(appState.remoteProjects);
    for (final project in projects) {
      final id = project['id']?.toString() ?? '';
      if (id.isEmpty) continue;
      await appState.refreshMaterialsRemote(id);
      if (!mounted) return;
    }
    final failed = appState.projectsError != null ||
        projects.any((p) {
          final id = p['id']?.toString() ?? '';
          return appState.materialsErrors[id] != null;
        });
    setState(() {
      loading = false;
      if (failed) {
        loadError =
            'Some inventory records could not be loaded. Available figures are shown; check backend connectivity and materials permissions, then refresh.';
      }
    });
  }

  double _num(dynamic value) => double.tryParse(value?.toString() ?? '') ?? 0;

  String _qty(double value) =>
      value.toStringAsFixed(value == value.roundToDouble() ? 0 : 2);

  String _money(double value) => '₹ ${_qty(value)}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventory Reports & Analytics'),
        actions: [
          IconButton(
            tooltip: 'Refresh reports',
            onPressed: loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
          const KnrThemeToggleButton(),
        ],
      ),
      body: AnimatedBuilder(
        animation: appState,
        builder: (context, _) {
          final projects = appState.remoteProjects;
          final plans = appState.remoteMaterialPlans.values
              .expand((rows) => rows)
              .toList();
          final grns = appState.remoteGoodsReceipts.values
              .expand((rows) => rows)
              .toList();
          final issues = appState.remoteMaterialIssues.values
              .expand((rows) => rows)
              .toList();

          final plannedQty =
              plans.fold<double>(0, (s, r) => s + _num(r['plannedQty']));
          final plannedIssued =
              plans.fold<double>(0, (s, r) => s + _num(r['issuedQty']));
          final actualQty =
              plans.fold<double>(0, (s, r) => s + _num(r['actualQty']));
          final wastageQty =
              plans.fold<double>(0, (s, r) => s + _num(r['wastageQty']));
          final returnedQty =
              plans.fold<double>(0, (s, r) => s + _num(r['returnQty']));
          final receivedQty =
              grns.fold<double>(0, (s, r) => s + _num(r['receivedQty']));
          final issuedQty =
              issues.fold<double>(0, (s, r) => s + _num(r['quantity']));
          final estimatedValue = plans.fold<double>(0,
              (s, r) => s + _num(r['plannedQty']) * _num(r['estimatedRate']));
          final actualValue = plans.fold<double>(
              0, (s, r) => s + _num(r['actualQty']) * _num(r['actualRate']));
          final materialNames = plans
              .map((r) => r['material']?.toString().trim() ?? '')
              .where((name) => name.isNotEmpty)
              .toSet();

          return RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                if (loading) const LinearProgressIndicator(),
                if (loadError != null)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.info_outline),
                      title: Text(loadError!),
                    ),
                  ),
                Text('Inventory overview',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount:
                      MediaQuery.of(context).size.width > 650 ? 4 : 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.65,
                  children: [
                    _metric('Projects', '${projects.length}', Icons.apartment),
                    _metric('Material types', '${materialNames.length}',
                        Icons.category_outlined),
                    _metric('Planned quantity', _qty(plannedQty),
                        Icons.assignment_outlined),
                    _metric('Quantity received', _qty(receivedQty),
                        Icons.move_to_inbox_outlined),
                    _metric('Plan issued quantity', _qty(plannedIssued),
                        Icons.outbox_outlined),
                    _metric('Issue records quantity', _qty(issuedQty),
                        Icons.local_shipping_outlined),
                    _metric('Recorded actual quantity', _qty(actualQty),
                        Icons.fact_check_outlined),
                    _metric('Recorded wastage', _qty(wastageQty),
                        Icons.delete_outline),
                    _metric('Returned quantity', _qty(returnedQty),
                        Icons.keyboard_return),
                    _metric('Estimated plan value', _money(estimatedValue),
                        Icons.request_quote_outlined),
                    _metric('Actual plan value', _money(actualValue),
                        Icons.payments_outlined),
                    _metric(
                        'Plan value variance',
                        _money(actualValue - estimatedValue),
                        Icons.compare_arrows),
                  ],
                ),
                const SizedBox(height: 24),
                Text('Project-wise inventory summary',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                if (projects.isEmpty && !loading)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No project records are available.'),
                    ),
                  ),
                for (final project in projects)
                  Builder(builder: (context) {
                    final id = project['id']?.toString() ?? '';
                    final name = project['name']?.toString() ?? id;
                    final projectPlans =
                        appState.remoteMaterialPlans[id] ?? const [];
                    final projectGrns =
                        appState.remoteGoodsReceipts[id] ?? const [];
                    final projectIssues =
                        appState.remoteMaterialIssues[id] ?? const [];
                    final pQty = projectPlans.fold<double>(
                        0, (s, r) => s + _num(r['plannedQty']));
                    final rQty = projectGrns.fold<double>(
                        0, (s, r) => s + _num(r['receivedQty']));
                    final iQty = projectIssues.fold<double>(
                        0, (s, r) => s + _num(r['quantity']));
                    final wQty = projectPlans.fold<double>(
                        0, (s, r) => s + _num(r['wastageQty']));
                    final error = appState.materialsErrors[id];

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ExpansionTile(
                        title: Text(name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          'Plans: ${projectPlans.length} • GRNs: ${projectGrns.length} • Issues: ${projectIssues.length}',
                        ),
                        childrenPadding:
                            const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        children: [
                          if (error != null)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(error,
                                  style: const TextStyle(color: Colors.red)),
                            ),
                          _detail('Planned quantity', _qty(pQty)),
                          _detail('Received quantity', _qty(rQty)),
                          _detail(
                              'Issued quantity from issue records', _qty(iQty)),
                          _detail('Recorded wastage', _qty(wQty)),
                          const Divider(),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text('Material plan breakdown',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          if (projectPlans.isEmpty)
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: Text('No material plans recorded.'),
                            ),
                          for (final row in projectPlans)
                            _detail(
                              '${row['material'] ?? 'Material'} (${row['unit'] ?? '-'})',
                              'Plan ${_qty(_num(row['plannedQty']))} • Actual ${_qty(_num(row['actualQty']))}',
                            ),
                          const Divider(),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text('Recent goods receipts',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          for (final row in projectGrns.take(5))
                            _detail(
                              '${row['material'] ?? 'Material'} • ${row['vendor'] ?? 'Vendor'}',
                              '${_qty(_num(row['receivedQty']))} ${row['unit'] ?? ''}',
                            ),
                          const Divider(),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text('Recent material issues',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          for (final row in projectIssues.take(5))
                            _detail(
                              '${row['material'] ?? 'Material'} • ${row['issuedTo'] ?? 'Recipient'}',
                              '${_qty(_num(row['quantity']))} ${row['unit'] ?? ''}',
                            ),
                        ],
                      ),
                    );
                  }),
                const SizedBox(height: 20),
                const Text(
                  'Reporting notes: these figures are sums of recorded project material plans, goods receipt notes and material issue records. Plan quantities, GRN quantities and issue quantities are separate measures and must not be added together. Estimated and actual values are calculated from plannedQty × estimatedRate and actualQty × actualRate. This backend does not currently provide a verified central stock balance or reorder threshold, so this report does not claim live on-hand stock or low-stock alerts.',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _metric(String label, String value, IconData icon) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, size: 20),
              Text(value,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold)),
              Text(label, style: const TextStyle(fontSize: 11)),
            ],
          ),
        ),
      );

  Widget _detail(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            const SizedBox(width: 8),
            Flexible(
              child: Text(value,
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
}
