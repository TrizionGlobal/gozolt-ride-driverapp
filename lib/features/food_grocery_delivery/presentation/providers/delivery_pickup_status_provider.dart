import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/socket_service.dart';
import '../../data/datasources/food_grocery_remote_datasource.dart';
import 'food_grocery_delivery_session_provider.dart';
import 'food_grocery_delivery_home_provider.dart';
import '../../../partner_services/domain/models/partner_service_type.dart';
import '../../../partner_services/presentation/providers/partner_availability_provider.dart';
import '../../domain/models/delivery_job_stage.dart';
import '../../domain/models/delivery_pickup_status.dart';

class DeliveryPickupStatusState {
  const DeliveryPickupStatusState({
    required this.serviceType,
    required this.status,
    this.pickupPin,
    this.isRefreshing = false,
    this.errorMessage,
  });

  final PartnerServiceType serviceType;
  final DeliveryPickupStatus status;
  final String? pickupPin;
  final bool isRefreshing;
  final String? errorMessage;

  bool get isFoodDelivery {
    return serviceType == PartnerServiceType.foodDelivery;
  }

  bool get isGroceryDelivery {
    return serviceType == PartnerServiceType.groceryDelivery;
  }

  bool get isReadyForPickup {
    return status.isReadyForPickup;
  }

  String get statusLabel {
    return status.label(
      isFoodDelivery: isFoodDelivery,
    );
  }

  String get statusDescription {
    return status.description(
      isFoodDelivery: isFoodDelivery,
    );
  }

  DeliveryPickupStatusState copyWith({
    DeliveryPickupStatus? status,
    String? pickupPin,
    bool? isRefreshing,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DeliveryPickupStatusState(
      serviceType: serviceType,
      status: status ?? this.status,
      pickupPin: pickupPin ?? this.pickupPin,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class DeliveryPickupStatusNotifier
    extends StateNotifier<DeliveryPickupStatusState> {
  final Ref _ref;
  StreamSubscription? _socketSub;
  StreamSubscription? _orderStatusSub;

  DeliveryPickupStatusNotifier(
    PartnerServiceType serviceType,
    this._ref,
  ) : super(
          DeliveryPickupStatusState(
            serviceType: serviceType,
            status: serviceType == PartnerServiceType.foodDelivery
                ? DeliveryPickupStatus.preparing
                : DeliveryPickupStatus.pickingItems,
          ),
        ) {
    _socketSub = _ref.read(socketServiceProvider).onFoodGroceryPickupStatus.listen((data) {
      final activeJob = _ref.read(foodGroceryDeliverySessionProvider(state.serviceType)).activeJob;
      final eventOrderId = data['orderId']?.toString();
      if (activeJob != null && eventOrderId != null && eventOrderId != activeJob.deliveryId) {
        return;
      }
      final statusStr = data['pickupStatus']?.toString() ?? data['status']?.toString();
      if (statusStr != null) {
        _mapAndSetStatus(statusStr);
      }
    });
    _orderStatusSub = _ref.read(socketServiceProvider).onFoodGroceryOrderStatus.listen((data) {
      final activeJob = _ref.read(foodGroceryDeliverySessionProvider(state.serviceType)).activeJob;
      final eventOrderId = data['orderId']?.toString();
      if (activeJob != null && eventOrderId != null && eventOrderId != activeJob.deliveryId) {
        return;
      }
      final statusStr = data['status']?.toString() ?? data['pickupStatus']?.toString();
      if (statusStr != null) {
        _mapAndSetStatus(statusStr);
      }
    });
  }

  void _mapAndSetStatus(String statusStr) {
    switch (statusStr.toUpperCase()) {
      case 'PREPARING':
        updateStatusFromApi(DeliveryPickupStatus.preparing);
        break;
      case 'PICKING_ITEMS':
        updateStatusFromApi(DeliveryPickupStatus.pickingItems);
        break;
      case 'PACKING':
        updateStatusFromApi(DeliveryPickupStatus.packing);
        break;
      case 'READY_FOR_PICKUP':
        updateStatusFromApi(DeliveryPickupStatus.readyForPickup);
        break;
      case 'PICKED_UP':
        updateStatusFromApi(DeliveryPickupStatus.readyForPickup);
        _ref
            .read(foodGroceryDeliverySessionProvider(state.serviceType).notifier)
            .updateStage(DeliveryJobStage.pickedUp);
        _ref
            .read(foodGroceryDeliveryHomeProvider(state.serviceType).notifier)
            .updateActiveDeliveryStage(DeliveryJobStage.pickedUp);
        break;
      case 'ON_THE_WAY':
        _ref
            .read(foodGroceryDeliverySessionProvider(state.serviceType).notifier)
            .updateStage(DeliveryJobStage.navigatingToCustomer);
        _ref
            .read(foodGroceryDeliveryHomeProvider(state.serviceType).notifier)
            .updateActiveDeliveryStage(DeliveryJobStage.navigatingToCustomer);
        break;
      case 'CANCELLED':
        final activeJob = _ref.read(foodGroceryDeliverySessionProvider(state.serviceType)).activeJob;
        if (activeJob != null) {
          _ref.read(partnerAvailabilityProvider.notifier).completeActiveWork(
                service: state.serviceType,
                workId: activeJob.deliveryId,
              );
        }
        _ref.read(foodGroceryDeliverySessionProvider(state.serviceType).notifier).clearActiveJob();
        _ref.read(foodGroceryDeliveryHomeProvider(state.serviceType).notifier).clearActiveDelivery();
        setError('This order was cancelled.');
        break;
    }
  }

  Future<void> refreshStatus() async {
    if (state.isRefreshing) {
      return;
    }

    state = state.copyWith(
      isRefreshing: true,
      clearError: true,
    );

    try {
      final activeJob = _ref.read(foodGroceryDeliverySessionProvider(state.serviceType)).activeJob;
      final jobId = activeJob?.deliveryId ?? '';
      if (jobId.isNotEmpty) {
        final ds = _ref.read(foodGroceryDriverDatasourceProvider);
        final res = await ds.getPickupStatus(jobId);
        final statusStr = res['pickupStatus']?.toString() ?? res['status']?.toString();
        final pin = res['pickupPin']?.toString() ?? res['demoPickupPin']?.toString();
        if (pin != null && pin.isNotEmpty) {
          state = state.copyWith(pickupPin: pin);
        }
        if (statusStr != null) {
          _mapAndSetStatus(statusStr);
          state = state.copyWith(isRefreshing: false);
          return;
        }
      }
    } catch (_) {}

    state = state.copyWith(
      status: _nextTemporaryStatus(),
      isRefreshing: false,
      clearError: true,
    );
  }

  /// Called later by the API or WebSocket integration when the supplier
  /// preparation status changes
  void updateStatusFromApi(
    DeliveryPickupStatus status,
  ) {
    state = state.copyWith(
      status: status,
      isRefreshing: false,
      clearError: true,
    );
  }

  void setError(String message) {
    state = state.copyWith(
      isRefreshing: false,
      errorMessage: message,
    );
  }

  @override
  void dispose() {
    _socketSub?.cancel();
    _orderStatusSub?.cancel();
    super.dispose();
  }

  void reset() {
    state = DeliveryPickupStatusState(
      serviceType: state.serviceType,
      status: state.isFoodDelivery
          ? DeliveryPickupStatus.preparing
          : DeliveryPickupStatus.pickingItems,
    );
  }

  DeliveryPickupStatus _nextTemporaryStatus() {
    if (state.isFoodDelivery) {
      switch (state.status) {
        case DeliveryPickupStatus.preparing:
          return DeliveryPickupStatus.packing;

        case DeliveryPickupStatus.pickingItems:
          return DeliveryPickupStatus.packing;

        case DeliveryPickupStatus.packing:
          return DeliveryPickupStatus.readyForPickup;

        case DeliveryPickupStatus.readyForPickup:
          return DeliveryPickupStatus.readyForPickup;
      }
    }

    switch (state.status) {
      case DeliveryPickupStatus.preparing:
        return DeliveryPickupStatus.pickingItems;

      case DeliveryPickupStatus.pickingItems:
        return DeliveryPickupStatus.packing;

      case DeliveryPickupStatus.packing:
        return DeliveryPickupStatus.readyForPickup;

      case DeliveryPickupStatus.readyForPickup:
        return DeliveryPickupStatus.readyForPickup;
    }
  }
}

final deliveryPickupStatusProvider = StateNotifierProvider.family<
    DeliveryPickupStatusNotifier,
    DeliveryPickupStatusState,
    PartnerServiceType>(
  (ref, serviceType) {
    assert(
      serviceType == PartnerServiceType.foodDelivery ||
          serviceType == PartnerServiceType.groceryDelivery,
      'Pickup status supports only Food or Grocery delivery services.',
    );

    return DeliveryPickupStatusNotifier(
      serviceType,
      ref,
    );
  },
);
