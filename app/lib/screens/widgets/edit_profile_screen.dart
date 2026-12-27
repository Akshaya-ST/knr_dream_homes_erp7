import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../widgets/common.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _fullName;
  late final TextEditingController _contact;
  late final TextEditingController _dob;
  late final TextEditingController _homeAddress;
  late final TextEditingController _emergencyContact;
  late final TextEditingController _emergencyAddress;
  late final TextEditingController _socialLinks;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = appState.currentUser;
    _fullName = TextEditingController(text: user?.fullName ?? '');
    _contact = TextEditingController(text: user?.mobile ?? '');
    final dob = user?.dateOfBirth;
    _dob = TextEditingController(
      text: dob == null
          ? ''
          : '${dob.day.toString().padLeft(2, '0')}-'
              '${dob.month.toString().padLeft(2, '0')}-${dob.year}',
    );
    _homeAddress = TextEditingController(text: user?.homeAddress ?? '');
    _emergencyContact = TextEditingController(text: user?.emergencyContactNumber ?? '');
    _emergencyAddress = TextEditingController(text: user?.emergencyContactAddress ?? '');
    _socialLinks = TextEditingController(text: user?.socialMediaLinks ?? '');
  }

  @override
  void dispose() {
    _fullName.dispose();
    _contact.dispose();
    _dob.dispose();
    _homeAddress.dispose();
    _emergencyContact.dispose();
    _emergencyAddress.dispose();
    _socialLinks.dispose();
    super.dispose();
  }

  String? _isoDate(String value) {
    if (value.trim().isEmpty) return null;
    final parts = value.trim().split('-');
    if (parts.length != 3) return 'Enter date as dd-MM-yyyy.';
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return 'Enter a valid date.';
    final date = DateTime(year, month, day);
    if (date.year != year || date.month != month || date.day != day ||
        date.isAfter(DateTime.now())) {
      return 'Enter a valid date that is not in the future.';
    }
    return '${year.toString().padLeft(4, '0')}-'
        '${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
  }

  Future<void> _save() async {
    final date = _isoDate(_dob.text);
    if (date != null && !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(date)));
      return;
    }
    setState(() => _saving = true);
    final error = await appState.updateProfileRemote(
      fullName: _fullName.text,
      contactNumber: _contact.text,
      dateOfBirth: date,
      homeAddress: _homeAddress.text,
      emergencyContactNumber: _emergencyContact.text,
      emergencyContactAddress: _emergencyAddress.text,
      socialMediaLinks: _socialLinks.text,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile saved to the server.')),
    );
    Navigator.pop(context);
  }

  Future<void> _changePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final values = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Change Password'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: current,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Current password'),
                  validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                ),
                TextFormField(
                  controller: next,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'New password'),
                  validator: (v) => (v == null || v.length < 8)
                      ? 'Use at least 8 characters'
                      : null,
                ),
                TextFormField(
                  controller: confirm,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Confirm new password'),
                  validator: (v) => v != next.text ? 'Passwords do not match' : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() == true) {
                Navigator.pop(dialogContext, [current.text, next.text]);
              }
            },
            child: const Text('Update password'),
          ),
        ],
      ),
    );
    if (values == null || !mounted) {
      current.dispose();
      next.dispose();
      confirm.dispose();
      return;
    }
    final error = await appState.changeOwnPasswordRemote(
      currentPassword: values[0],
      newPassword: values[1],
    );
    current.dispose();
    next.dispose();
    confirm.dispose();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? 'Password changed successfully.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = appState.currentUser;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const KnrHeader(title: 'Edit Profile', showBack: true),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const CircleAvatar(
            radius: 42,
            backgroundColor: Color(0xFFE8F0FA),
            child: Icon(Icons.person, size: 46, color: Color(0xFF0F4E91)),
          ),
          const SizedBox(height: 8),
          Center(child: Text(user?.employeeCode ?? '', style: Theme.of(context).textTheme.bodySmall)),
          const SizedBox(height: 20),
          TextField(
            controller: _fullName,
            decoration: const InputDecoration(labelText: 'Full Name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _dob,
            keyboardType: TextInputType.datetime,
            decoration: const InputDecoration(
              labelText: 'Date of Birth (dd-MM-yyyy)',
              hintText: 'dd-MM-yyyy',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _homeAddress,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Home Address'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: user?.email ?? '',
            readOnly: true,
            decoration: const InputDecoration(
              labelText: 'Email Address',
              helperText: 'Email changes require a separate verified-email workflow.',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _contact,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Contact Number'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emergencyContact,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Emergency Contact Number'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emergencyAddress,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Emergency Contact Address'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _socialLinks,
            decoration: const InputDecoration(
              labelText: 'Social Media Links (optional)',
            ),
          ),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('SAVE PROFILE'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _changePassword,
            icon: const Icon(Icons.lock_outline),
            label: const Text('CHANGE PASSWORD'),
          ),
          const SizedBox(height: 16),
          const Text(
            'Profile photo upload is not enabled yet because this project does not currently include a secure file-storage endpoint.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
).hasMatch(date)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(date)));
      return;
    }
    setState(() => _saving = true);
    final error = await appState.updateProfileRemote(
      fullName: _fullName.text,
      contactNumber: _contact.text,
      dateOfBirth: date,
      homeAddress: _homeAddress.text,
      emergencyContactNumber: _emergencyContact.text,
      emergencyContactAddress: _emergencyAddress.text,
      socialMediaLinks: _socialLinks.text,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile saved to the server.')),
    );
    Navigator.pop(context);
  }

  Future<void> _changePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final values = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Change Password'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: current,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Current password'),
                  validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                ),
                TextFormField(
                  controller: next,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'New password'),
                  validator: (v) => (v == null || v.length < 8)
                      ? 'Use at least 8 characters'
                      : null,
                ),
                TextFormField(
                  controller: confirm,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Confirm new password'),
                  validator: (v) => v != next.text ? 'Passwords do not match' : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() == true) {
                Navigator.pop(dialogContext, [current.text, next.text]);
              }
            },
            child: const Text('Update password'),
          ),
        ],
      ),
    );
    if (values == null || !mounted) {
      current.dispose();
      next.dispose();
      confirm.dispose();
      return;
    }
    final error = await appState.changeOwnPasswordRemote(
      currentPassword: values[0],
      newPassword: values[1],
    );
    current.dispose();
    next.dispose();
    confirm.dispose();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? 'Password changed successfully.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = appState.currentUser;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const KnrHeader(title: 'Edit Profile', showBack: true),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const CircleAvatar(
            radius: 42,
            backgroundColor: Color(0xFFE8F0FA),
            child: Icon(Icons.person, size: 46, color: Color(0xFF0F4E91)),
          ),
          const SizedBox(height: 8),
          Center(child: Text(user?.employeeCode ?? '', style: Theme.of(context).textTheme.bodySmall)),
          const SizedBox(height: 20),
          TextField(
            controller: _fullName,
            decoration: const InputDecoration(labelText: 'Full Name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _dob,
            keyboardType: TextInputType.datetime,
            decoration: const InputDecoration(
              labelText: 'Date of Birth (dd-MM-yyyy)',
              hintText: 'dd-MM-yyyy',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _homeAddress,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Home Address'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: user?.email ?? '',
            readOnly: true,
            decoration: const InputDecoration(
              labelText: 'Email Address',
              helperText: 'Email changes require a separate verified-email workflow.',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _contact,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Contact Number'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emergencyContact,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Emergency Contact Number'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emergencyAddress,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Emergency Contact Address'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _socialLinks,
            decoration: const InputDecoration(
              labelText: 'Social Media Links (optional)',
            ),
          ),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('SAVE PROFILE'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _changePassword,
            icon: const Icon(Icons.lock_outline),
            label: const Text('CHANGE PASSWORD'),
          ),
          const SizedBox(height: 16),
          const Text(
            'Profile photo upload is not enabled yet because this project does not currently include a secure file-storage endpoint.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
