import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/socket_service.dart';
import '../../../../core/providers/dio_provider.dart';
import 'driver_status_provider.dart';

class ExpiredDocumentInfo {
  const ExpiredDocumentInfo({
    required this.type,
    required this.label,
    required this.expiresAt,
  });

  final String type;
  final String label;
  final String expiresAt;

  factory ExpiredDocumentInfo.fromMap(Map<String, dynamic> map) {
    return ExpiredDocumentInfo(
      type: map['type']?.toString() ?? '',
      label: map['label']?.toString() ?? 'Document',
      expiresAt: map['expiresAt']?.toString() ?? '',
    );
  }
}

class ComplianceAlert {
  const ComplianceAlert({
    required this.event,
    required this.title,
    required this.message,
    this.reason,
  });

  final String event;
  final String title;
  final String message;
  final String? reason;
}

class DriverComplianceState {
  const DriverComplianceState({
    this.isOnline = false,
    this.paidJourneyActive = false,
    this.currentSessionSeconds = 0,
    this.totalDriveSeconds = 0,
    this.remainingTo3hSeconds = 10800,
    this.remainingTo6hSeconds = 21600,
    this.remainingTo12hSeconds = 43200,
    this.approaching12hWarning = false,
    this.breakPendingStart = false,
    this.isStartingBreak = false,
    this.breakRequired = false,
    this.breakUntil,
    this.breakRemainingSeconds = 0,
    this.restRequired = false,
    this.restUntil,
    this.restRemainingSeconds = 0,
    this.requireFreshSelfie = false,
    this.pendingOfflineReason,
    this.hasExpiredDocuments = false,
    this.expiredDocuments = const [],
    this.latestAlert,
  });

  final bool isOnline;
  final bool paidJourneyActive;
  final int currentSessionSeconds;
  final int totalDriveSeconds;
  final int remainingTo3hSeconds;
  final int? remainingTo6hSeconds;
  final int remainingTo12hSeconds;
  final bool approaching12hWarning;
  final bool breakPendingStart;
  final bool isStartingBreak;
  final bool breakRequired;
  final DateTime? breakUntil;
  final int breakRemainingSeconds;
  final bool restRequired;
  final DateTime? restUntil;
  final int restRemainingSeconds;
  final bool requireFreshSelfie;
  final String? pendingOfflineReason;
  final bool hasExpiredDocuments;
  final List<ExpiredDocumentInfo> expiredDocuments;
  final ComplianceAlert? latestAlert;

  bool get isBlockedFromGoingOnline =>
      hasExpiredDocuments ||
      breakPendingStart ||
      (breakRequired && breakRemainingSeconds > 0) ||
      (restRequired && restRemainingSeconds > 0);

  String get expiredDocumentsMessage {
    if (expiredDocuments.isEmpty) {
      return 'One or more of your documents have expired. Please re-upload your updated document before going online.';
    }
    final names = expiredDocuments.map((d) => d.label).join(', ');
    return 'Your $names ${expiredDocuments.length == 1 ? 'has' : 'have'} expired. Please re-upload your updated document before going online.';
  }

  DriverComplianceState copyWith({
    bool? isOnline,
    bool? paidJourneyActive,
    int? currentSessionSeconds,
    int? totalDriveSeconds,
    int? remainingTo3hSeconds,
    int? remainingTo6hSeconds,
    bool clearRemainingTo6h = false,
    int? remainingTo12hSeconds,
    bool? approaching12hWarning,
    bool? breakPendingStart,
    bool? isStartingBreak,
    bool? breakRequired,
    DateTime? breakUntil,
    bool clearBreakUntil = false,
    int? breakRemainingSeconds,
    bool? restRequired,
    DateTime? restUntil,
    bool clearRestUntil = false,
    int? restRemainingSeconds,
    bool? requireFreshSelfie,
    String? pendingOfflineReason,
    bool clearPendingOfflineReason = false,
    bool? hasExpiredDocuments,
    List<ExpiredDocumentInfo>? expiredDocuments,
    ComplianceAlert? latestAlert,
    bool clearAlert = false,
  }) {
    return DriverComplianceState(
      isOnline: isOnline ?? this.isOnline,
      paidJourneyActive: paidJourneyActive ?? this.paidJourneyActive,
      currentSessionSeconds:
          currentSessionSeconds ?? this.currentSessionSeconds,
      totalDriveSeconds: totalDriveSeconds ?? this.totalDriveSeconds,
      remainingTo3hSeconds:
          remainingTo3hSeconds ?? this.remainingTo3hSeconds,
      remainingTo6hSeconds: clearRemainingTo6h
          ? null
          : remainingTo6hSeconds ?? this.remainingTo6hSeconds,
      remainingTo12hSeconds:
          remainingTo12hSeconds ?? this.remainingTo12hSeconds,
      approaching12hWarning:
          approaching12hWarning ?? this.approaching12hWarning,
      breakPendingStart: breakPendingStart ?? this.breakPendingStart,
      isStartingBreak: isStartingBreak ?? this.isStartingBreak,
      breakRequired: breakRequired ?? this.breakRequired,
      breakUntil: clearBreakUntil ? null : breakUntil ?? this.breakUntil,
      breakRemainingSeconds:
          breakRemainingSeconds ?? this.breakRemainingSeconds,
      restRequired: restRequired ?? this.restRequired,
      restUntil: clearRestUntil ? null : restUntil ?? this.restUntil,
      restRemainingSeconds: restRemainingSeconds ?? this.restRemainingSeconds,
      requireFreshSelfie: requireFreshSelfie ?? this.requireFreshSelfie,
      pendingOfflineReason: clearPendingOfflineReason
          ? null
          : pendingOfflineReason ?? this.pendingOfflineReason,
      hasExpiredDocuments: hasExpiredDocuments ?? this.hasExpiredDocuments,
      expiredDocuments: expiredDocuments ?? this.expiredDocuments,
      latestAlert: clearAlert ? null : latestAlert ?? this.latestAlert,
    );
  }
}

final driverComplianceProvider =
    StateNotifierProvider<DriverComplianceNotifier, DriverComplianceState>(
        (ref) {
  return DriverComplianceNotifier(ref);
});

class DriverComplianceNotifier extends StateNotifier<DriverComplianceState> {
  DriverComplianceNotifier(this._ref) : super(const DriverComplianceState()) {
    _listenToSocket();
    fetchStatus();
  }

  final Ref _ref;
  StreamSubscription<Map<String, dynamic>>? _socketSub;
  Timer? _ticker;

  void _listenToSocket() {
    final socket = _ref.read(socketServiceProvider);
    _socketSub = socket.onComplianceEvent.listen((data) {
      final event = data['event'] as String? ?? '';
      if (event == 'driver:compliance:warning') {
        state = state.copyWith(
          approaching12hWarning: true,
          latestAlert: ComplianceAlert(
            event: event,
            title: data['title'] as String? ?? 'Daily Driving Limit Warning',
            message: data['message'] as String? ??
                'Warning: You are approaching your daily driving limit.',
          ),
        );
      } else if (event == 'driver:compliance:pending_offline') {
        state = state.copyWith(
          pendingOfflineReason: data['reason'] as String?,
          latestAlert: ComplianceAlert(
            event: event,
            title: 'Auto-Offline Scheduled',
            message: data['message'] as String? ??
                'You will be automatically set offline after completing your current job.',
            reason: data['reason'] as String?,
          ),
        );
      } else if (event == 'driver:compliance:offline') {
        _ref
            .read(driverStatusProvider.notifier)
            .syncOnlineFromServer(isOnline: false);

        state = state.copyWith(
          isOnline: false,
          paidJourneyActive: false,
          breakPendingStart: data['breakPendingStart'] as bool? ?? false,
          clearPendingOfflineReason: true,
          requireFreshSelfie: data['requireFreshSelfie'] as bool? ?? true,
          latestAlert: ComplianceAlert(
            event: event,
            title: data['title'] as String? ?? 'Automatically Set Offline',
            message: data['message'] as String? ??
                'You have been automatically set offline due to driving-hour rules.',
            reason: data['reason'] as String?,
          ),
        );
        fetchStatus();
      } else if (event == 'driver:compliance:updated') {
        fetchStatus();
      }
    });
  }

  void _applyStatusMap(Map<String, dynamic> data) {
    final breakUntilStr = data['breakUntil'] as String?;
    final restUntilStr = data['restUntil'] as String?;

    state = state.copyWith(
      isOnline: data['isOnline'] as bool? ?? false,
      paidJourneyActive: data['paidJourneyActive'] as bool? ?? false,
      currentSessionSeconds: data['currentSessionSeconds'] as int? ?? 0,
      totalDriveSeconds: data['totalDriveSeconds'] as int? ?? 0,
      remainingTo3hSeconds: data['remainingTo3hSeconds'] as int? ?? 10800,
      remainingTo6hSeconds: data['remainingTo6hSeconds'] as int?,
      clearRemainingTo6h: data['remainingTo6hSeconds'] == null,
      remainingTo12hSeconds: data['remainingTo12hSeconds'] as int? ?? 43200,
      approaching12hWarning: data['approaching12hWarning'] as bool? ?? false,
      breakPendingStart: data['breakPendingStart'] as bool? ?? false,
      breakRequired: data['breakRequired'] as bool? ?? false,
      breakUntil:
          breakUntilStr != null ? DateTime.tryParse(breakUntilStr) : null,
      clearBreakUntil: breakUntilStr == null,
      breakRemainingSeconds: data['breakRemainingSeconds'] as int? ?? 0,
      restRequired: data['restRequired'] as bool? ?? false,
      restUntil: restUntilStr != null ? DateTime.tryParse(restUntilStr) : null,
      clearRestUntil: restUntilStr == null,
      restRemainingSeconds: data['restRemainingSeconds'] as int? ?? 0,
      requireFreshSelfie: data['requireFreshSelfie'] as bool? ?? false,
      pendingOfflineReason: data['pendingOfflineReason'] as String?,
      clearPendingOfflineReason: data['pendingOfflineReason'] == null,
      hasExpiredDocuments: data['hasExpiredDocuments'] as bool? ?? false,
      expiredDocuments: (data['expiredDocuments'] as List<dynamic>?)
              ?.whereType<Map>()
              .map((e) =>
                  ExpiredDocumentInfo.fromMap(Map<String, dynamic>.from(e)))
              .toList() ??
          const [],
    );

    _ensureTicker();
  }

  Future<void> fetchStatus() async {
    try {
      final dio = _ref.read(dioProvider);
      final response = await dio.get(ApiConstants.driverComplianceStatus);
      final data = response.data;
      if (data is Map<String, dynamic>) {
        _applyStatusMap(data);
      }
    } catch (e) {
      if (kDebugMode) {
        print('[DriverCompliance] fetchStatus error: $e');
      }
    }
  }

  Future<void> startMandatoryBreak() async {
    if (state.isStartingBreak) return;
    state = state.copyWith(isStartingBreak: true);
    try {
      final dio = _ref.read(dioProvider);
      final response = await dio.post(ApiConstants.driverStartBreak);
      final data = response.data;
      if (data is Map<String, dynamic>) {
        _applyStatusMap(data);
      } else {
        await fetchStatus();
      }
    } catch (e) {
      if (kDebugMode) {
        print('[DriverCompliance] startMandatoryBreak error: $e');
      }
    } finally {
      if (mounted) {
        state = state.copyWith(isStartingBreak: false);
      }
    }
  }

  void _ensureTicker() {
    _ticker?.cancel();
    if (!state.isOnline && !state.breakRequired && !state.restRequired) {
      return;
    }

    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final now = DateTime.now();

      int breakRem = state.breakRemainingSeconds;
      bool breakReq = state.breakRequired;
      if (state.breakUntil != null) {
        final diff = state.breakUntil!.difference(now).inSeconds;
        if (diff <= 0) {
          breakRem = 0;
          breakReq = false;
          fetchStatus();
        } else {
          breakRem = diff;
        }
      }

      int restRem = state.restRemainingSeconds;
      bool restReq = state.restRequired;
      if (state.restUntil != null) {
        final diff = state.restUntil!.difference(now).inSeconds;
        if (diff <= 0) {
          restRem = 0;
          restReq = false;
          fetchStatus();
        } else {
          restRem = diff;
        }
      }

      if (state.isOnline && state.paidJourneyActive) {
        final nextSession = state.currentSessionSeconds + 1;
        final nextTotal = state.totalDriveSeconds + 1;
        final rem3h = (state.remainingTo3hSeconds - 1).clamp(0, 10800);
        final rem6h = state.remainingTo6hSeconds != null
            ? (state.remainingTo6hSeconds! - 1).clamp(0, 21600)
            : null;
        final rem12h = (state.remainingTo12hSeconds - 1).clamp(0, 43200);

        state = state.copyWith(
          currentSessionSeconds: nextSession,
          totalDriveSeconds: nextTotal,
          remainingTo3hSeconds: rem3h,
          remainingTo6hSeconds: rem6h,
          clearRemainingTo6h: rem6h == null,
          remainingTo12hSeconds: rem12h,
          breakRemainingSeconds: breakRem,
          breakRequired: breakReq,
          restRemainingSeconds: restRem,
          restRequired: restReq,
        );
      } else {
        state = state.copyWith(
          breakRemainingSeconds: breakRem,
          breakRequired: breakReq,
          restRemainingSeconds: restRem,
          restRequired: restReq,
        );
      }
    });
  }

  void clearAlert() {
    state = state.copyWith(clearAlert: true);
  }

  static String formatCountdown(int totalSeconds) {
    final s = totalSeconds.clamp(0, 999999);
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    final sec = s % 60;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}h ${m.toString().padLeft(2, '0')}m ${sec.toString().padLeft(2, '0')}s';
    }
    return '${m.toString().padLeft(2, '0')}m ${sec.toString().padLeft(2, '0')}s';
  }

  static String formatResumeDateTime(DateTime dateTime) {
    return DateFormat('d MMMM yyyy, HH:mm').format(dateTime.toLocal());
  }

  @override
  void dispose() {
    _socketSub?.cancel();
    _ticker?.cancel();
    super.dispose();
  }
}
