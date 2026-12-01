import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/alert_incident_model.dart';
import '../models/user_model.dart';
import '../services/notification_service.dart';
import '../services/push_notification_service.dart';
import '../viewmodels/alert_incident_viewmodel.dart';
import '../viewmodels/analytics_viewmodel.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../viewmodels/dashboard_viewmodel.dart';
import '../viewmodels/log_viewmodel.dart';
import '../viewmodels/network_viewmodel.dart';
import '../viewmodels/proxmox_viewmodel.dart';
import '../viewmodels/theme_viewmodel.dart';
import 'alerts_incidents_view.dart';
import 'emergency_call_view.dart';
import 'resource_view.dart';
import 'sla_analytics_view.dart';
import 'dashboard_view.dart';
import 'logs_view.dart';
import 'network_targets_view.dart';
import 'network_tools_view.dart';
import 'proxmox_view.dart';
import 'settings_view.dart';

class MainShellView extends StatefulWidget {
  const MainShellView({super.key});

  @override
  State<MainShellView> createState() => _MainShellViewState();
}

class _MainShellViewState extends State<MainShellView>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  int _selectedIndex = 0;
  final Set<int> _visitedTabs = {0};
  bool? _lastIsKabid;
  AppLifecycleState _lifecycleState = AppLifecycleState.resumed;
  int _pollTick = 0;
  int _activeSyncCount = 0;
  Timer? _pollingTimer;
  late AnimationController _syncController;
  late final Animation<double> _syncTurns;

  static const List<String> _teknisiTitles = [
    'Dashboard',
    'Alert & Tiket Insiden',
    'Cluster Proxmox',
    'Target ICMP & TCP',
    'Network Tools',
    'Analitik',
    'Log Sistem',
    'Pengaturan',
  ];

  static const List<String> _kabidTitles = [
    'Dashboard',
    'Rekap Gangguan',
    'Resource',
    'Analitik',
    'Pengaturan',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _syncController = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    );
    _syncTurns = Tween<double>(begin: 0.0, end: -1.0).animate(_syncController);
    _syncController.addStatusListener(_handleSyncAnimationStatus);

    NotificationService().onEmergencyAlertOpened = (alertId) {
      if (!mounted) return;
      final isKabid = context.read<AuthViewModel>().isKepalaBidang;
      if (!isKabid) {
        final alertVm = context.read<AlertIncidentViewModel>();
        alertVm.setTargetEmergencyAlertId(alertId);
        unawaited(
          _runTrackedSync(
            () => alertVm.pollActiveAlerts(triggerNotifications: false),
          ),
        );
      }
    };

    NotificationService().onOpenAlertsTab = () {
      if (!mounted) return;
      _selectPage(1);
    };

    final push = PushNotificationService();
    push.onForegroundAlert = (_) {
      if (!mounted) return;
      final isKabid = context.read<AuthViewModel>().isKepalaBidang;
      final alertVm = context.read<AlertIncidentViewModel>();
      unawaited(
        _runTrackedSync(
          () => alertVm.pollActiveAlerts(triggerNotifications: !isKabid),
        ),
      );
    };
    push.onEmergencyCallDeclined = (alertId) {
      if (!mounted) return;
      context.read<AlertIncidentViewModel>().dismissEmergencyCallById(alertId);
    };

    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_loadInitialData());
      _startBackgroundPolling();

      final acceptedId = push.consumePendingAcceptedAlertId();
      if (acceptedId != null) {
        NotificationService().onEmergencyAlertOpened?.call(acceptedId);
      }
    });
  }

  void _handleSyncAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed &&
        _activeSyncCount > 0 &&
        mounted) {
      _syncController.forward(from: 0.0);
    }
  }

  void _beginSyncAnimation() {
    if (!mounted) return;
    _activeSyncCount++;
    if (!_syncController.isAnimating) {
      _syncController.forward(from: 0.0);
    }
  }

  void _endSyncAnimation() {
    if (_activeSyncCount > 0) {
      _activeSyncCount--;
    }
  }

  Future<void> _runTrackedSync(Future<void> Function() task) async {
    _beginSyncAnimation();
    try {
      await task();
    } finally {
      _endSyncAnimation();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycleState = state;
    if (state == AppLifecycleState.resumed && mounted) {
      final isKabid = context.read<AuthViewModel>().isKepalaBidang;
      final alertVm = context.read<AlertIncidentViewModel>();
      unawaited(
        _runTrackedSync(
          () => alertVm.pollActiveAlerts(triggerNotifications: !isKabid),
        ),
      );
    }
  }

  Future<void> _loadInitialData() async {
    if (!mounted) return;
    final alertVm = context.read<AlertIncidentViewModel>();
    final dashboardVm = context.read<DashboardViewModel>();
    final proxmoxVm = context.read<ProxmoxViewModel>();
    final networkVm = context.read<NetworkViewModel>();
    final analyticsVm = context.read<AnalyticsViewModel>();

    await _runTrackedSync(() async {
      final alertFuture = alertVm.fetchAll(showLoading: true).then((_) {
        if (!mounted) return;
        if (alertVm.consumeOpenAlertsTabRequest()) {
          _selectPage(1);
        }
      });
      await Future.wait([
        dashboardVm.fetchDashboard(showLoading: true),
        alertFuture,
        proxmoxVm.fetchProxmoxData(showLoading: true),
        networkVm.fetchTargets(showLoading: true),
        analyticsVm.fetchAnalytics(showLoading: true),
        analyticsVm.fetchSevenDaySlaSummary(),
      ]);
    });
  }

  void _startBackgroundPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      if (!mounted || _lifecycleState != AppLifecycleState.resumed) return;
      _pollTick++;

      final isKabid = context.read<AuthViewModel>().isKepalaBidang;
      final refreshAlertsFull = isKabid
          ? (_selectedIndex == 0 || _selectedIndex == 1)
          : (_selectedIndex == 1);

      final futures = <Future<void>>[];

      if (refreshAlertsFull) {
        futures.add(
          context.read<AlertIncidentViewModel>().fetchAll(
            showLoading: false,
            triggerNotifications: !isKabid,
          ),
        );
      } else {
        futures.add(
          context.read<AlertIncidentViewModel>().pollActiveAlerts(
            triggerNotifications: !isKabid,
          ),
        );
      }

      if (isKabid) {
        switch (_selectedIndex) {
          case 0:
            futures.add(
              context.read<DashboardViewModel>().fetchDashboard(showLoading: false),
            );
            if (_pollTick % 3 == 0) {
              futures.add(
                context.read<AnalyticsViewModel>().fetchSevenDaySlaSummary(),
              );
            }
            break;
          case 2:
            futures.add(
              context.read<ProxmoxViewModel>().fetchProxmoxData(showLoading: false),
            );
            futures.add(
              context.read<NetworkViewModel>().fetchTargets(showLoading: false),
            );
            break;
          case 3:
            futures.add(
              context.read<AnalyticsViewModel>().fetchAnalytics(showLoading: false),
            );
            break;
        }
      } else {
        switch (_selectedIndex) {
          case 0:
            futures.add(
              context.read<DashboardViewModel>().fetchDashboard(showLoading: false),
            );
            if (_pollTick % 3 == 0) {
              futures.add(
                context.read<AnalyticsViewModel>().fetchSevenDaySlaSummary(),
              );
            }
            break;
          case 2:
            futures.add(
              context.read<ProxmoxViewModel>().fetchProxmoxData(showLoading: false),
            );
            break;
          case 3:
            futures.add(
              context.read<NetworkViewModel>().fetchTargets(showLoading: false),
            );
            break;
          case 5:
            futures.add(
              context.read<AnalyticsViewModel>().fetchAnalytics(showLoading: false),
            );
            break;
          case 6:
            futures.add(
              context.read<LogViewModel>().fetchLogs(showLoading: false),
            );
            break;
        }
      }

      if (futures.isNotEmpty) {
        unawaited(_runTrackedSync(() => Future.wait(futures)));
      }
    });
  }

  void _selectPage(int index) {
    final isKabid = context.read<AuthViewModel>().isKepalaBidang;
    setState(() {
      _selectedIndex = index;
      _visitedTabs.add(index);
    });

    final futures = <Future<void>>[];

    if (isKabid) {
      switch (index) {
        case 0:
          futures.add(
            context.read<DashboardViewModel>().fetchDashboard(showLoading: false),
          );
          futures.add(
            context.read<AlertIncidentViewModel>().fetchAll(showLoading: false),
          );
          futures.add(
            context.read<AnalyticsViewModel>().fetchSevenDaySlaSummary(),
          );
          break;
        case 1:
          futures.add(
            context.read<AlertIncidentViewModel>().fetchAll(showLoading: false),
          );
          break;
        case 2:
          futures.add(
            context.read<ProxmoxViewModel>().fetchProxmoxData(showLoading: false),
          );
          futures.add(
            context.read<NetworkViewModel>().fetchTargets(showLoading: false),
          );
          break;
        case 3:
          futures.add(
            context.read<AnalyticsViewModel>().fetchAnalytics(showLoading: false),
          );
          break;
      }
      if (futures.isNotEmpty) {
        unawaited(_runTrackedSync(() => Future.wait(futures)));
      }
      return;
    }

    switch (index) {
      case 0:
        futures.add(
          context.read<DashboardViewModel>().fetchDashboard(showLoading: false),
        );
        futures.add(
          context.read<AnalyticsViewModel>().fetchSevenDaySlaSummary(),
        );
        break;
      case 1:
        futures.add(
          context.read<AlertIncidentViewModel>().fetchAll(showLoading: false),
        );
        break;
      case 2:
        futures.add(
          context.read<ProxmoxViewModel>().fetchProxmoxData(showLoading: false),
        );
        break;
      case 3:
        futures.add(
          context.read<NetworkViewModel>().fetchTargets(showLoading: false),
        );
        break;
      case 4:
        final netVm = context.read<NetworkViewModel>();
        if (netVm.allTargets.isEmpty) {
          futures.add(netVm.fetchTargets(showLoading: false));
        }
        break;
      case 5:
        futures.add(
          context.read<AnalyticsViewModel>().fetchAnalytics(showLoading: false),
        );
        break;
      case 6:
        final logVm = context.read<LogViewModel>();
        final hasExistingLogs = logVm.taskLogs.isNotEmpty ||
            logVm.clusterLogs.isNotEmpty ||
            logVm.systemLogs.isNotEmpty;
        futures.add(logVm.fetchLogs(showLoading: !hasExistingLogs));
        break;
    }

    if (futures.isNotEmpty) {
      unawaited(_runTrackedSync(() => Future.wait(futures)));
    }
  }

  void _refreshCurrentPage() {
    _selectPage(_selectedIndex);
  }

  @override
  void dispose() {
    NotificationService().onEmergencyAlertOpened = null;
    NotificationService().onOpenAlertsTab = null;
    PushNotificationService().onForegroundAlert = null;
    PushNotificationService().onEmergencyCallDeclined = null;
    WidgetsBinding.instance.removeObserver(this);
    _pollingTimer?.cancel();
    _syncController.removeStatusListener(_handleSyncAnimationStatus);
    _syncController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppTheme.of(context);
    final isDarkMode = context.select<ThemeViewModel, bool>(
      (vm) => vm.isDarkMode,
    );
    final isKabid = context.select<AuthViewModel, bool>(
      (vm) => vm.isKepalaBidang,
    );
    if (_lastIsKabid != isKabid) {
      _lastIsKabid = isKabid;
      _visitedTabs
        ..clear()
        ..add(0);
      if (_selectedIndex >= (isKabid ? _kabidTitles.length : _teknisiTitles.length)) {
        _selectedIndex = 0;
      }
    }

    final titles = isKabid ? _kabidTitles : _teknisiTitles;
    final settingsIndex = isKabid ? 4 : 7;
    final toolsIndex = isKabid ? -1 : 4;
    final safeIndex = _selectedIndex >= titles.length ? 0 : _selectedIndex;
    _visitedTabs.add(safeIndex);

    final pendingCall = context.select<AlertIncidentViewModel, AlertModel?>(
      (vm) => vm.pendingEmergencyCall,
    );
    final activeAlertCount = context.select<AlertIncidentViewModel, int>(
      (vm) => vm.activeAlertCount,
    );

    if (!isKabid && pendingCall != null) {
      return EmergencyCallView(alert: pendingCall);
    }

    return Scaffold(
      backgroundColor: colors.bgMain,
      drawer: _buildDrawer(
        context,
        activeAlertCount,
        isKabid: isKabid,
        colors: colors,
      ),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: colors.bgMain,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: colors.textMain),
        title: Row(
          children: [
            Expanded(
              child: Text(
                titles[safeIndex],
                style: TextStyle(
                  color: colors.textMain,
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                  letterSpacing: -0.5,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => context.read<ThemeViewModel>().toggleTheme(),
            tooltip: isDarkMode ? 'Beralih ke Mode Terang' : 'Beralih ke Mode Gelap',
            icon: Icon(
              isDarkMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              color: isDarkMode ? AppTheme.statusWarning : colors.textSecondary,
              size: 21,
            ),
          ),
          if (activeAlertCount > 0 && safeIndex != 1)
            IconButton(
              onPressed: () => _selectPage(1),
              icon: Badge(
                label: Text('$activeAlertCount', style: const TextStyle(color: Colors.white)),
                backgroundColor: AppTheme.statusDown,
                child: const Icon(
                  Icons.notifications_active_rounded,
                  color: AppTheme.statusDown,
                ),
              ),
            ),
          if (safeIndex != settingsIndex && safeIndex != toolsIndex)
            IconButton(
              onPressed: _refreshCurrentPage,
              tooltip: 'Sinkronisasi Data',
              icon: RotationTransition(
                turns: _syncTurns,
                child: Icon(Icons.sync_rounded, color: colors.textSecondary),
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: _buildBody(isKabid: isKabid, safeIndex: safeIndex),
    );
  }

  Widget _buildBody({required bool isKabid, required int safeIndex}) {
    final tabCount = isKabid ? _kabidTitles.length : _teknisiTitles.length;
    return IndexedStack(
      index: safeIndex,
      children: List.generate(tabCount, (index) {
        if (!_visitedTabs.contains(index)) {
          return const SizedBox.shrink();
        }
        return _buildTabPage(isKabid: isKabid, index: index);
      }),
    );
  }

  Widget _buildTabPage({required bool isKabid, required int index}) {
    if (isKabid) {
      switch (index) {
        case 0:
          return DashboardView(
            onOpenIncidentsTab: () => _selectPage(1),
            onOpenResourceTab: () => _selectPage(2),
            onOpenAnalyticsTab: () => _selectPage(3),
          );
        case 1:
          return const AlertsIncidentsView();
        case 2:
          return const ResourceView();
        case 3:
          return const SlaAnalyticsView();
        case 4:
          return const SettingsView();
        default:
          return const SizedBox.shrink();
      }
    }

    switch (index) {
      case 0:
        return DashboardView(
          onOpenIncidentsTab: () => _selectPage(1),
          onOpenAnalyticsTab: () => _selectPage(5),
        );
      case 1:
        return const AlertsIncidentsView();
      case 2:
        return const ProxmoxView();
      case 3:
        return NetworkTargetsView(
          onOpenNetworkToolsTab: () => _selectPage(4),
        );
      case 4:
        return const NetworkToolsView();
      case 5:
        return const SlaAnalyticsView();
      case 6:
        return const LogsView();
      case 7:
        return const SettingsView();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildDrawer(
    BuildContext context,
    int activeAlerts, {
    required bool isKabid,
    required ProxViewThemeColors colors,
  }) {
    final user = context.select<AuthViewModel, UserModel?>(
      (vm) => vm.currentUser,
    );
    final userName = user?.name ?? 'User';
    final userInitial = userName.isNotEmpty ? userName[0].toUpperCase() : 'U';

    return Drawer(
      backgroundColor: colors.bgCard,
      surfaceTintColor: Colors.transparent,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(top: 48, bottom: 24, left: 24, right: 24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.statusTeal.withValues(alpha: 0.08),
                  colors.bgCard,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border(bottom: BorderSide(color: colors.borderColor)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RepaintBoundary(
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      Transform.translate(
                        offset: const Offset(0, 1.5),
                        child: ImageFiltered(
                          imageFilter: ImageFilter.blur(sigmaX: 2.5, sigmaY: 2.5),
                          child: Image.asset(
                            'assets/diskominfosubang.png',
                            height: 56,
                            fit: BoxFit.contain,
                            alignment: Alignment.centerLeft,
                            color: Colors.black.withValues(alpha: 0.55),
                          ),
                        ),
                      ),
                      Image.asset(
                        'assets/diskominfosubang.png',
                        height: 56,
                        fit: BoxFit.contain,
                        alignment: Alignment.centerLeft,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'ProxView Monitoring Server Proxmox',
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.6,
                  ),
                ),
              ],
            ),
          ),
          
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 12),
              physics: const BouncingScrollPhysics(),
              children: isKabid
                  ? [
                      _buildDrawerItem(
                        Icons.space_dashboard_rounded,
                        _kabidTitles[0],
                        0,
                        colors: colors,
                      ),
                      _buildDrawerItem(
                        Icons.assignment_late_rounded,
                        _kabidTitles[1],
                        1,
                        colors: colors,
                        badgeCount: activeAlerts,
                      ),
                      _buildDrawerItem(
                        Icons.hub_rounded,
                        _kabidTitles[2],
                        2,
                        colors: colors,
                      ),
                      _buildDrawerItem(
                        Icons.insert_chart_rounded,
                        _kabidTitles[3],
                        3,
                        colors: colors,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 24,
                        ),
                        child: Divider(color: colors.borderColor, height: 1),
                      ),
                      _buildDrawerItem(
                        Icons.settings_rounded,
                        _kabidTitles[4],
                        4,
                        colors: colors,
                      ),
                    ]
                  : [
                      _buildDrawerItem(
                        Icons.dashboard_customize_rounded,
                        _teknisiTitles[0],
                        0,
                        colors: colors,
                      ),
                      _buildDrawerItem(
                        Icons.crisis_alert_rounded,
                        _teknisiTitles[1],
                        1,
                        colors: colors,
                        badgeCount: activeAlerts,
                      ),
                      _buildDrawerItem(
                        Icons.dns_rounded,
                        _teknisiTitles[2],
                        2,
                        colors: colors,
                      ),
                      _buildDrawerItem(
                        Icons.router_rounded,
                        _teknisiTitles[3],
                        3,
                        colors: colors,
                      ),
                      _buildDrawerItem(
                        Icons.troubleshoot_rounded,
                        _teknisiTitles[4],
                        4,
                        colors: colors,
                      ),
                      _buildDrawerItem(
                        Icons.insert_chart_rounded,
                        _teknisiTitles[5],
                        5,
                        colors: colors,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 24,
                        ),
                        child: Divider(color: colors.borderColor, height: 1),
                      ),
                      _buildDrawerItem(
                        Icons.terminal_rounded,
                        _teknisiTitles[6],
                        6,
                        colors: colors,
                      ),
                      _buildDrawerItem(
                        Icons.settings_rounded,
                        _teknisiTitles[7],
                        7,
                        colors: colors,
                      ),
                    ],
            ),
          ),

          if (user != null)
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colors.bgCard,
                  border: Border(top: BorderSide(color: colors.borderColor)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppTheme.statusTeal.withValues(alpha: 0.15),
                      child: Text(
                        userInitial,
                        style: const TextStyle(
                          color: AppTheme.statusTeal,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            userName,
                            style: TextStyle(
                              color: colors.textMain,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.statusTeal.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppTheme.statusTeal.withValues(alpha: 0.3)),
                            ),
                            child: Text(
                              user.role.toUpperCase(),
                              style: const TextStyle(
                                color: AppTheme.statusTeal,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem(
    IconData icon,
    String title,
    int index, {
    required ProxViewThemeColors colors,
    int badgeCount = 0,
  }) {
    final isSelected = _selectedIndex == index;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: isSelected
            ? AppTheme.statusTeal.withValues(alpha: 0.1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
        leading: Icon(
          icon,
          color: isSelected ? AppTheme.statusTeal : colors.textHint,
          size: 21,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isSelected ? colors.textMain : colors.textSecondary,
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
        trailing: badgeCount > 0
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.statusDown.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.statusDown.withValues(alpha: 0.25)),
                ),
                child: Text(
                  '$badgeCount',
                  style: const TextStyle(
                    color: AppTheme.statusDown,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            : null,
        onTap: () {
          Navigator.pop(context);
          if (!isSelected) {
            _selectPage(index);
          }
        },
      ),
    );
  }
}