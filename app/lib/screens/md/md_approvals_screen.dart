import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../widgets/common.dart';

class MdApprovalsScreen extends StatelessWidget {
  const MdApprovalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final list = appState.approvalRequests;

        return Scaffold(
          backgroundColor: KnrColors.background,
          appBar: const KnrHeader(
            title: 'MD • Waiting for Approval',
            showBack: true,
          ),
          body: list.isEmpty
              ? const Center(
                  child: Text(
                    'No approval requests received.',
                    style: TextStyle(color: Colors.black54),
                  ),
                )
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final req = list[i];
                    final isPending =
                        req.status == ApprovalRequestStatus.pending;
                    return Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _showApprovalDetailPopup(context, req),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isPending
                                  ? KnrColors.primary.withValues(alpha: 0.35)
                                  : KnrColors.border,
                              width: isPending ? 1.4 : 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor:
                                        KnrColors.primary.withValues(alpha: 0.12),
                                    child: const Icon(
                                      Icons.fact_check_outlined,
                                      size: 20,
                                      color: KnrColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      req.title,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  _StatusChip(status: req.status),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                req.message,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.black87,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'From: ${req.senderName} (${req.senderRole})',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: KnrColors.muted,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  if (req.amount > 0)
                                    Text(
                                      inr(req.amount),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: KnrColors.primary,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${req.id} • ${dmy(req.timestamp)} • ${req.attachments.length} attachment(s)',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: KnrColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }

  void _showApprovalDetailPopup(BuildContext context, ApprovalRequest req) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 620),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: const BoxDecoration(
                  color: KnrColors.primary,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      tooltip: 'Back',
                      onPressed: () => Navigator.pop(ctx),
                    ),
                    Expanded(
                      child: Text(
                        req.id,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    _StatusChip(status: req.status),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        req.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: KnrColors.primaryDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'From: ${req.senderName} (${req.senderRole}) • ${dmy(req.timestamp)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: KnrColors.muted,
                        ),
                      ),
                      if (req.amount > 0) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: KnrColors.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Requested Amount: ${inr(req.amount)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: KnrColors.primary,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      const Text(
                        'MESSAGE / DETAILS',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: KnrColors.primary,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        req.message,
                        style: const TextStyle(
                          fontSize: 13.5,
                          height: 1.45,
                          color: Colors.black87,
                        ),
                      ),
                      if (req.attachments.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        const Text(
                          'IMAGES / FILES ATTACHED',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: KnrColors.primary,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...req.attachments.map(
                          (file) => Card(
                            elevation: 0,
                            margin: const EdgeInsets.only(bottom: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: const BorderSide(color: KnrColors.border),
                            ),
                            child: ListTile(
                              dense: true,
                              leading: Icon(
                                file.toLowerCase().endsWith('.jpg') ||
                                        file.toLowerCase().endsWith('.png')
                                    ? Icons.image_outlined
                                    : Icons.attach_file,
                                color: KnrColors.primary,
                              ),
                              title: Text(
                                file,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              trailing: const Icon(
                                Icons.open_in_new,
                                size: 18,
                                color: KnrColors.muted,
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (req.responseReason.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: KnrColors.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: KnrColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'MD RESPONSE REMARKS',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: KnrColors.primary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                req.responseReason,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (req.status == ApprovalRequestStatus.pending)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: KnrColors.border)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: KnrColors.green,
                            minimumSize: const Size.fromHeight(44),
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _showProceedConfirmation(context, req);
                          },
                          child: const Text('PROCEED',
                              style: TextStyle(fontSize: 11.5)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: KnrColors.red,
                            minimumSize: const Size.fromHeight(44),
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _showReasonDialog(
                              context,
                              req,
                              title: 'Reason for Termination',
                              hint:
                                  'Type a detailed paragraph explaining the reason for termination...',
                              isReview: false,
                            );
                          },
                          child: const Text('TERMINATE',
                              style: TextStyle(fontSize: 11.5)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: KnrColors.amber,
                            minimumSize: const Size.fromHeight(44),
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _showReasonDialog(
                              context,
                              req,
                              title: 'Area of Review or Description',
                              hint:
                                  'Describe the area of review or additional clarification needed...',
                              isReview: true,
                            );
                          },
                          child: const Text('NEED REVIEW',
                              style: TextStyle(fontSize: 11.5)),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showProceedConfirmation(BuildContext context, ApprovalRequest req) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                  const Text(
                    'Confirm Proceed',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Are you sure you want to PROCEED and approve ${req.id} (${req.title})?\n\nThe requester (${req.senderName}) will be notified.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13.5),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('CANCEL'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: KnrColors.green,
                      ),
                      onPressed: () {
                        appState.proceedApprovalRequest(req);
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '${req.id} approved. Notification sent to ${req.senderName}.',
                            ),
                          ),
                        );
                      },
                      child: const Text('CONFIRM'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showReasonDialog(
    BuildContext context,
    ApprovalRequest req, {
    required String title,
    required String hint,
    required bool isReview,
  }) {
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: reasonCtrl,
                  maxLines: 5,
                  decoration: InputDecoration(
                    hintText: hint,
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('BACK'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor:
                              isReview ? KnrColors.amber : KnrColors.red,
                        ),
                        onPressed: () {
                          final text = reasonCtrl.text.trim();
                          if (text.isEmpty) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    'Please enter a reason/description before confirming.'),
                              ),
                            );
                            return;
                          }
                          Navigator.pop(ctx);
                          _showSecondConfirm(
                            context,
                            req,
                            reason: text,
                            isReview: isReview,
                          );
                        },
                        child: const Text('NEXT'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSecondConfirm(
    BuildContext context,
    ApprovalRequest req, {
    required String reason,
    required bool isReview,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                  Text(
                    isReview ? 'Confirm Need Review' : 'Confirm Termination',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                isReview
                    ? 'Mark ${req.id} as NEED REVIEW with the description provided?\n\nThe requester (${req.senderName}) will be notified.'
                    : 'Terminate ${req.id} with the reason provided?\n\nThe requester (${req.senderName}) will be notified.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13.5),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('CANCEL'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor:
                            isReview ? KnrColors.amber : KnrColors.red,
                      ),
                      onPressed: () {
                        if (isReview) {
                          appState.needReviewApprovalRequest(req, reason);
                        } else {
                          appState.terminateApprovalRequest(req, reason);
                        }
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isReview
                                  ? '${req.id} marked NEED REVIEW. Notification sent to ${req.senderName}.'
                                  : '${req.id} terminated. Notification sent to ${req.senderName}.',
                            ),
                          ),
                        );
                      },
                      child: const Text('CONFIRM'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final ApprovalRequestStatus status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      ApprovalRequestStatus.pending => KnrColors.amber,
      ApprovalRequestStatus.approved => KnrColors.green,
      ApprovalRequestStatus.terminated => KnrColors.red,
      ApprovalRequestStatus.needReview => KnrColors.primary,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}