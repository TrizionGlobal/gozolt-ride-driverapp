import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/socket_service.dart';
import '../../data/datasources/food_grocery_remote_datasource.dart';
import '../../../partner_services/domain/models/partner_service_type.dart';
import '../../domain/models/active_delivery_summary.dart';
import '../../domain/models/delivery_today_summary.dart';
import '../../domain/models/delivery_job_stage.dart';
import 'incoming_delivery_request_provider.dart';

class FoodGroceryDeliveryHomeState {
  const FoodGroceryDeliveryHomeState({
    required this.serviceType,
    this.isOnline = false,
    this.isUpdatingAvailability = false,
    this.activeDelivery,
    this.todaySummary = DeliveryTodaySummary.empty,
    this.pendingIncomingOffer,
    this.errorMessage,
  });

  final PartnerServiceType serviceType;
  final bool isOnline;
  final bool isUpdatingAvailability;
  final ActiveDeliverySummary? activeDelivery;
  final DeliveryTodaySummary todaySummary;
  final Map<String, dynamic>? pendingIncomingOffer;
  final String? errorMessage;

  bool get hasActiveDelivery {
    return activeDelivery != null && !activeDelivery!.stage.isTerminal;
  }

  FoodGroceryDeliveryHomeState copyWith({
    bool? isOnline,
    bool? isUpdatingAvailability,
    ActiveDeliverySummary? activeDelivery,
    bool clearActiveDelivery = false,
    DeliveryTodaySummary? todaySummary,
    Map<String, dynamic>? pendingIncomingOffer,
    bool clearPendingIncomingOffer = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return FoodGroceryDeliveryHomeState(
      serviceType: serviceType,
      isOnline: isOnline ?? this.isOnline,
      isUpdatingAvailability:
          isUpdatingAvailability ?? this.isUpdatingAvailability,
      activeDelivery:
          clearActiveDelivery ? null : activeDelivery ?? this.activeDelivery,
      todaySummary: todaySummary ?? this.todaySummary,
      pendingIncomingOffer: clearPendingIncomingOffer
          ? null
          : pendingIncomingOffer ?? this.pendingIncomingOffer,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class FoodGroceryDeliveryHomeNotifier
    extends StateNotifier<FoodGroceryDeliveryHomeState> {
  final Ref _ref;
  StreamSubscription? _socketSub;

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
  }

  void _listenToSocketOffers() {
    _socketSub = _ref.read(socketServiceProvider).onFoodGroceryRequest.listen((data) {
      final isGrocery = data['serviceType']?.toString().contains('GROCERY') == true;
      final matchesThisService = isGrocery == (state.serviceType == PartnerServiceType.groceryDelivery);
      if (matchesThisService && state.isOnline && !state.hasActiveDelivery) {
        state = state.copyWith(pendingIncomingOffer: data);
        _ref
            .read(incomingDeliveryRequestProvider(state.serviceType).notifier)
            .handleIncomingSocketOffer(data);
      }
    });
  }

  void clearPendingIncomingOffer() {
    state = state.copyWith(clearPendingIncomingOffer: true);
  }

  final Set<String> _recordedCompletedDeliveryIds = <String>{};

  Future<void> loadSummary() async {
    try {
      final ds = _ref.read(foodGroceryDriverDatasourceProvider);
      final serviceTypeStr = state.serviceType == PartnerServiceType.foodDelivery
          ? 'FOOD_DELIVERY'
          : 'GROCERY_DELIVERY';
      final data = await ds.getDriverSummary(serviceTypeStr);
      final today = data['todaySummary'] as Map<String, dynamic>? ?? data;
      state = state.copyWith(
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
    } catch (_) {}
  }

  Future<void> setOnline(bool value) async {
    if (state.isUpdatingAvailability || state.isOnline == value) {
      return;
    }

    state = state.copyWith(
      isUpdatingAvailability: true,
      clearError: true,
    );

    try {
      final ds = _ref.read(foodGroceryDriverDatasourceProvider);
      final serviceTypeStr = state.serviceType == PartnerServiceType.foodDelivery
          ? 'FOOD_DELIVERY'
          : 'GROCERY_DELIVERY';
      await ds.updatePartnerAvailability(
        serviceType: serviceTypeStr,
        isOnline: value,
      );
      _ref.read(socketServiceProvider).setFoodGroceryOnline(value);

      state = state.copyWith(
        isOnline: value,
        isUpdatingAvailability: false,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        isUpdatingAvailability: false,
        errorMessage: 'Unable to update availability. Please try again.',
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
    _socketSub?.cancel();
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
