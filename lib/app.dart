import 'package:flutter/material.dart';

import 'app_controller.dart';
import 'features/auth/account_page.dart';
import 'features/dashboard/dashboard_page.dart';
import 'features/onboarding/intro_page.dart';
import 'features/settings/settings_page.dart';
import 'features/mpesa/mpesa_page.dart';
import 'features/customers/customers_page.dart';
import 'features/stock/stock_page.dart';
import 'features/sales/sales_page.dart';
import 'features/expenses/expenses_page.dart';
import 'features/finance/profit_page.dart';
import 'features/debts/debts_page.dart';
import 'features/imports/imports_page.dart';
import 'features/reports/reports_page.dart';
import 'features/workspaces/workspaces_page.dart';
import 'features/workspaces/session_home_page.dart';
import 'features/tools/tools_page.dart';
import 'ui/theme.dart';
import 'ui/glass.dart';

class HesabuApp extends StatelessWidget {
  const HesabuApp({required this.controller, super.key});
  final AppController controller;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => MaterialApp(
      title: 'HESABU',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: controller.themeMode,
      home: _Workspace(controller: controller),
    ),
  );
}

class _Workspace extends StatelessWidget {
  const _Workspace({required this.controller});
  final AppController controller;
  @override
  Widget build(BuildContext context) {
    if (controller.storageLocked) {
      return const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Text(
              'Local storage is locked because deletion did not finish. Close and restart HESABU. No business data was sent.',
            ),
          ),
        ),
      );
    }
    final content = switch (controller.page) {
      AppPage.intro => IntroPage(controller: controller),
      AppPage.account => AccountPage(controller: controller),
      AppPage.dashboard => DashboardPage(controller: controller),
      AppPage.tools => ToolsPage(controller: controller),
      AppPage.settings => SettingsPage(controller: controller),
      AppPage.mpesa => MpesaPage(controller: controller, importMode: false),
      AppPage.customers => CustomersPage(controller: controller),
      AppPage.stock => StockPage(controller: controller),
      AppPage.sales => SalesPage(controller: controller),
      AppPage.expenses => ExpensesPage(controller: controller),
      AppPage.profit => ProfitPage(controller: controller),
      AppPage.debts => DebtsPage(controller: controller),
      AppPage.imports => ImportsPage(controller: controller),
      AppPage.reports => ReportsPage(controller: controller),
      AppPage.workspaces => WorkspacesPage(controller: controller),
      AppPage.sessionHome => SessionHomePage(controller: controller),
      AppPage.statementImport => MpesaPage(
        controller: controller,
        provider: controller.selectedStatementProvider,
      ),
    };
    final floatingNavigation = controller.signedIn;
    final visibleNavigation =
        floatingNavigation &&
        (controller.page == AppPage.dashboard ||
            controller.page == AppPage.settings);
    return PopScope(
      // Keep Android Back as a normal one-page pop. Home and Recents remain
      // operating-system actions and never alter this navigation history.
      canPop: !controller.canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          controller.goBack();
        }
      },
      child: HesabuBackdrop(
        child: Scaffold(
          drawer: controller.signedIn
              ? _MobileNavigationDrawer(controller: controller)
              : null,
          appBar: AppBar(
            toolbarHeight: 76,
            leading: _isToolPage(controller.page)
                ? IconButton(
                    tooltip: 'Back',
                    icon: const Icon(Icons.arrow_back),
                    onPressed: controller.busy ? null : controller.goBack,
                  )
                : null,
            title: const HesabuBrand(compact: true),
            flexibleSpace: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: Theme.of(context).colorScheme.onSurface
                        .withValues(alpha: .06),
                  ),
                ),
              ),
            ),
            actions: [
              // Tool pages already have a back arrow. Hiding the duplicate
              // dashboard action there keeps the app bar usable on narrow phones
              // and with large accessibility text.
              if (controller.signedIn && !_isToolPage(controller.page))
                IconButton(
                  tooltip: 'Dashboard',
                  icon: const Icon(Icons.dashboard_outlined),
                  onPressed: controller.busy
                      ? null
                      : () => controller.navigate(AppPage.dashboard),
                ),
              if (controller.signedIn)
                IconButton(
                  tooltip: 'Workspaces',
                  icon: const Icon(Icons.business_center_outlined),
                  onPressed: controller.busy
                      ? null
                      : () => controller.navigate(AppPage.workspaces),
                ),
              if (!controller.signedIn && controller.page != AppPage.intro)
                IconButton(
                  tooltip: 'Introduction',
                  icon: const Icon(Icons.home_outlined),
                  onPressed: controller.busy
                      ? null
                      : () => controller.navigate(AppPage.intro),
                ),
              IconButton(
                tooltip: 'Settings',
                icon: const Icon(Icons.settings_outlined),
                onPressed: controller.busy
                    ? null
                    : () => controller.navigate(AppPage.settings),
              ),
              const SizedBox(width: 12),
            ],
          ),
          body: LayoutBuilder(
            builder: (context, constraints) {
              final desktop =
                  constraints.maxWidth >= 900 && controller.signedIn;
              final page = AbsorbPointer(
                absorbing: controller.busy,
                child: content,
              );
              if (desktop) {
                return Row(
                  children: [
                    _DesktopNavRail(controller: controller),
                    Expanded(child: page),
                  ],
                );
              }
              return Stack(
                children: [
                  Positioned.fill(child: page),
                  if (visibleNavigation)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 8,
                      child: SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Align(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 440),
                              child: GlassPanel(
                                radius: 32,
                                // Keep this control visibly glassy but never
                                // transparent over scrolling cards.
                                fillOpacity: 0.94,
                                refraction: false,
                                refractionStrength: 0.8,
                                grouped: false,
                                child: NavigationBar(
                                  selectedIndex:
                                      controller.page == AppPage.settings
                                      ? 1
                                      : 0,
                                  onDestinationSelected: controller.busy
                                      ? null
                                      : (i) => controller.navigate(
                                          i == 0
                                              ? AppPage.dashboard
                                              : AppPage.settings,
                                        ),
                                  destinations: const [
                                    NavigationDestination(
                                      icon: Icon(Icons.grid_view_outlined),
                                      selectedIcon: Icon(Icons.grid_view),
                                      label: 'Dashboard',
                                    ),
                                    NavigationDestination(
                                      icon: Icon(Icons.settings_outlined),
                                      selectedIcon: Icon(Icons.settings),
                                      label: 'Settings',
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MobileNavigationDrawer extends StatelessWidget {
  const _MobileNavigationDrawer({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Drawer(
      backgroundColor: theme.colorScheme.surface,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 20, 12, 20),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 8, 12, 24),
              child: HesabuBrand(compact: false),
            ),
            _item(
              context,
              'Overview',
              Icons.dashboard_outlined,
              AppPage.dashboard,
            ),
            _item(context, 'Tools', Icons.widgets_outlined, AppPage.tools),
            _item(
              context,
              'Workspaces',
              Icons.business_center_outlined,
              AppPage.workspaces,
            ),
            _item(
              context,
              'Reports',
              Icons.insert_chart_outlined,
              AppPage.reports,
            ),
            const Divider(height: 32),
            _item(
              context,
              'Settings',
              Icons.settings_outlined,
              AppPage.settings,
            ),
          ],
        ),
      ),
    );
  }

  Widget _item(
    BuildContext context,
    String label,
    IconData icon,
    AppPage page,
  ) {
    final selected = controller.page == page;
    return ListTile(
      selected: selected,
      leading: Icon(icon),
      title: Text(label),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onTap: controller.busy
          ? null
          : () {
              Navigator.pop(context);
              controller.navigate(
                page == AppPage.reports &&
                        controller.workspaces.activeSession() == null
                    ? AppPage.workspaces
                    : page,
              );
            },
    );
  }
}

class _DesktopNavRail extends StatelessWidget {
  const _DesktopNavRail({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 204,
    child: GlassPanel(
      radius: 0,
      fillOpacity: .18,
      refractionStrength: 1.4,
      grouped: false,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const HesabuBrand(compact: false),
              const SizedBox(height: 28),
              _nav(
                context,
                'Overview',
                Icons.dashboard_outlined,
                AppPage.dashboard,
              ),
              _nav(context, 'Tools', Icons.widgets_outlined, AppPage.tools),
              _nav(
                context,
                'Workspaces',
                Icons.business_center_outlined,
                AppPage.workspaces,
              ),
              _nav(
                context,
                'Reports',
                Icons.insert_chart_outlined,
                AppPage.reports,
              ),
              const Spacer(),
              _nav(
                context,
                'Settings',
                Icons.settings_outlined,
                AppPage.settings,
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _nav(BuildContext context, String label, IconData icon, AppPage page) {
    final selected = controller.page == page;
    final color = selected
        ? Theme.of(context).colorScheme.onPrimary
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected
            ? Theme.of(context).colorScheme.primary.withValues(alpha: .82)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: controller.busy
              ? null
              : () => controller.navigate(
                  page == AppPage.reports &&
                          controller.workspaces.activeSession() == null
                      ? AppPage.workspaces
                      : page,
                ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Icon(icon, size: 19, color: color),
                const SizedBox(width: 10),
                Text(label, style: TextStyle(color: color)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

bool _isToolPage(AppPage page) => switch (page) {
  AppPage.mpesa ||
  AppPage.customers ||
  AppPage.stock ||
  AppPage.sales ||
  AppPage.expenses ||
  AppPage.profit ||
  AppPage.debts ||
  AppPage.imports ||
  AppPage.reports ||
  AppPage.statementImport ||
  AppPage.sessionHome => true,
  AppPage.intro ||
  AppPage.account ||
  AppPage.dashboard ||
  AppPage.tools ||
  AppPage.workspaces ||
  AppPage.settings => false,
};
