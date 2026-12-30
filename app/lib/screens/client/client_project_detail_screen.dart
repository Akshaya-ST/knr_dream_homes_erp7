import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../models/models.dart';
import 'client_project_messages_screen.dart';
import 'project_activity_screen.dart';

import '../../data/app_state.dart';
import '../widgets/common.dart';

class ClientProjectDetailScreen extends StatefulWidget {
  const ClientProjectDetailScreen({super.key, required this.project});
  final Map<String, dynamic> project;

  @override
  State<ClientProjectDetailScreen> createState() =>
      _ClientProjectDetailScreenState();
}

class _ClientProjectDetailScreenState extends State<ClientProjectDetailScreen> {
  bool loading = true;
  bool uploading = false;
  String? error;
  List<Map<String, dynamic>> stages = [];
  List<Map<String, dynamic>> documents = [];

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
    try {
      final id = widget.project['id'].toString();
      final results = await Future.wait([
        appState.api.listProjectStages(id),
        appState.api.listProjectDocuments(id),
      ]);
      if (!mounted) return;
      setState(() {
        stages = results[0];
        documents = results[1];
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  bool _isSecureDocument(Map<String, dynamic> doc) {
    final key = doc['fileUrl']?.toString() ?? '';
    return RegExp(r'^[a-fA-F0-9-]{36}[.](pdf|png|jpg|jpeg|docx|xlsx)$')
        .hasMatch(key);
  }

  Future<void> _downloadDocument(Map<String, dynamic> doc) async {
    try {
      final id = widget.project['id'].toString();
      final bytes =
          await appState.api.downloadProjectDocument(id, doc['id'] as int);
      await FilePicker.platform.saveFile(
        fileName: doc['fileName']?.toString() ?? 'project-document',
        bytes: bytes,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Download failed: $e')),
      );
    }
  }

  Future<void> _uploadDocument({Map<String, dynamic>? previousVersion}) async {
    if (uploading) return;
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'docx', 'xlsx'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;
    final bytes = file.bytes;
    if (bytes == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to read the selected file.')),
      );
      return;
    }
    setState(() => uploading = true);
    try {
      await appState.api.uploadProjectDocument(
        projectId: widget.project['id'].toString(),
        bytes: bytes,
        fileName: file.name,
        category: previousVersion?['category']?.toString() ?? 'General',
        previousDocumentId: previousVersion?['id'] as int?,
        stageTag: previousVersion?['stageTag']?.toString(),
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Document uploaded successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: $e')),
      );
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  Future<void> _showVersionHistory(Map<String, dynamic> doc) async {
    try {
      final versions = await appState.api.listProjectDocumentVersions(
        widget.project['id'].toString(), doc['id'] as int);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('Version history: ${doc['fileName'] ?? 'Document'}'),
          content: SizedBox(
            width: 480,
            child: versions.isEmpty
                ? const Text('No version history is available.')
                : ListView(
                    shrinkWrap: true,
                    children: versions.map((version) => ListTile(
                      leading: const Icon(Icons.history),
                      title: Text('Version ${version['versionNumber'] ?? 1}'),
                      subtitle: Text([
                        version['fileName']?.toString() ?? 'Document',
                        version['uploadedAt']?.toString() ?? '',
                        if (version['currentVersion'] == true) 'Current version',
                      ].where((value) => value.isNotEmpty).join(' • ')),
                      trailing: IconButton(
                        tooltip: 'Download this version',
                        icon: const Icon(Icons.download_outlined),
                        onPressed: () async {
                          Navigator.pop(dialogContext);
                          await _downloadDocument(version);
                        },
                      ),
                    )).toList(),
                  ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'))],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to load version history: $e')));
    }
  }

  Future<void> _submitDocumentApproval(Map<String, dynamic> doc) async {
    try {
      await appState.api.submitProjectDocumentForApproval(
        widget.project['id'].toString(), doc['id'] as int);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Document submitted for approval.')));
      await _showApprovalHistory(doc);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to submit document: $e')));
    }
  }

  Future<void> _reviewDocumentApproval(
      Map<String, dynamic> doc, Map<String, dynamic> request) async {
    final remarksController = TextEditingController();
    String decision = 'APPROVED';
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Review document'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              value: decision,
              decoration: const InputDecoration(labelText: 'Decision'),
              items: const [
                DropdownMenuItem(value: 'APPROVED', child: Text('Approve')),
                DropdownMenuItem(value: 'REJECTED', child: Text('Reject')),
              ],
              onChanged: (value) => setDialogState(() => decision = value ?? 'APPROVED'),
            ),
            TextField(
              controller: remarksController,
              maxLines: 3,
              maxLength: 2000,
              decoration: const InputDecoration(labelText: 'Remarks (required for rejection)'),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel')),
            FilledButton(onPressed: () {
              if (decision == 'REJECTED' && remarksController.text.trim().isEmpty) return;
              Navigator.pop(dialogContext, true);
            }, child: const Text('Submit review')),
          ],
        ),
      ),
    );
    if (result != true) {
      remarksController.dispose();
      return;
    }
    try {
      await appState.api.reviewProjectDocumentApproval(
        widget.project['id'].toString(), doc['id'] as int,
        request['id'] as int, decision, remarksController.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Document ${decision.toLowerCase()}.')));
      await _showApprovalHistory(doc);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Review failed: $e')));
    } finally {
      remarksController.dispose();
    }
  }

  Future<void> _showApprovalHistory(Map<String, dynamic> doc) async {
    try {
      final history = await appState.api.listProjectDocumentApprovals(
        widget.project['id'].toString(), doc['id'] as int);
      if (!mounted) return;
      final role = appState.currentUser?.role;
      final canReview = const {UserRole.projectManager, UserRole.managingDirector}.contains(role);
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Document approval history'),
          content: SizedBox(
            width: 480,
            child: history.isEmpty
                ? const Text('No approval requests have been submitted.')
                : ListView(shrinkWrap: true, children: history.map((request) {
                    final status = request['status']?.toString() ?? 'PENDING';
                    return ListTile(
                      leading: Icon(status == 'APPROVED' ? Icons.verified_outlined
                          : status == 'REJECTED' ? Icons.cancel_outlined : Icons.pending_outlined),
                      title: Text('Version ${request['versionNumber'] ?? '-'} • $status'),
                      subtitle: Text([
                        'Submitted: ${request['submittedAt'] ?? '-'}',
                        if (request['reviewedAt'] != null) 'Reviewed: ${request['reviewedAt']}',
                        if ((request['remarks']?.toString() ?? '').isNotEmpty) 'Remarks: ${request['remarks']}',
                      ].join('\n')),
                      trailing: canReview && status == 'PENDING'
                          ? IconButton(
                              tooltip: 'Review request',
                              icon: const Icon(Icons.rate_review_outlined),
                              onPressed: () {
                                Navigator.pop(dialogContext);
                                _reviewDocumentApproval(doc, request);
                              })
                          : null,
                    );
                  }).toList()),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'))],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to load approval history: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final project = widget.project;
    return Scaffold(
      appBar: KnrHeader(
        title: project['name']?.toString() ?? 'Project Details',
        showBack: true,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Text('Project information',
                style: Theme.of(context).textTheme.titleLarge),
            ListTile(
                title: const Text('Project ID'),
                subtitle: Text(project['id']?.toString() ?? '-')),
            ListTile(
                title: const Text('Status'),
                subtitle: Text(project['status']?.toString() ?? '-')),
            ListTile(
                title: const Text('Target date'),
                subtitle: Text(project['targetDate']?.toString() ?? '-')),
            const Divider(),
            Text('Project stages',
                style: Theme.of(context).textTheme.titleLarge),
            if (loading) const LinearProgressIndicator(),
            if (error != null)
              ListTile(
                title: Text(error!),
                trailing:
                    TextButton(onPressed: _load, child: const Text('Retry')),
              ),
            if (!loading && error == null && stages.isEmpty)
              const Text('No stage details are available.'),
            for (final stage in stages)
              Card(
                child: ListTile(
                  title: Text(stage['name']?.toString() ??
                      'Stage ${stage['stageNumber'] ?? ''}'),
                  subtitle: Text(stage['remarks']?.toString() ?? ''),
                  trailing: Text(
                      '${(stage['progress'] as num?)?.toStringAsFixed(0) ?? '0'}%'),
                ),
              ),
            const Divider(),
            Row(
              children: [
                Expanded(
                  child: Text('Project documents',
                      style: Theme.of(context).textTheme.titleLarge),
                ),
                if (const {
                  UserRole.projectManager,
                  UserRole.siteEngineer,
                  UserRole.managingDirector
                }.contains(appState.currentUser?.role))
                  IconButton(
                    tooltip: 'Upload document',
                    onPressed: uploading ? null : _uploadDocument,
                    icon: uploading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.upload_file),
                  ),
              ],
            ),
            if (!loading && error == null && documents.isEmpty)
              const Text('No documents have been shared for this project.'),
            for (final doc in documents)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: Text(doc['fileName']?.toString() ?? 'Document'),
                  subtitle: Text([
                    doc['category']?.toString() ?? 'General',
                    if (doc['stageTag'] != null) doc['stageTag'].toString(),
                    if (doc['uploadedAt'] != null) doc['uploadedAt'].toString(),
                    if (!_isSecureDocument(doc))
                      'Re-upload required for secure download',
                  ].join(' • ')),
                  trailing: Wrap(
                    spacing: 0,
                    children: [
                      IconButton(
                        tooltip: 'Version history',
                        icon: const Icon(Icons.history),
                        onPressed: doc['id'] is int ? () => _showVersionHistory(doc) : null,
                      ),
                      IconButton(
                        tooltip: 'Approval history',
                        icon: const Icon(Icons.fact_check_outlined),
                        onPressed: doc['id'] is int ? () => _showApprovalHistory(doc) : null,
                      ),
                      if (const {
                        UserRole.projectManager,
                        UserRole.siteEngineer,
                        UserRole.managingDirector
                      }.contains(appState.currentUser?.role))
                        IconButton(
                          tooltip: 'Submit for approval',
                          icon: const Icon(Icons.outgoing_mail),
                          onPressed: () => _submitDocumentApproval(doc),
                        ),
                      if (const {
                        UserRole.projectManager,
                        UserRole.siteEngineer,
                        UserRole.managingDirector
                      }.contains(appState.currentUser?.role))
                        IconButton(
                          tooltip: 'Upload new version',
                          icon: const Icon(Icons.drive_file_rename_outline),
                          onPressed: uploading ? null : () => _uploadDocument(previousVersion: doc),
                        ),
                      if (_isSecureDocument(doc) && doc['id'] is int)
                        IconButton(
                          tooltip: 'Download document',
                          icon: const Icon(Icons.download_outlined),
                          onPressed: () => _downloadDocument(doc),
                        ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              icon: const Icon(Icons.history_outlined),
              label: const Text('Project Activity Timeline'),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ProjectActivityScreen(project: project),
                ),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.forum_outlined),
              label: const Text('Project Messages'),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ClientProjectMessagesScreen(project: project),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
                'Access is controlled by your account permissions and project assignment rules.'),
          ],
        ),
      ),
    );
  }
}
