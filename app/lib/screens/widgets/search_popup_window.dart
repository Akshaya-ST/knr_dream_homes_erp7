import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';

class SearchResultItem {
  SearchResultItem({
    required this.title,
    required this.subtitle,
    required this.type,
  });

  final String title;
  final String subtitle;
  final String type; // 'PROJECT', 'EMPLOYEE', 'CLIENT'
}

class SearchPopupWindow extends StatefulWidget {
  const SearchPopupWindow({super.key});

  @override
  State<SearchPopupWindow> createState() => _SearchPopupWindowState();
}

class _SearchPopupWindowState extends State<SearchPopupWindow> {
  final _queryCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  List<SearchResultItem> _search(String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return [];

    final results = <SearchResultItem>[];

    // 1) Search Projects by ID, name, city/location
    final projectCatalog = <Map<String, String>>[
      {
        'id': 'PRJ-001',
        'name': 'KNR Residence – Kalapatti',
        'city': 'Coimbatore',
        'location': 'Kalapatti',
      },
      {
        'id': 'PRJ-002',
        'name': 'KNR Villa – Singanallur',
        'city': 'Coimbatore',
        'location': 'Singanallur',
      },
      {
        'id': 'PRJ-003',
        'name': 'KNR Residency – Peelamedu',
        'city': 'Coimbatore',
        'location': 'Peelamedu',
      },
      {
        'id': 'PRJ-004',
        'name': 'KNR Dream Home – Avinashi Rd',
        'city': 'Coimbatore',
        'location': 'Avinashi Rd',
      },
    ];

    for (final p in projectCatalog) {
      final hay =
          '${p['id']} ${p['name']} ${p['city']} ${p['location']}'.toLowerCase();
      if (hay.contains(q)) {
        results.add(
          SearchResultItem(
            title: '${p['id']} • ${p['name']}',
            subtitle: 'City: ${p['city']} • Location: ${p['location']}',
            type: 'PROJECT',
          ),
        );
      }
    }

    // 2) Search Employees / Clients by ID, employeeCode, username, name, email, mobile
    for (final u in appState.users) {
      final hay = '${u.id} ${u.employeeCode} ${u.username} ${u.fullName} '
              '${u.email} ${u.mobile} ${u.role.label}'
          .toLowerCase();
      if (hay.contains(q)) {
        results.add(
          SearchResultItem(
            title: '${u.fullName} (${u.employeeCode})',
            subtitle:
                '${u.role.label} • ID: ${u.id} • @${u.username} • ${u.email}',
            type: u.role.label == 'Client' ? 'CLIENT' : 'EMPLOYEE',
          ),
        );
      }
    }

    return results;
  }

  @override
  Widget build(BuildContext context) {
    final results = _search(_query);
    final screenHeight = MediaQuery.of(context).size.height;
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: Container(
        height: screenHeight * 0.85,
        width: double.infinity,
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius:
              const BorderRadius.vertical(bottom: Radius.circular(20)),
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Top bar with back button + title
              Container(
                color: theme.appBarTheme.backgroundColor ?? KnrColors.primary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        Icons.arrow_back,
                        color: theme.appBarTheme.foregroundColor ?? Colors.white,
                      ),
                      tooltip: 'Back',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Text(
                      'Search Projects, Employees & Clients',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.appBarTheme.foregroundColor ?? Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              // Search bar
              Padding(
                padding: const EdgeInsets.all(14),
                child: TextField(
                  controller: _queryCtrl,
                  autofocus: true,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText:
                        'Project ID, Project Name, City, Employee/Client ID...',
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _queryCtrl.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              const Divider(height: 1),
              // Results
              Expanded(
                child: _query.trim().isEmpty
                    ? const Center(
                        child: Text(
                          'Type to search by project ID, project name, city,\nor employee / client ID.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.black54),
                        ),
                      )
                    : results.isEmpty
                        ? const Center(
                            child: Text(
                              'No matching results found.',
                              style: TextStyle(color: Colors.black54),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(12),
                            itemCount: results.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (_, i) {
                              final item = results[i];
                              final isProject = item.type == 'PROJECT';
                              final isClient = item.type == 'CLIENT';
                              return ListTile(
                                leading: Icon(
                                  isProject
                                      ? Icons.apartment
                                      : isClient
                                          ? Icons.person_outline
                                          : Icons.badge_outlined,
                                  color: KnrColors.primary,
                                ),
                                title: Text(
                                  item.title,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                                subtitle: Text(item.subtitle),
                                trailing: Chip(
                                  label: Text(
                                    item.type,
                                    style: const TextStyle(fontSize: 10),
                                  ),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the top-sliding search popup window.
Future<void> showTopSearchPopup(BuildContext context) {
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Search',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (context, animation, secondaryAnimation) {
      return const SearchPopupWindow();
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final offsetAnimation = Tween<Offset>(
        begin: const Offset(0, -1),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
      );
      return SlideTransition(position: offsetAnimation, child: child);
    },
  );
}
