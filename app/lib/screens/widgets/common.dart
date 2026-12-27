
import 'dart:async';

import 'package:flutter/material.dart';

import 'search_popup_window.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../md/md_users_screen.dart';
import '../project_manager/project_manager_users_screen.dart';
import 'audit_trail_screen.dart';
import 'edit_profile_screen.dart';
import 'users_access_dashboard.dart';

class KnrHeader extends StatelessWidget implements PreferredSizeWidget {
  const KnrHeader({
    super.key,
    required this.title,
    this.showBack = true,
    this.showProfileAndAlerts = false,
    this.notificationsPage,
    this.profilePage,
    this.showLoginButton = false,
    this.onLoginTap,
  });

  final String title;
  final bool showBack;
  final bool showProfileAndAlerts;
  final Widget? notificationsPage;
  final Widget? profilePage;
  final bool showLoginButton;
  final VoidCallback? onLoginTap;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();

    return AppBar(
      backgroundColor: KnrColors.primary,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      automaticallyImplyLeading: false,
      leading: showBack && canPop
          ? IconButton(
              icon: const Icon(Icons.arrow_back),
              tooltip: 'Back',
              onPressed: () => Navigator.of(context).pop(),
            )
          : null,
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.search),
          tooltip: 'Search',
          onPressed: () => showTopSearchPopup(context),
        ),
        if (showProfileAndAlerts && notificationsPage != null)
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            tooltip: 'Notifications',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => notificationsPage!,
              ),
            ),
          ),
        if (showProfileAndAlerts && profilePage != null)
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Profile',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => profilePage!,
              ),
            ),
          ),
        if (showLoginButton)
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: KnrColors.primary,
                minimumSize: const Size(78, 36),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onPressed: onLoginTap,
              child: const Text(
                'LOGIN',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// DASHBOARD BODY
// -----------------------------------------------------------------------------

class DashboardBody extends StatelessWidget {
  const DashboardBody({
    super.key,
    required this.title,
  });

  final String title;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: Colors.black87,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// DASHBOARD SQUARE BUTTON
// -----------------------------------------------------------------------------

class DashboardSquareButton extends StatelessWidget {
  const DashboardSquareButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        splashColor: KnrColors.primary.withValues(alpha: 0.12),
        highlightColor: KnrColors.primary.withValues(alpha: 0.06),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFDDE5F0),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: const Color(0xFF0F4E91),
                size: 30,
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// ROLE PROFILE SCAFFOLD
// -----------------------------------------------------------------------------

class RoleProfileScaffold extends StatelessWidget {
  const RoleProfileScaffold({
    super.key,
    required this.roleTitle,
  });

  final String roleTitle;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final user = appState.currentUser;

        // FIX: Role is obtained from the current user.
        // RoleProfileScaffold does not have a widget.role property.
        final notifications = user == null
            ? []
            : appState.notificationsFor(user.role);

        final canManageUsers = user != null &&
            (user.role == UserRole.superAdmin ||
                user.role == UserRole.managingDirector ||
                user.role == UserRole.projectManager);

        return Scaffold(
          backgroundColor: KnrColors.background,
          appBar: KnrHeader(
            title: roleTitle,
            showBack: true,
          ),
          body: appState.notificationsLoading && notifications.isEmpty
              ? const Center(
                  child: CircularProgressIndicator(),
                )
              : appState.notificationsError != null &&
                      notifications.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(appState.notificationsError!),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed:
                                  appState.refreshNotificationsRemote,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView(
                      physics:
                          const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      children: [
                        Center(
                          child: CircleAvatar(
                            radius: 44,
                            backgroundColor:
                                const Color(0xFFE8F0FA),
                            backgroundImage:
                                user?.profileImageBytes != null
                                    ? MemoryImage(
                                        user!.profileImageBytes!,
                                      )
                                    : null,
                            child: user?.profileImageBytes == null
                                ? const Icon(
                                    Icons.person,
                                    size: 46,
                                    color: Color(0xFF0F4E91),
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          user?.fullName ?? '—',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${user?.displayRole ?? roleTitle} • '
                          '${user?.employeeCode ?? ''}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user?.email ?? '',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 20),

                        _ProfileActionButton(
                          icon: Icons.edit_outlined,
                          label: 'Edit Profile',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  const EditProfileScreen(),
                            ),
                          ),
                        ),

                        const SizedBox(height: 10),

                        _ProfileActionButton(
                          icon: Icons.history,
                          label: 'Audit Trail',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  const AuditTrailScreen(),
                            ),
                          ),
                        ),

                        if (canManageUsers) ...[
                          const SizedBox(height: 10),
                          _ProfileActionButton(
                            icon: Icons
                                .admin_panel_settings_outlined,
                            label: 'Users & Access Control',
                            onTap: () {
                              final page = switch (user.role) {
                                UserRole.managingDirector =>
                                  const MdUsersScreen(),
                                UserRole.projectManager =>
                                  const ProjectManagerUsersScreen(),
                                _ => const UsersAccessDashboard(),
                              };

                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => page,
                                ),
                              );
                            },
                          ),
                        ],

                        const SizedBox(height: 24),

                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: KnrColors.red,
                            minimumSize:
                                const Size.fromHeight(50),
                          ),
                          onPressed: () {
                            appState.logout();
                            Navigator.of(context).popUntil(
                              (route) => route.isFirst,
                            );
                          },
                          icon: const Icon(Icons.logout),
                          label: const Text('LOGOUT'),
                        ),
                      ],
                    ),
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// PROFILE ACTION BUTTON
// -----------------------------------------------------------------------------

class _ProfileActionButton extends StatelessWidget {
  const _ProfileActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(
          color: KnrColors.border,
        ),
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: KnrColors.primary,
        ),
        title: Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: const Icon(
          Icons.chevron_right,
          color: KnrColors.muted,
        ),
        onTap: onTap,
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// ROLE NOTIFICATIONS SCAFFOLD
// -----------------------------------------------------------------------------

class RoleNotificationsScaffold extends StatefulWidget {
  const RoleNotificationsScaffold({
    super.key,
    required this.roleTitle,
    required this.role,
  });

  final String roleTitle;
  final UserRole role;

  @override
  State<RoleNotificationsScaffold> createState() =>
      _RoleNotificationsScaffoldState();
}

class _RoleNotificationsScaffoldState
    extends State<RoleNotificationsScaffold> {
  @override
  void initState() {
    super.initState();
    appState.refreshNotificationsRemote();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final generalUnread = appState.unreadCountForPriority(
          widget.role,
          NotificationPriority.normal,
        );

        final importantUnread = appState.unreadCountForPriority(
          widget.role,
          NotificationPriority.high,
        );

        final notifications =
            appState.notificationsFor(widget.role);

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: KnrHeader(
            title: '${widget.roleTitle} Notifications',
            showBack: true,
          ),
          body: appState.notificationsLoading &&
                  notifications.isEmpty
              ? const Center(
                  child: CircularProgressIndicator(),
                )
              : appState.notificationsError != null &&
                      notifications.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(appState.notificationsError!),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed:
                                  appState.refreshNotificationsRemote,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView(
                      physics:
                          const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      children: [
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.center,
                          children: [
                            _PrioritySquare(
                              label: 'General\nUpdates',
                              icon: Icons.campaign_outlined,
                              color: KnrColors.primary,
                              unread: generalUnread,
                              onTap: () => _openCategory(
                                context,
                                NotificationPriority.normal,
                                'General Updates',
                              ),
                            ),
                            const SizedBox(width: 20),
                            _PrioritySquare(
                              label: 'Important',
                              icon: Icons.priority_high_rounded,
                              color: KnrColors.red,
                              unread: importantUnread,
                              onTap: () => _openCategory(
                                context,
                                NotificationPriority.high,
                                'Important',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
        );
      },
    );
  }

  void _openCategory(
    BuildContext context,
    NotificationPriority priority,
    String title,
  ) {
    appState.markCategoryRead(widget.role, priority);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _PriorityNotificationList(
          roleTitle: widget.roleTitle,
          role: widget.role,
          priority: priority,
          title: title,
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// PRIORITY SQUARE
// -----------------------------------------------------------------------------

class _PrioritySquare extends StatelessWidget {
  const _PrioritySquare({
    required this.label,
    required this.icon,
    required this.color,
    required this.unread,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final int unread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 135,
        height: 135,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 135,
              height: 135,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: color.withValues(alpha: 0.35),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 38,
                    color: color,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
            if (unread > 0)
              Positioned(
                right: -6,
                top: -6,
                child: UnreadBubbleBadge(count: unread),
              ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// PRIORITY NOTIFICATION LIST
// -----------------------------------------------------------------------------

class _PriorityNotificationList extends StatelessWidget {
  const _PriorityNotificationList({
    required this.roleTitle,
    required this.role,
    required this.priority,
    required this.title,
  });

  final String roleTitle;
  final UserRole role;
  final NotificationPriority priority;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(
        title: '$roleTitle • $title',
        showBack: true,
      ),
      body: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final items =
              appState.notificationsByPriority(role, priority);

          if (appState.notificationsLoading && items.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (appState.notificationsError != null &&
              items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(appState.notificationsError!),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed:
                          appState.refreshNotificationsRemote,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (items.isEmpty) {
            return const Center(
              child: Text(
                'No messages',
                style: TextStyle(color: Colors.black54),
              ),
            );
          }

          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) =>
                const Divider(height: 1),
            itemBuilder: (_, i) {
              final n = items[i];

              return ListTile(
                onTap: () async {
                  final error =
                      await appState.markReadRemote(n);

                  if (error != null && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(error)),
                    );
                  }
                },
                leading: Icon(
                  priority == NotificationPriority.high
                      ? Icons.priority_high_rounded
                      : Icons.notifications_active_outlined,
                  color:
                      priority == NotificationPriority.high
                          ? KnrColors.red
                          : KnrColors.primary,
                ),
                title: Text(
                  n.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: n.read
                        ? Colors.black54
                        : Colors.black,
                  ),
                ),
                subtitle: Text(n.body),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!n.read)
                      const Icon(
                        Icons.circle,
                        size: 8,
                        color: KnrColors.primary,
                      ),
                    const SizedBox(width: 8),
                    Text(
                      n.timeLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// UNREAD BADGE
// -----------------------------------------------------------------------------

class UnreadBubbleBadge extends StatelessWidget {
  const UnreadBubbleBadge({
    super.key,
    required this.count,
  });

  final int count;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(5),
      constraints: const BoxConstraints(
        minWidth: 22,
        minHeight: 22,
      ),
      decoration: BoxDecoration(
        color: KnrColors.red,
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white,
          width: 2,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        count > 99 ? '99+' : '$count',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// DASHBOARD IMAGE CAROUSEL
// -----------------------------------------------------------------------------

class DashboardImageCarousel extends StatefulWidget {
  const DashboardImageCarousel({
    super.key,
    this.imageUrls = const [],
    this.assetPaths = const [],
    this.height = 170,
  });

  final List<String> imageUrls;
  final List<String> assetPaths;
  final double height;

  @override
  State<DashboardImageCarousel> createState() =>
      _DashboardImageCarouselState();
}

class _DashboardImageCarouselState
    extends State<DashboardImageCarousel> {
  int _index = 0;
  Timer? _timer;

  int get _count => widget.imageUrls.isNotEmpty
      ? widget.imageUrls.length
      : widget.assetPaths.length;

  @override
  void initState() {
    super.initState();

    if (_count > 1) {
      _timer = Timer.periodic(
        const Duration(seconds: 4),
        (_) {
          if (!mounted) return;

          setState(() {
            _index = (_index + 1) % _count;
          });
        },
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _prev() {
    if (_count <= 1) return;

    setState(() {
      _index = (_index - 1 + _count) % _count;
    });
  }

  void _next() {
    if (_count <= 1) return;

    setState(() {
      _index = (_index + 1) % _count;
    });
  }

  Widget _slideContent() {
    if (widget.imageUrls.isNotEmpty) {
      return Image.network(
        widget.imageUrls[_index],
        fit: BoxFit.cover,
        width: double.infinity,
        errorBuilder: (_, __, ___) =>
            _placeholderSlide(_index + 1),
      );
    }

    if (widget.assetPaths.isNotEmpty) {
      return Image.asset(
        widget.assetPaths[_index],
        fit: BoxFit.cover,
        width: double.infinity,
        errorBuilder: (_, __, ___) =>
            _placeholderSlide(_index + 1),
      );
    }

    return _placeholderSlide(1);
  }

  Widget _placeholderSlide(int number) {
    return Container(
      width: double.infinity,
      color: const Color(0xFFE8F0FA),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.home_work_outlined,
            size: 42,
            color: KnrColors.primary,
          ),
          const SizedBox(height: 6),
          Text(
            'KNR Dream Homes • Slide $number',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: KnrColors.primaryDark,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalDots = _count == 0 ? 1 : _count;
    final activeDot = _count == 0 ? 0 : _index;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        children: [
          Container(
            height: widget.height,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: KnrColors.border,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _slideContent(),
                Positioned(
                  left: 8,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: _ArrowButton(
                      icon: Icons.chevron_left,
                      onTap: _prev,
                    ),
                  ),
                ),
                Positioned(
                  right: 8,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: _ArrowButton(
                      icon: Icons.chevron_right,
                      onTap: _next,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              totalDots,
              (i) => Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: 3,
                ),
                width: i == activeDot ? 16 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: i == activeDot
                      ? KnrColors.primary
                      : KnrColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// CAROUSEL ARROW BUTTON
// -----------------------------------------------------------------------------

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.85),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            icon,
            color: KnrColors.primary,
            size: 22,
          ),
        ),
      ),
    );
  }
}
