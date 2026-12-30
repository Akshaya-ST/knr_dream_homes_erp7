import 'package:flutter/material.dart';

import '../../core/theme_toggle_button.dart';
import '../../data/app_state.dart';

class FinanceOfficerReportsScreen extends StatefulWidget {
  const FinanceOfficerReportsScreen({super.key});

  @override
  State<FinanceOfficerReportsScreen> createState() =>
      _FinanceOfficerReportsScreenState();
}

class _FinanceOfficerReportsScreenState
    extends State<FinanceOfficerReportsScreen> {
  bool loading = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    await Future.wait([
      appState.refreshProjectsRemote(),
      appState.refreshFinanceTransactionsRemote(),
    ]);
    if (!mounted) return;
    final projectIds = appState.remoteProjects
        .map((p) => p['id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toList();
    for (final id in projectIds) {
      await appState.refreshProjectFinanceRemote(id);
      if (!mounted) return;
    }
    setState(() {
      loading = false;
      error = appState.financeTransactionsError ??
          appState.projectsError ??
          (projectIds.any((id) => appState.projectFinanceErrors.containsKey(id))
              ? 'Some project cost reports could not be loaded.'
              : null);
    });
  }

  int _number(dynamic value) => int.tryParse(value?.toString() ?? '') ?? 0;
  String _money(int value) => '₹ ${value.toString()}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Finance Reports & Analytics'),
        actions: [
          IconButton(
            tooltip: 'Refresh reports',
            onPressed: loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
          const KnrThemeToggleButton(),
        ],
      ),
      body: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final transactions = appState.remoteFinanceTransactions;
          final income = transactions
              .where((r) => r['income'] == true)
              .fold<int>(0, (s, r) => s + _number(r['amount']));
          final expenses = transactions
              .where((r) => r['income'] != true)
              .fold<int>(0, (s, r) => s + _number(r['amount']));
          final costs = appState.remoteProjectCostItems.values
              .expand((items) => items)
              .toList();
          final estimated =
              costs.fold<int>(0, (s, r) => s + _number(r['estimatedCost']));
          final actual =
              costs.fold<int>(0, (s, r) => s + _number(r['actualCost']));
          return RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (loading) const LinearProgressIndicator(),
                if (error != null)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.info_outline),
                      title: Text(error!),
                      subtitle: const Text(
                          'The report may be incomplete. Refresh after checking the backend connection and permissions.'),
                    ),
                  ),
                Text('Financial overview',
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
                    _metric('Total income', _money(income), Icons.trending_up),
                    _metric('Total expenses', _money(expenses),
                        Icons.trending_down),
                    _metric('Net cash movement', _money(income - expenses),
                        Icons.account_balance),
                    _metric('Recorded transactions', '${transactions.length}',
                        Icons.receipt_long),
                    _metric('Estimated project costs', _money(estimated),
                        Icons.request_quote),
                    _metric(
                        'Actual project costs', _money(actual), Icons.payments),
                    _metric('Cost variance', _money(actual - estimated),
                        Icons.compare_arrows),
                    _metric('Projects included',
                        '${appState.remoteProjects.length}', Icons.apartment),
                  ],
                ),
                const SizedBox(height: 24),
                Text('Project-wise cost summary',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                if (appState.remoteProjects.isEmpty && !loading)
                  const Card(
                      child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No projects are available for this account.'),
                  ))
                else
                  for (final project in appState.remoteProjects)
                    Builder(builder: (context) {
                      final id = project['id']?.toString() ?? '';
                      final name = project['name']?.toString() ?? id;
                      final items =
                          appState.remoteProjectCostItems[id] ?? const [];
                      final projectEstimated = items.fold<int>(
                          0, (s, r) => s + _number(r['estimatedCost']));
                      final projectActual = items.fold<int>(
                          0, (s, r) => s + _number(r['actualCost']));
                      final projectTransactions = transactions
                          .where((r) => r['projectId']?.toString() == id)
                          .toList();
                      final projectIncome = projectTransactions
                          .where((r) => r['income'] == true)
                          .fold<int>(0, (s, r) => s + _number(r['amount']));
                      final projectExpenses = projectTransactions
                          .where((r) => r['income'] != true)
                          .fold<int>(0, (s, r) => s + _number(r['amount']));
                      final projectError = appState.projectFinanceErrors[id];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ExpansionTile(
                          title: Text(name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                              'Estimated: ${_money(projectEstimated)} • Actual: ${_money(projectActual)}'),
                          childrenPadding:
                              const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          children: [
                            if (projectError != null)
                              Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(projectError,
                                      style:
                                          const TextStyle(color: Colors.red))),
                            _detail('Cost items', '${items.length}'),
                            _detail('Estimated cost', _money(projectEstimated)),
                            _detail('Actual cost', _money(projectActual)),
                            _detail('Cost variance',
                                _money(projectActual - projectEstimated)),
                            _detail(
                                'Transaction income', _money(projectIncome)),
                            _detail('Transaction expenses',
                                _money(projectExpenses)),
                          ],
                        ),
                      );
                    }),
                const SizedBox(height: 24),
                Text('Recent transactions',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                if (transactions.isEmpty && !loading)
                  const Card(
                      child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No finance transactions have been recorded.'),
                  ))
                else
                  for (final row in transactions.take(12))
                    Card(
                      child: ListTile(
                        leading: Icon(
                          row['income'] == true
                              ? Icons.call_received
                              : Icons.call_made,
                          color: row['income'] == true
                              ? Colors.green
                              : Colors.deepOrange,
                        ),
                        title: Text(row['title']?.toString() ?? 'Transaction'),
                        subtitle: Text(
                          '${row['txnDate'] ?? 'Date unavailable'} • '
                          '${row['projectId'] ?? 'General'}',
                        ),
                        trailing: Text(_money(_number(row['amount']))),
                      ),
                    ),
                const SizedBox(height: 28),
                const Text(
                  'Figures are calculated from finance transactions and project cost items available to the signed-in Finance Officer. Cost items and cash transactions are separate records; do not add them together as one accounting balance.',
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
        child: Row(children: [
          Expanded(child: Text(label)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
      );
}
