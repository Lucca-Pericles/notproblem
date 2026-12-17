import 'package:flutter/material.dart';

import '../../app/app_routes.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_colors.dart';
import '../../features/auth/presentation/widgets/auth_scope.dart';
import 'brand.dart';

class AppShell extends StatelessWidget {
  const AppShell({
    required this.currentRoute,
    required this.child,
    this.actions = const [],
    super.key,
  });

  final String currentRoute;
  final Widget child;
  final List<Widget> actions;

  static const _destinations = [
    _NavigationItem(
      label: 'Visão geral',
      icon: Icons.home_outlined,
      route: AppRoutes.dashboard,
    ),
    _NavigationItem(
      label: 'Ocorrências',
      icon: Icons.warning_amber_rounded,
      route: AppRoutes.occurrences,
    ),
    _NavigationItem(
      label: 'Investigações',
      icon: Icons.search_rounded,
      route: AppRoutes.investigations,
    ),
    _NavigationItem(
      label: 'Ações',
      icon: Icons.task_alt_rounded,
      route: AppRoutes.actions,
    ),
    _NavigationItem(
      label: 'Aprendizados',
      icon: Icons.auto_stories_rounded,
      route: AppRoutes.learningRecords,
    ),
    _NavigationItem(
      label: 'Histórico',
      icon: Icons.history_rounded,
      route: AppRoutes.history,
    ),
  ];

  static const _adminDestination = _NavigationItem(
    label: 'Métodos de análise',
    icon: Icons.admin_panel_settings_outlined,
    route: AppRoutes.methodCatalogAdmin,
  );

  @override
  Widget build(BuildContext context) {
    final authController = AuthScope.of(context);
    final user = authController.user!;
    final destinations = [
      ..._destinations,
      if (user.isAdmin) _adminDestination,
    ];

    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= (user.isAdmin ? 1320 : 1180) &&
        MediaQuery.textScalerOf(context).scale(14) <= 15;
    final compact = width < 600;

    Widget destination(_NavigationItem item) {
      final selected = currentRoute == item.route ||
          (item.route != AppRoutes.dashboard &&
              currentRoute.startsWith(item.route));
      void navigate() {
        final navigator = Navigator.of(context);
        if (!desktop) navigator.pop();
        if (currentRoute != item.route) {
          navigator.pushReplacementNamed(item.route);
        }
      }

      final color = selected ? AppColors.primary : AppColors.textSecondary;
      final label = Text(
        item.label,
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      );
      return Semantics(
        selected: selected,
        child: Material(
          color: selected ? AppColors.infoSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: desktop
              ? TextButton(
                  onPressed: navigate,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                  ),
                  child: label,
                )
              : ListTile(
                  leading: Icon(item.icon, color: color),
                  title: label,
                  onTap: navigate,
                ),
        ),
      );
    }

    final brand = InkWell(
      onTap: currentRoute == AppRoutes.dashboard
          ? null
          : () => Navigator.pushReplacementNamed(context, AppRoutes.dashboard),
      child: const AppBrand(),
    );
    final avatar = CircleAvatar(
      backgroundColor: AppColors.peach,
      foregroundColor: AppColors.textPrimary,
      child: Text(user.initials),
    );
    final exit = IconButton(
      tooltip: 'Sair',
      onPressed: authController.signOut,
      icon: const Icon(Icons.logout_rounded),
    );
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: AppColors.surface,
        scrolledUnderElevation: 0,
        toolbarHeight: desktop ? 86 : 72,
        titleSpacing: desktop ? 48 : 20,
        shape: const Border(bottom: BorderSide(color: AppColors.border)),
        title: Row(
          children: [
            if (desktop)
              SizedBox(width: 224, child: brand)
            else
              Expanded(child: brand),
            if (desktop) ...[
              const SizedBox(width: 44),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final item in destinations) destination(item),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          ...actions,
          if (desktop) ...[avatar, const SizedBox(width: 20)],
          if (!compact) exit,
          if (!desktop)
            Builder(
              builder: (context) => IconButton(
                tooltip: 'Menu',
                icon: const Icon(Icons.menu_rounded),
                onPressed: Scaffold.of(context).openEndDrawer,
              ),
            ),
          SizedBox(width: desktop ? 48 : 8),
        ],
      ),
      endDrawer: desktop
          ? null
          : Drawer(
              backgroundColor: AppColors.surface,
              child: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Row(
                      children: [
                        const Expanded(child: AppBrand()),
                        CloseButton(onPressed: () => Navigator.pop(context)),
                      ],
                    ),
                    const Divider(height: 48),
                    for (final item in destinations) destination(item),
                    const Divider(height: 48),
                    ListTile(
                      leading: avatar,
                      title: Text(user.name),
                      subtitle: Text(user.email),
                    ),
                    OutlinedButton.icon(
                      onPressed: authController.signOut,
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Sair'),
                    ),
                  ],
                ),
              ),
            ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 20 : AppSpacing.xl,
            vertical: compact ? 22 : 40,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1216),
              child: SizedBox(width: double.infinity, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavigationItem {
  const _NavigationItem({
    required this.label,
    required this.icon,
    required this.route,
  });

  final String label;
  final IconData icon;
  final String route;
}
