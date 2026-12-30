import 'package:flutter/material.dart';

import '../../core/theme_toggle_button.dart';
import '../../data/app_state.dart';

class FinanceOfficerTransactionsScreen extends StatefulWidget {
  const FinanceOfficerTransactionsScreen({super.key});

  @override
  State<FinanceOfficerTransactionsScreen> createState() =>
      _FinanceOfficerTransactionsScreenState();
}

class _FinanceOfficerTransactionsScreenState
    extends State<FinanceOfficerTransactionsScreen> {
  @override
  void initState() {
    super.initState();
    appState.refreshFinanceTransactionsRemote();
    appState.refreshProjectsRemote();
  }

  String _money(dynamic value) {
    final amount = int.tryParse(value?.toString() ?? '') ?? 0;
    return '₹ ${amount.toString()}';
  }

  Future<void> _showAddTransactionDialog() async {
    final titleController = TextEditingController();
    final noteController = TextEditingController();
    final amountController = TextEditingController();
    var selectedProjectId = '';
    var isIncome = false;
    var selectedDate = DateTime.now();
    var saving = false;
    String? formError;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Add finance transaction'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'Transaction title *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Description / note',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Amount (₹) *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: selectedProjectId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Project',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: '',
                        child: Text('General / no project'),
                      ),
                      ...appState.remoteProjects.map((project) {
                        final id = project['id']?.toString() ?? '';
                        final name = project['name']?.toString() ?? id;
                        return DropdownMenuItem(
                          value: id,
                          child: Text('$name ($id)',
                              overflow: TextOverflow.ellipsis),
                        );
                      }),
                    ],
                    onChanged: saving
                        ? null
                        : (value) => setDialogState(
                              () => selectedProjectId = value ?? '',
                            ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<bool>(
                    value: isIncome,
                    decoration: const InputDecoration(
                      labelText: 'Transaction type',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: false, child: Text('Expense')),
                      DropdownMenuItem(value: true, child: Text('Income')),
                    ],
                    onChanged: saving
                        ? null
                        : (value) => setDialogState(
                              () => isIncome = value ?? false,
                            ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Date: ${selectedDate.day.toString().padLeft(2, '0')}/'
                          '${selectedDate.month.toString().padLeft(2, '0')}/'
                          '${selectedDate.year}',
                        ),
                      ),
                      TextButton(
                        onPressed: saving
                            ? null
                            : () async {
                                final picked = await showDatePicker(
                                  context: dialogContext,
                                  initialDate: selectedDate,
                                  firstDate: DateTime(2000),
                                  lastDate: DateTime(2100),
                                );
                                if (picked != null) {
                                  setDialogState(() => selectedDate = picked);
                                }
                              },
                        child: const Text('Choose date'),
                      ),
                    ],
                  ),
                  if (formError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      formError!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ],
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
                      final amount = int.tryParse(amountController.text.trim());
                      if (titleController.text.trim().isEmpty ||
                          amount == null ||
                          amount <= 0) {
                        setDialogState(() => formError =
                            'Enter a title and a valid amount greater than zero.');
                        return;
                      }
                      setDialogState(() {
                        saving = true;
                        formError = null;
                      });
                      final error =
                          await appState.createFinanceTransactionRemote(
                        projectId: selectedProjectId.isEmpty
                            ? null
                            : selectedProjectId,
                        title: titleController.text,
                        note: noteController.text,
                        amount: amount,
                        income: isIncome,
                        txnDate: selectedDate,
                      );
                      if (!mounted) return;
                      if (error != null) {
                        setDialogState(() {
                          saving = false;
                          formError = error;
                        });
                      } else {
                        Navigator.pop(dialogContext);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Transaction saved.')),
                        );
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save transaction'),
            ),
          ],
        ),
      ),
    );
    titleController.dispose();
    noteController.dispose();
    amountController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Finance Transactions'),
        actions: const [KnrThemeToggleButton()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddTransactionDialog,
        icon: const Icon(Icons.add),
        label: const Text('Add transaction'),
      ),
      body: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final rows = appState.remoteFinanceTransactions;
          final income = appState.financeIncomeTotal;
          final expenses = appState.financeExpenseTotal;
          return RefreshIndicator(
            onRefresh: appState.refreshFinanceTransactionsRemote,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              children: [
                Row(
                  children: [
                    Expanded(
                        child: _SummaryCard(
                      title: 'Income',
                      amount: _money(income),
                      icon: Icons.trending_up,
                      color: Colors.green,
                    )),
                    const SizedBox(width: 10),
                    Expanded(
                        child: _SummaryCard(
                      title: 'Expenses',
                      amount: _money(expenses),
                      icon: Icons.trending_down,
                      color: Colors.deepOrange,
                    )),
                  ],
                ),
                const SizedBox(height: 10),
                _SummaryCard(
                  title: 'Net balance',
                  amount: _money(income - expenses),
                  icon: Icons.account_balance_wallet_outlined,
                  color: Colors.blue,
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Recent transactions',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Refresh',
                      onPressed: appState.financeTransactionsLoading
                          ? null
                          : appState.refreshFinanceTransactionsRemote,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
                if (appState.financeTransactionsLoading && rows.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(28),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (appState.financeTransactionsError != null &&
                    rows.isEmpty)
                  _MessagePanel(
                    message: appState.financeTransactionsError!,
                    actionLabel: 'Retry',
                    onPressed: appState.refreshFinanceTransactionsRemote,
                  )
                else if (rows.isEmpty)
                  const _MessagePanel(
                    message: 'No finance transactions have been recorded yet.',
                  )
                else
                  ...rows.map((row) {
                    final isIncome = row['income'] == true;
                    final title = row['title']?.toString() ?? 'Transaction';
                    final note = row['note']?.toString() ?? '';
                    final projectId = row['projectId']?.toString() ?? '';
                    final date = row['txnDate']?.toString() ?? '';
                    final status = row['status']?.toString() ?? '—';
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              (isIncome ? Colors.green : Colors.deepOrange)
                                  .withValues(alpha: 0.12),
                          child: Icon(
                            isIncome ? Icons.south_west : Icons.north_east,
                            color: isIncome ? Colors.green : Colors.deepOrange,
                          ),
                        ),
                        title: Text(title,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text([
                          if (note.isNotEmpty) note,
                          if (projectId.isNotEmpty) 'Project: $projectId',
                          if (date.isNotEmpty) date,
                          'Status: $status',
                        ].join(' • ')),
                        isThreeLine: true,
                        trailing: Text(
                          '${isIncome ? '+' : '-'}${_money(row['amount'])}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isIncome ? Colors.green : Colors.deepOrange,
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
  });

  final String title;
  final String amount;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 4),
            Text(
              amount,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessagePanel extends StatelessWidget {
  const _MessagePanel({
    required this.message,
    this.actionLabel,
    this.onPressed,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(message, textAlign: TextAlign.center),
            if (actionLabel != null && onPressed != null) ...[
              const SizedBox(height: 10),
              TextButton(onPressed: onPressed, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
