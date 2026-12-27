import 'dart:html' as html;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../models/models.dart';
import 'client_project_messages_screen.dart';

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
  String? error;
  List<Map<String, dynamic>> stages = [];
  List<Map<String, dynamic>> documents = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { loading = true; error = null; });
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
      setState(() { error = e.toString(); loading = false; });
    }
  }

  Future<void> _downloadDocument(Map<String, dynamic> doc) async {
    try {
      final id = widget.project['id'].toString();
      final bytes = await appState.api.downloadProjectDocument(id, doc['id'] as int);
      final blob = html.Blob([bytes]);
      final url = html.Url.createObjectUrlFromBlob(blob);
      html.AnchorElement(href: url)
        ..download = doc['fileName']?.toString() ?? 'project-document'
        ..click();
      html.Url.revokeObjectUrl(url);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Download failed: $e')),
      );
    }
  }

  Future<void> _uploadDocument() async {
    final picker = html.FileUploadInputElement()
      ..accept = '.pdf,.png,.jpg,.jpeg,.docx,.xlsx';
    picker.click();
    await picker.onChange.first;
    final file = picker.files?.isNotEmpty == true ? picker.files!.first : null;
    if (file == null) return;
    final reader = html.FileReader();
    reader.readAsArrayBuffer(file);
    await reader.onLoad.first;
    final buffer = reader.result as ByteBuffer;
    try {
      await appState.api.uploadProjectDocument(
        projectId: widget.project['id'].toString(),
        bytes: Uint8List.view(buffer),
        fileName: file.name,
        category: 'General',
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
            Text('Project information', style: Theme.of(context).textTheme.titleLarge),
            ListTile(title: const Text('Project ID'), subtitle: Text(project['id']?.toString() ?? '-')),
            ListTile(title: const Text('Status'), subtitle: Text(project['status']?.toString() ?? '-')),
            ListTile(title: const Text('Target date'), subtitle: Text(project['targetDate']?.toString() ?? '-')),
            const Divider(),
            Text('Project stages', style: Theme.of(context).textTheme.titleLarge),
            if (loading) const LinearProgressIndicator(),
            if (error != null)
              ListTile(
                title: Text(error!),
                trailing: TextButton(onPressed: _load, child: const Text('Retry')),
              ),
            if (!loading && error == null && stages.isEmpty)
              const Text('No stage details are available.'),
            for (final stage in stages)
              Card(
                child: ListTile(
                  title: Text(stage['name']?.toString() ??
                      'Stage ${stage['stageNumber'] ?? ''}'),
                  subtitle: Text(stage['remarks']?.toString() ?? ''),
                  trailing: Text('${(stage['progress'] as num?)?.toStringAsFixed(0) ?? '0'}%'),
                ),
              ),
            const Divider(),
            Row(
              children: [
                Expanded(
                  child: Text('Project documents',
                      style: Theme.of(context).textTheme.titleLarge),
                ),
                if (const {UserRole.projectManager, UserRole.siteEngineer, UserRole.managingDirector}
                    .contains(appState.currentUser?.role))
                  IconButton(
                    tooltip: 'Upload document',
                    onPressed: _uploadDocument,
                    icon: const Icon(Icons.upload_file),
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
                  ].join(' • ')),
                  trailing: IconButton(
                    tooltip: 'Download document',
                    icon: const Icon(Icons.download_outlined),
                    onPressed: doc['id'] is int
                        ? () => _downloadDocument(doc)
                        : null,
                  ),
                ),
              ),
            const SizedBox(height: 16),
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
            const Text('Access is controlled by your account permissions and project assignment rules.'),
          ],
        ),
      ),
    );
  }
}
