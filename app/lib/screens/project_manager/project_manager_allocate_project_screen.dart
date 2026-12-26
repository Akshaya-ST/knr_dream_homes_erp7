import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../widgets/common.dart';

class ProjectManagerAllocateProjectScreen extends StatefulWidget {
  const ProjectManagerAllocateProjectScreen({super.key});

  @override
  State<ProjectManagerAllocateProjectScreen> createState() =>
      _ProjectManagerAllocateProjectScreenState();
}

class _ProjectManagerAllocateProjectScreenState
    extends State<ProjectManagerAllocateProjectScreen> {
  final _userIdCtrl = TextEditingController();
  final _projectIdCtrl = TextEditingController();
  String? _message;
  bool _isError = false;

  @override
  void dispose() {
    _userIdCtrl.dispose();
    _projectIdCtrl.dispose();
    super.dispose();
  }

  void _assign() {
    final uid = _userIdCtrl.text.trim();
    final pid = _projectIdCtrl.text.trim();

    if (uid.isEmpty || pid.isEmpty) {
      setState(() {
        _isError = true;
        _message = 'Please enter both Client/Employee ID and Project ID.';
      });
      return;
    }

    final ok = appState.allocateProjectToUser(
      userIdOrCode: uid,
      projectId: pid,
    );

    if (ok) {
      final user = appState.findUserByIdOrCode(uid);
      setState(() {
        _isError = false;
        _message =
            'Project $pid allocated to ${user?.fullName ?? uid}. They can now view it in Project Updates.';
      });
    } else {
      setState(() {
        _isError = true;
        _message = 'User ID or Project ID not found. Please verify and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const KnrHeader(
        title: 'Project Manager • Allocate Project',
        showBack: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'ALLOCATE PROJECT',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: KnrColors.primaryDark,
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _userIdCtrl,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.badge_outlined),
              labelText: 'Client ID or Employee ID (e.g. CL-001 / EMP-TR01)',
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _projectIdCtrl,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.apartment_outlined),
              labelText: 'Project ID (e.g. PRJ-001)',
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _assign,
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('ASSIGN PROJECT'),
          ),
          if (_message != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (_isError ? KnrColors.red : KnrColors.green)
                    .withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _isError ? KnrColors.red : KnrColors.green,
                ),
              ),
              child: Text(
                _message!,
                style: TextStyle(
                  color: _isError ? KnrColors.red : KnrColors.green,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}