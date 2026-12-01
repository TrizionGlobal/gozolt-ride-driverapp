import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/socket_service.dart';
import '../../../core/services/notification_service.dart';
import '../../driver/presentation/providers/driver_provider.dart';
import '../../driver/presentation/providers/driver_status_provider.dart';
import '../../driver/presentation/providers/earnings_provider.dart';
import '../../driver/presentation/providers/location_provider.dart';
import '../../ride/presentation/providers/ride_session_provider.dart';
import 'account_tab/account_tab_screen.dart';
import 'earning_tab/earning_tab_screen.dart';
import 'history_tab/history_tab_screen.dart';
import 'home_tab/home_tab_screen.dart';
import 'widgets/bottom_nav_bar.dart';

final homeTabIndexProvider = StateProvider<int>((ref) => 0);

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell>
    with WidgetsBindingObserver {
  final List<int> _tabHistory = [];
  bool _isPopping = false;
  StreamSubscription? _tipSub;
  StreamSubscription? _notifSub;
  Timer? _statusSyncTimer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Fetch initial data
    Future.microtask(() {
      ref.read(driverProfileProvider.notifier).fetchProfile();
      ref.read(todayEarningsProvider.notifier).fetchTodayEarnings();
    });
    // Initialize location tracking service
    ref.read(locationUpdateProvider);

    // Listen to incoming tips
    final socketService = ref.read(socketServiceProvider);
    _tipSub = socketService.onTipAdded.listen((data) {
      if (!mounted) return;
      final amount = data['amount'] as num?;
      if (amount != null && amount > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Awesome! You just received a €${amount.toStringAsFixed(2)} tip!'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
        // Refresh earnings to reflect the new tip
        ref.read(todayEarningsProvider.notifier).fetchTodayEarnings();
      }
    });

    // Listen to push notification data (e.g. Admin selfie verification approval/rejection)
    final notificationService = ref.read(notificationServiceProvider);
    _notifSub = notificationService.onNotificationData.listen((data) {
      if (!mounted) return;
      final type = data['type']?.toString();
      if (type == 'SELFIE_VERIFICATION_APPROVED') {
        ref.read(driverProfileProvider.notifier).fetchProfile();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Identity verified! You are now online and ready for rides.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 4),
          ),
        );
      } else if (type == 'SELFIE_VERIFICATION_REJECTED') {
        final reason = data['reason']?.toString() ?? '';
        ref.read(driverProfileProvider.notifier).silentRefreshProfile();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              reason.isNotEmpty
                  ? 'Selfie rejected: $reason. Please retake your selfie.'
                  : 'Selfie verification rejected. Please retake a clear selfie.',
            ),
            backgroundColor: Colors.redAccent,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    });

    // Periodically sync online status while offline so admin selfie approval
    // automatically flips the driver online within seconds even without FCM.
    _statusSyncTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      if (ref.read(driverStatusProvider).isOffline) {
        ref.read(driverProfileProvider.notifier).silentRefreshProfile();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tipSub?.cancel();
    _notifSub?.cancel();
    _statusSyncTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Refresh profile (syncs admin-approved online state & WebSocket)
      ref.read(driverProfileProvider.notifier).silentRefreshProfile();
      // App came back to foreground — reconnect WebSocket if driver is online
      final driverStatus = ref.read(driverStatusProvider);
      final socketService = ref.read(socketServiceProvider);
      if ((driverStatus.isOnline || driverStatus.isOnRide) &&
          !socketService.isConnected) {
        if (kDebugMode) print('[HomeShell] App resumed, reconnecting WebSocket...');
        socketService.reconnect();
      }
      // Refresh today's earnings pill so it stays current
      ref.read(todayEarningsProvider.notifier).fetchTodayEarnings();
    }
  }

  final _screens = const [
    HomeTabScreen(),
    EarningTabScreen(),
    HistoryTabScreen(),
    AccountTabScreen(),
  ];

  void _handlePop() {
    if (_tabHistory.isNotEmpty) {
      final prevTab = _tabHistory.removeLast();
      setState(() {
        _isPopping = true;
      });
      ref.read(homeTabIndexProvider.notifier).state = prevTab;
      setState(() {
        _isPopping = false;
      });
    } else {
      setState(() {
        _isPopping = true;
      });
      ref.read(homeTabIndexProvider.notifier).state = 0;
      setState(() {
        _isPopping = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Watch location provider so it rebuilds on status changes
    ref.watch(locationUpdateProvider);
    final currentIndex = ref.watch(homeTabIndexProvider);
    final driverStatus = ref.watch(driverStatusProvider);
    final isOnline = driverStatus.isOnline;
    final ride = ref.watch(rideSessionProvider);

    // Listen to tab changes to build history
    ref.listen<int>(homeTabIndexProvider, (previous, next) {
      if (_isPopping) return;
      if (previous != null && previous != next) {
        setState(() {
          _tabHistory.remove(next);
          _tabHistory.add(previous);
        });
      }
    });

    return PopScope(
      canPop: currentIndex == 0 && _tabHistory.isEmpty,
      onPopInvoked: (didPop) {
        if (didPop) return;
        _handlePop();
      },
      child: Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      extendBody: true,
      body: IndexedStack(
        index: currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: (isOnline || ride != null)
          ? null
          : AppBottomNavBar(
              currentIndex: currentIndex,
              onTap: (index) {
                ref.read(homeTabIndexProvider.notifier).state = index;
              },
            ),
      ),
    );
  }
}
