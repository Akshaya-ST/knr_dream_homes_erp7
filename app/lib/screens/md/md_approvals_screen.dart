import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../widgets/common.dart';

class MdApprovalsScreen extends StatefulWidget {
  const MdApprovalsScreen({super.key});

  @override
  State<MdApprovalsScreen> createState() => _MdApprovalsScreenState();
}

class _MdApprovalsScreenState extends State<MdApprovalsScreen> {
  @override
  void initState() {
    super.initState();
    appState.refreshApprovalsRemote();
  }

  Future<void> _respond(
    ApprovalRequest request, {
    required String status,
    String reason = '',
  }) async {
    final error = await appState.respondToApprovalRemote(
      request,
      status: status,
      reason: reason,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Approval ${request.id} updated to $status.'),
      ),
    );
  }

  Future<void> _showReasonDialog(
    ApprovalRequest request, {
    required bool review,
  }) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(review ? 'Request Further Review' : 'Terminate Approval'),
        content: TextField(
          controller: controller,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: review ? 'Review details' : 'Reason for termination',
            hintText: 'Enter the reason or clarification required',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isEmpty) return;
              Navigator.pop(ctx, value);
            },
            child: const Text('CONTINUE'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason == null || reason.isEmpty || !mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm decision'),
        content: Text(
          review
              ? 'Mark ${request.id} as NEED REVIEW?'
              : 'Terminate ${request.id}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('BACK'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('CONFIRM'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _respond(
        request,
        status: review ? 'NEED REVIEW' : 'TERMINATED',
        reason: reason,
      );
    }
  }

  Future<void> _showDetails(ApprovalRequest request) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(request.title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${request.id} • ${request.status.label}'),
              const SizedBox(height: 8),
              Text('From: ${request.senderName} (${request.senderRole})'),
              const SizedBox(height: 12),
              if (request.amount > 0)
                Text('Requested amount: ${inr(request.amount)}'),
              const SizedBox(height: 12),
              Text(request.message),
              if (request.attachments.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Text('ATTACHMENTS',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                ...request.attachments.map(
                  (file) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.attach_file),
                    title: Text(file),
                  ),
                ),
              ],
              if (request.responseReason.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text('RESPONSE REMARKS',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                Text(request.responseReason),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CLOSE'),
          ),
          if (request.status == ApprovalRequestStatus.pending) ...[
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _showReasonDialog(request, review: true);
              },
              child: const Text('NEED REVIEW'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _showReasonDialog(request, review: false);
              },
              child: const Text('TERMINATE'),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.pop(ctx);
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (confirmContext) => AlertDialog(
                    title: const Text('Confirm approval'),
                    content: Text('Proceed with ${request.id}?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(confirmContext, false),
                        child: const Text('CANCEL'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(confirmContext, true),
                        child: const Text('PROCEED'),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  await _respond(request, status: 'PROCEEDED');
                }
              },
              child: const Text('PROCEED'),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final requests = appState.approvalRequests;
        return Scaffold(
          backgroundColor: KnrColors.background,
          appBar: const KnrHeader(
            title: 'MD • Waiting for Approval',
            showBack: true,
          ),
          body: RefreshIndicator(
            onRefresh: appState.refreshApprovalsRemote,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                if (appState.approvalsLoading && requests.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (appState.approvalsError != null && requests.isEmpty)
                  Column(
                    children: [
                      Text(
                        appState.approvalsError!,
                        style: const TextStyle(color: KnrColors.red),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: appState.refreshApprovalsRemote,
                        icon: const Icon(Icons.refresh),
                        label: const Text('RETRY'),
                      ),
                    ],
                  )
                else if (requests.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(28),
                    child: Text(
                      'No approval requests received from the backend.',
                      textAlign: TextAlign.center,
                    ),
                  )
                else ...[
                  Text(
                    '${requests.where((r) => r.status == ApprovalRequestStatus.pending).length} PENDING REQUEST(S)',
                    style: const TextStyle(
                      color: KnrColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...requests.map((request) {
                    final pending =
                        request.status == ApprovalRequestStatus.pending;
                    return Card(
                      color: Colors.white,
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: pending
                              ? KnrColors.primary.withValues(alpha: 0.35)
                              : KnrColors.border,
                        ),
                      ),
                      child: ListTile(
                        onTap: () => _showDetails(request),
                        contentPadding: const EdgeInsets.all(14),
                        title: Text(
                          request.title,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(request.message,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 7),
                              Text(
                                'From: ${request.senderName} • ${dmy(request.timestamp)}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: KnrColors.muted,
                                ),
                              ),
                              if (request.amount > 0)
                                Text(inr(request.amount)),
                              const SizedBox(height: 5),
                              Text(
                                request.status.label,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: pending
                                      ? KnrColors.amber
                                      : KnrColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
