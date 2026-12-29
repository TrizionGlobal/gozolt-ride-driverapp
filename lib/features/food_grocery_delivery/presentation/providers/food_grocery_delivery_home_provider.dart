import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/socket_service.dart';
import '../../../../core/providers/storage_provider.dart';
import '../../../driver/presentation/providers/location_provider.dart';
import '../../../driver/presentation/providers/driver_compliance_provider.dart';
import '../../data/datasources/food_grocery_remote_datasource.dart';
import '../../../partner_services/domain/models/partner_service_type.dart';
import '../../../partner_services/presentation/providers/partner_availability_provider.dart';
import '../../domain/models/active_delivery_summary.dart';
import '../../domain/models/delivery_job.dart';
import '../../domain/models/delivery_today_summary.dart';
import '../../domain/models/delivery_job_stage.dart';
import 'food_grocery_delivery_session_provider.dart';
import 'incoming_delivery_request_provider.dart';

class FoodGroceryDeliveryHomeState {
  const FoodGroceryDeliveryHomeState({
    required this.serviceType,
    this.isOnline = false,
    this.isSelfiePending = false,
    this.isUpdatingAvailability = false,
    this.selectedOrderServices = const {
      PartnerServiceType.foodDelivery,
      PartnerServiceType.groceryDelivery,
    },
    this.activeDelivery,
    this.todaySummary = DeliveryTodaySummary.empty,
    this.pendingIncomingOffer,
    this.shouldAutoResumeDelivery = false,
    this.errorMessage,
  });

  final PartnerServiceType serviceType;
  final bool isOnline;
  final bool isSelfiePending;
  final bool isUpdatingAvailability;
  final Set<PartnerServiceType> selectedOrderServices;
  final ActiveDeliverySummary? activeDelivery;
  final DeliveryTodaySummary todaySummary;
  final Map<String, dynamic>? pendingIncomingOffer;
  final bool shouldAutoResumeDelivery;
  final String? errorMessage;

  bool get hasActiveDelivery {
    return activeDelivery != null && !activeDelivery!.stage.isTerminal;
  }

  List<String> get selectedServiceApiStrings => selectedOrderServices
      .map(
        (s) => s == PartnerServiceType.groceryDelivery
            ? 'GROCERY_DELIVERY'
            : 'FOOD_DELIVERY',
      )
      .toList();

  FoodGroceryDeliveryHomeState copyWith({
    bool? isOnline,
    bool? isSelfiePending,
    bool? isUpdatingAvailability,
    Set<PartnerServiceType>? selectedOrderServices,
    ActiveDeliverySummary? activeDelivery,
    bool clearActiveDelivery = false,
    DeliveryTodaySummary? todaySummary,
    Map<String, dynamic>? pendingIncomingOffer,
    bool clearPendingIncomingOffer = false,
    bool? shouldAutoResumeDelivery,
    String? errorMessage,
    bool clearError = false,
  }) {
    return FoodGroceryDeliveryHomeState(
      serviceType: serviceType,
      isOnline: isOnline ?? this.isOnline,
      isSelfiePending: isSelfiePending ?? this.isSelfiePending,
      isUpdatingAvailability:
          isUpdatingAvailability ?? this.isUpdatingAvailability,
      selectedOrderServices:
          selectedOrderServices ?? this.selectedOrderServices,
      activeDelivery:
          clearActiveDelivery ? null : activeDelivery ?? this.activeDelivery,
      todaySummary: todaySummary ?? this.todaySummary,
      pendingIncomingOffer: clearPendingIncomingOffer
          ? null
          : pendingIncomingOffer ?? this.pendingIncomingOffer,
      shouldAutoResumeDelivery:
          shouldAutoResumeDelivery ?? this.shouldAutoResumeDelivery,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class FoodGroceryDeliveryHomeNotifier
    extends StateNotifier<FoodGroceryDeliveryHomeState> {
  final Ref _ref;
  StreamSubscription? _socketSub;
  StreamSubscription? _cancelSub;
  StreamSubscription? _statusSub;
  StreamSubscription? _complianceSub;
  Timer? _syncTimer;

  FoodGroceryDeliveryHomeNotifier(
    PartnerServiceType serviceType,
    this._ref,
  ) : super(
          FoodGroceryDeliveryHomeState(
            serviceType: serviceType,
            todaySummary: const DeliveryTodaySummary(
              completedDeliveries: 0,
              deliveryEarnings: 0,
              pendingEarnings: 0,
              cashCollected: 0,
            ),
          ),
        ) {
    loadSummary();
    _listenToSocketOffers();
    _syncTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (!state.isOnline) {
        loadSummary();
      }
    });
  }

  void _listenToSocketOffers() {
    final socket = _ref.read(socketServiceProvider);
    _socketSub = socket.onFoodGroceryRequest.listen((data) {
      final isGrocery = data['serviceType']?.toString().contains('GROCERY') == true;
      final incomingType = isGrocery
          ? PartnerServiceType.groceryDelivery
          : PartnerServiceType.foodDelivery;
      final matchesSelected = state.selectedOrderServices.contains(incomingType);
      if (matchesSelected && state.isOnline && !state.hasActiveDelivery) {
        state = state.copyWith(pendingIncomingOffer: data);
        _ref
            .read(incomingDeliveryRequestProvider(state.serviceType).notifier)
            .handleIncomingSocketOffer(data);
      }
    });

    _cancelSub = socket.onFoodGroceryRequestCancelled.listen((data) {
      _handleRemoteCancellation(data);
    });

    _statusSub = socket.onFoodGroceryOrderStatus.listen((data) {
      if (data['status']?.toString().toUpperCase() == 'CANCELLED') {
        _handleRemoteCancellation(data);
      }
    });

    _complianceSub = socket.onComplianceEvent.listen((data) {
      if (data['event'] == 'driver:compliance:offline') {
        socket.setFoodGroceryOnline(false);
        _ref.read(locationUpdateProvider).stopTracking();
        state = state.copyWith(isOnline: false);
        _syncPartnerAvailability(false, state.selectedOrderServices);
      }
    });
  }

  void _handleRemoteCancellation(Map<String, dynamic> data) {
    final cancelledOrderId = data['orderId']?.toString();
    if (cancelledOrderId == null || cancelledOrderId.isEmpty) return;

    final activeId = state.activeDelivery?.deliveryId;
    final sessionJob =
        _ref.read(foodGroceryDeliverySessionProvider(state.serviceType)).activeJob;
    final matchesActive =
        activeId == cancelledOrderId || sessionJob?.deliveryId == cancelledOrderId;

    if (!matchesActive) return;

    final reason = data['reason']?.toString() ??
        data['cancellationReason']?.toString() ??
        'Order cancelled by store';
    final businessName = data['businessName']?.toString() ?? 'Store';

    _ref
        .read(foodGroceryDeliverySessionProvider(state.serviceType).notifier)
        .clearActiveJob();

    state = state.copyWith(
      clearActiveDelivery: true,
      clearPendingIncomingOffer: true,
      errorMessage: '$businessName cancelled the order: $reason',
    );

    if (state.isOnline) {
      _ref
          .read(incomingDeliveryRequestProvider(state.serviceType).notifier)
          .loadInitialOffer();
    }
  }

  void clearPendingIncomingOffer() {
    state = state.copyWith(clearPendingIncomingOffer: true);
  }

  void clearAutoResumeDelivery() {
    state = state.copyWith(shouldAutoResumeDelivery: false);
  }

  final Set<String> _recordedCompletedDeliveryIds = <String>{};

  Future<void> loadSummary() async {
    _ref.read(driverComplianceProvider.notifier).fetchStatus();
    try {
      final ds = _ref.read(foodGroceryDriverDatasourceProvider);
      // Fetch combined Food + Grocery summary & active job
      final data = await ds.getDriverSummary();
      final today = data['todaySummary'] as Map<String, dynamic>? ?? data;
      final onlineServicesRaw = (data['onlineServices'] as List<dynamic>?)
              ?.map((e) => e.toString().toUpperCase())
              .toList() ??
          const [];
      final backendOnline = (data['isOnline'] as bool?) ??
          onlineServicesRaw.any(
            (s) => s == 'FOOD_DELIVERY' || s == 'GROCERY_DELIVERY',
          );
      final becameOnline = backendOnline && !state.isOnline;

      Set<PartnerServiceType>? syncedSelection;
      final fgOnline = <PartnerServiceType>{
        if (onlineServicesRaw.contains('FOOD_DELIVERY'))
          PartnerServiceType.foodDelivery,
        if (onlineServicesRaw.contains('GROCERY_DELIVERY'))
          PartnerServiceType.groceryDelivery,
      };
      if (fgOnline.isNotEmpty) {
        syncedSelection = fgOnline;
      }

      final selfieStatus =
          data['selfieVerificationStatus']?.toString().toUpperCase();

      state = state.copyWith(
        isOnline: backendOnline,
        isSelfiePending: backendOnline
            ? false
            : (selfieStatus == 'PENDING' ? true : state.isSelfiePending),
        selectedOrderServices: syncedSelection,
        todaySummary: DeliveryTodaySummary(
          completedDeliveries:
              (today['completedDeliveries'] as num?)?.toInt() ?? 0,
          deliveryEarnings:
              (today['deliveryEarnings'] as num?)?.toDouble() ?? 0.0,
          pendingEarnings:
              (today['pendingEarnings'] as num?)?.toDouble() ?? 0.0,
          cashCollected:
              (today['cashCollected'] as num?)?.toDouble() ?? 0.0,
        ),
      );

      _syncPartnerAvailability(
        backendOnline,
        syncedSelection ?? state.selectedOrderServices,
      );

      final rawActiveJob = data['activeJob'];
      if (rawActiveJob is Map) {
        final job = DeliveryJob.fromMap(Map<String, dynamic>.from(rawActiveJob));
        if (!job.stage.isTerminal) {
          final hadNoLocalJob = state.activeDelivery == null &&
              _ref
                      .read(foodGroceryDeliverySessionProvider(job.serviceType))
                      .activeJob ==
                  null;
          _ref
              .read(foodGroceryDeliverySessionProvider(job.serviceType).notifier)
              .setActiveJob(job);
          _ref.read(partnerAvailabilityProvider.notifier).beginActiveWork(
                service: job.serviceType,
                workId: job.deliveryId,
              );
          _ref.read(socketServiceProvider).joinFoodGroceryOrder(job.deliveryId);
          state = state.copyWith(
            activeDelivery: ActiveDeliverySummary(
              deliveryId: job.deliveryId,
              orderId: job.orderId,
              serviceType: job.serviceType,
              businessName: job.businessName,
              stage: job.stage,
            ),
            shouldAutoResumeDelivery: hadNoLocalJob,
          );
        }
      }

      if (becameOnline) {
        final socketService = _ref.read(socketServiceProvider);
        socketService.setFoodGroceryOnline(true);
        if (!socketService.isConnected) {
          final token = await _ref.read(secureStorageProvider).getAccessToken();
          if (token != null) {
            socketService.connect(token);
          }
        }
        _ref.read(locationUpdateProvider).startTracking();
        if (!state.hasActiveDelivery) {
          _ref
              .read(incomingDeliveryRequestProvider(state.serviceType).notifier)
              .loadInitialOffer();
        }
      }
    } catch (_) {}
  }

  void setSelfiePending(bool pending) {
    state = state.copyWith(
      isSelfiePending: pending,
      clearError: pending,
    );
  }

  void _syncPartnerAvailability(
    bool isOnline,
    Set<PartnerServiceType> services,
  ) {
    _ref.read(partnerAvailabilityProvider.notifier).syncOnlineServices(
          isOnline: isOnline,
          onlineServices: services,
        );
  }

  Future<void> setOrderServices(Set<PartnerServiceType> services) async {
    if (services.isEmpty) return;
    state = state.copyWith(
      selectedOrderServices: services,
      clearError: true,
    );
    _syncPartnerAvailability(state.isOnline, services);
    try {
      final ds = _ref.read(foodGroceryDriverDatasourceProvider);
      final apiList = services
          .map(
            (s) => s == PartnerServiceType.groceryDelivery
                ? 'GROCERY_DELIVERY'
                : 'FOOD_DELIVERY',
          )
          .toList();
      await ds.savePreferredServices(apiList);
    } catch (_) {}
  }

  Future<void> toggleOrderService(PartnerServiceType service) async {
    final next = Set<PartnerServiceType>.from(state.selectedOrderServices);
    if (next.contains(service)) {
      if (next.length <= 1) {
        state = state.copyWith(
          errorMessage: 'Select at least one order type (Food or Grocery).',
        );
        return;
      }
      next.remove(service);
    } else {
      next.add(service);
    }

    state = state.copyWith(
      selectedOrderServices: next,
      clearError: true,
    );
    _syncPartnerAvailability(state.isOnline, next);

    try {
      final ds = _ref.read(foodGroceryDriverDatasourceProvider);
      final apiList = next
          .map(
            (s) => s == PartnerServiceType.groceryDelivery
                ? 'GROCERY_DELIVERY'
                : 'FOOD_DELIVERY',
          )
          .toList();
      await ds.savePreferredServices(apiList);
    } catch (_) {}
  }

  Future<void> setOnline(bool value) async {
    if (state.isUpdatingAvailability || state.isOnline == value) {
      return;
    }

    if (value) {
      final compliance = _ref.read(driverComplianceProvider);
      if (compliance.hasExpiredDocuments) {
        state = state.copyWith(
          errorMessage: compliance.expiredDocumentsMessage,
        );
        return;
      }
    }

    state = state.copyWith(
      isUpdatingAvailability: true,
      clearError: true,
    );

    try {
      final ds = _ref.read(foodGroceryDriverDatasourceProvider);
      await ds.updatePartnerAvailability(
        onlineServices: value ? state.selectedServiceApiStrings : const [],
      );
      final socketService = _ref.read(socketServiceProvider);
      socketService.setFoodGroceryOnline(value);
      if (value && !socketService.isConnected) {
        final token = await _ref.read(secureStorageProvider).getAccessToken();
        if (token != null) {
          socketService.connect(token);
        }
      }

      // Ensure live GPS location updates are sent to Redis for geo-radius order matching
      final locationUpdater = _ref.read(locationUpdateProvider);
      if (value) {
        locationUpdater.startTracking();
      } else {
        locationUpdater.stopTracking();
      }

      state = state.copyWith(
        isOnline: value,
        isUpdatingAvailability: false,
        clearError: true,
      );
      _syncPartnerAvailability(value, state.selectedOrderServices);

      if (value && !state.hasActiveDelivery) {
        _ref
            .read(incomingDeliveryRequestProvider(state.serviceType).notifier)
            .loadInitialOffer();
      }
      _ref.read(driverComplianceProvider.notifier).fetchStatus();
    } catch (e) {
      String msg = 'Unable to update availability. Please try again.';
      if (e is DioException) {
        final data = e.response?.data;
        if (data is Map && data['message'] != null) {
          msg = data['message'].toString();
        }
      }
      _ref.read(driverComplianceProvider.notifier).fetchStatus();
      state = state.copyWith(
        isUpdatingAvailability: false,
        errorMessage: msg,
      );
    }
  }

  Future<void> toggleAvailability() async {
    await setOnline(!state.isOnline);
  }

  void setActiveDelivery(
    ActiveDeliverySummary activeDelivery,
  ) {
    state = state.copyWith(
      activeDelivery: activeDelivery,
      clearError: true,
    );
  }

  void updateActiveDeliveryStage(
    DeliveryJobStage stage,
  ) {
    final activeDelivery = state.activeDelivery;

    if (activeDelivery == null) {
      return;
    }

    state = state.copyWith(
      activeDelivery: ActiveDeliverySummary(
        deliveryId: activeDelivery.deliveryId,
        orderId: activeDelivery.orderId,
        serviceType: activeDelivery.serviceType,
        businessName: activeDelivery.businessName,
        stage: stage,
      ),
      clearError: true,
    );
  }

  void recordCompletedDelivery({
    required String deliveryId,
    required double deliveryEarning,
    double cashCollected = 0,
  }) {
    final normalizedDeliveryId = deliveryId.trim();

    if (normalizedDeliveryId.isEmpty ||
        _recordedCompletedDeliveryIds.contains(normalizedDeliveryId)) {
      return;
    }

    _recordedCompletedDeliveryIds.add(normalizedDeliveryId);

    final currentSummary = state.todaySummary;

    state = state.copyWith(
      todaySummary: DeliveryTodaySummary(
        completedDeliveries: currentSummary.completedDeliveries + 1,
        deliveryEarnings: currentSummary.deliveryEarnings + deliveryEarning,
        pendingEarnings: currentSummary.pendingEarnings + deliveryEarning,
        cashCollected: currentSummary.cashCollected + cashCollected,
      ),
      clearError: true,
    );

    // TODO(FOOD_GROCERY_API):
    // Replace this local update with the completed-delivery response
    // and the latest server-provided daily summary.
  }

  void clearActiveDelivery() {
    state = state.copyWith(
      clearActiveDelivery: true,
      clearError: true,
    );
    if (state.isOnline) {
      loadSummary();
    }
  }

  void updateTodaySummary(
    DeliveryTodaySummary summary,
  ) {
    state = state.copyWith(
      todaySummary: summary,
      clearError: true,
    );
  }

  void setError(String message) {
    state = state.copyWith(
      isUpdatingAvailability: false,
      errorMessage: message,
    );
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    _socketSub?.cancel();
    _cancelSub?.cancel();
    _statusSub?.cancel();
    _complianceSub?.cancel();
    super.dispose();
  }
}

final foodGroceryDeliveryHomeProvider = StateNotifierProvider.family<
    FoodGroceryDeliveryHomeNotifier,
    FoodGroceryDeliveryHomeState,
    PartnerServiceType>(
  (ref, serviceType) {
    assert(
      serviceType == PartnerServiceType.foodDelivery ||
          serviceType == PartnerServiceType.groceryDelivery,
      'Delivery Home supports only Food or Grocery service types.',
    );

    return FoodGroceryDeliveryHomeNotifier(serviceType, ref);
  },
);
