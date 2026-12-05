import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/socket_service.dart';
import '../../data/datasources/food_grocery_remote_datasource.dart';
import '../../../partner_services/domain/models/partner_service_type.dart';
import '../../../partner_services/presentation/providers/partner_availability_provider.dart';
import '../../domain/models/active_delivery_summary.dart';
import '../../domain/models/delivery_payment_method.dart';
import '../../domain/models/incoming_delivery_request.dart';
import 'food_grocery_delivery_home_provider.dart';
import '../../domain/models/delivery_job.dart';
import 'food_grocery_delivery_session_provider.dart';

enum DeliveryRequestOutcome {
  pending,
  accepted,
  declined,
  expired,
  unavailable,
}

class IncomingDeliveryRequestState {
  const IncomingDeliveryRequestState({
    this.request,
    this.secondsRemaining = 0,
    this.isResponding = false,
    this.outcome = DeliveryRequestOutcome.pending,
    this.errorMessage,
  });

  final IncomingDeliveryRequest? request;
  final int secondsRemaining;
  final bool isResponding;
  final DeliveryRequestOutcome outcome;
  final String? errorMessage;

  bool get isAvailable {
    return request != null &&
        secondsRemaining > 0 &&
        outcome == DeliveryRequestOutcome.pending;
  }

  double get countdownProgress {
    const totalSeconds = 45;

    if (secondsRemaining <= 0) {
      return 0;
    }

    return (secondsRemaining / totalSeconds).clamp(
      0.0,
      1.0,
    );
  }

  IncomingDeliveryRequestState copyWith({
    IncomingDeliveryRequest? request,
    bool clearRequest = false,
    int? secondsRemaining,
    bool? isResponding,
    DeliveryRequestOutcome? outcome,
    String? errorMessage,
    bool clearError = false,
  }) {
    return IncomingDeliveryRequestState(
      request: clearRequest ? null : request ?? this.request,
      secondsRemaining: secondsRemaining ?? this.secondsRemaining,
      isResponding: isResponding ?? this.isResponding,
      outcome: outcome ?? this.outcome,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class IncomingDeliveryRequestNotifier
    extends StateNotifier<IncomingDeliveryRequestState> {
  final Ref _ref;

  IncomingDeliveryRequestNotifier({
    required this.serviceType,
    required this.onAccepted,
    required this.canAcceptRequest,
    required this.beginActiveWork,
    required Ref ref,
  })  : _ref = ref,
        super(const IncomingDeliveryRequestState()) {
    _socketSub = _ref.read(socketServiceProvider).onFoodGroceryRequest.listen((data) {
      final rawType =
          (data['serviceType'] ?? data['businessType'] ?? '').toString().toUpperCase();
      final incomingType =
          rawType.contains('GROCERY') || rawType.contains('STORE')
              ? PartnerServiceType.groceryDelivery
              : PartnerServiceType.foodDelivery;
      final canReceive = _ref
          .read(partnerAvailabilityProvider)
          .canReceiveRequestsFor(incomingType);
      if (canReceive) {
        handleIncomingSocketOffer(data);
      }
    });

    if (canAcceptRequest()) {
      loadInitialOffer();
    } else {
      state = const IncomingDeliveryRequestState(
        outcome: DeliveryRequestOutcome.unavailable,
        errorMessage:
            'Go online for this service and complete any active job before receiving another request.',
      );
    }
  }

  final PartnerServiceType serviceType;
  final ValueChanged<DeliveryJob> onAccepted;
  final bool Function() canAcceptRequest;
  final bool Function(String workId, PartnerServiceType jobServiceType)
      beginActiveWork;

  Timer? _countdownTimer;
  StreamSubscription? _socketSub;

  Future<void> loadInitialOffer() async {
    try {
      final ds = _ref.read(foodGroceryDriverDatasourceProvider);
      final offers = await ds.getDriverOffers();
      if (offers.isNotEmpty && canAcceptRequest()) {
        final matching = offers.firstWhere(
          (o) {
            final isG = o['serviceType']?.toString().contains('GROCERY') == true;
            return isG == (serviceType == PartnerServiceType.groceryDelivery);
          },
          orElse: () => offers.first,
        );
        handleIncomingSocketOffer(matching);
      }
    } catch (_) {}
  }

  void handleIncomingSocketOffer(Map<String, dynamic> data) {
    _countdownTimer?.cancel();
    final req = IncomingDeliveryRequest(
      requestId: data['requestId']?.toString() ??
          data['id']?.toString() ??
          'REQ-${DateTime.now().millisecondsSinceEpoch}',
      deliveryId:
          data['id']?.toString() ?? data['deliveryId']?.toString() ?? '',
      orderId: data['formattedBookingId']?.toString() ??
          data['orderReference']?.toString() ??
          data['orderId']?.toString() ??
          '',
      serviceType:
          data['serviceType']?.toString().contains('GROCERY') == true
              ? PartnerServiceType.groceryDelivery
              : PartnerServiceType.foodDelivery,
      businessName: data['businessName']?.toString() ??
          data['business']?['name']?.toString() ??
          'Gozolt Partner',
      pickupArea: data['pickupArea']?.toString() ??
          data['pickupAddress']?.toString() ??
          'Pickup location',
      customerDropArea: data['customerDropArea']?.toString() ??
          data['deliveryAddress']?.toString() ??
          'Customer dropoff',
      distanceToPickupKm:
          (data['distanceToPickupKm'] as num?)?.toDouble() ?? 1.5,
      estimatedDeliveryDistanceKm:
          (data['estimatedDeliveryDistanceKm'] as num?)?.toDouble() ?? 3.5,
      estimatedMinutes: (data['estimatedMinutes'] as num?)?.toInt() ?? 25,
      estimatedEarning: (data['driverEarnings'] as num?)?.toDouble() ??
          (data['estimatedEarning'] as num?)?.toDouble() ??
          5.50,
      paymentMethod:
          data['paymentMethod']?.toString().toUpperCase() == 'CASH'
              ? DeliveryPaymentMethod.cash
              : DeliveryPaymentMethod.card,
      packageCount: (data['itemsCount'] as num?)?.toInt() ??
          (data['packageCount'] as num?)?.toInt() ??
          1,
      cashAmountToCollect: (data['totalAmount'] as num?)?.toDouble() ??
          (data['cashAmountToCollect'] as num?)?.toDouble() ??
          0,
    );
    state = IncomingDeliveryRequestState(
      request: req,
      secondsRemaining: 45,
    );
    _startCountdown();
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (state.outcome != DeliveryRequestOutcome.pending) {
          timer.cancel();
          return;
        }

        if (state.secondsRemaining <= 1) {
          timer.cancel();

          state = state.copyWith(
            secondsRemaining: 0,
            isResponding: false,
            outcome: DeliveryRequestOutcome.expired,
            errorMessage: 'This delivery request has expired.',
          );
          return;
        }

        state = state.copyWith(
          secondsRemaining: state.secondsRemaining - 1,
        );
      },
    );
  }

  Future<bool> acceptRequest() async {
    final request = state.request;

    if (!canAcceptRequest()) {
      state = state.copyWith(
        isResponding: false,
        outcome: DeliveryRequestOutcome.unavailable,
        errorMessage:
            'You must be online and have no other active job to accept this request.',
      );
      return false;
    }

    if (request == null || !state.isAvailable) {
      state = state.copyWith(
        isResponding: false,
        errorMessage: 'This delivery is no longer available.',
      );
      return false;
    }

    state = state.copyWith(
      isResponding: true,
      clearError: true,
    );

    try {
      final ds = _ref.read(foodGroceryDriverDatasourceProvider);
      final acceptedData = await ds.acceptJob(request.deliveryId);

      _countdownTimer?.cancel();
      DeliveryJob deliveryJob;
      if (acceptedData.isNotEmpty) {
        deliveryJob = DeliveryJob.fromMap(acceptedData);
      } else {
        final details = await ds.getJobDetails(request.deliveryId);
        deliveryJob = DeliveryJob.fromMap(details);
      }

      final workStarted = beginActiveWork(
        deliveryJob.deliveryId,
        deliveryJob.serviceType,
      );

      if (!workStarted) {
        state = state.copyWith(
          isResponding: false,
          outcome: DeliveryRequestOutcome.unavailable,
          errorMessage:
              'Another active job is already in progress. Complete it before accepting this delivery.',
        );
        return false;
      }

      _ref.read(socketServiceProvider).joinFoodGroceryOrder(
            deliveryJob.deliveryId,
          );

      onAccepted(deliveryJob);

      state = state.copyWith(
        secondsRemaining: 0,
        isResponding: false,
        outcome: DeliveryRequestOutcome.accepted,
        clearError: true,
      );

      return true;
    } catch (_) {
      state = state.copyWith(
        isResponding: false,
        errorMessage: 'Unable to accept this delivery. Please try again.',
      );
      return false;
    }
  }

  void declineRequest() {
    if (state.isResponding || state.outcome != DeliveryRequestOutcome.pending) {
      return;
    }

    _countdownTimer?.cancel();

    final deliveryId = state.request?.deliveryId;
    if (deliveryId != null && deliveryId.isNotEmpty) {
      try {
        _ref.read(foodGroceryDriverDatasourceProvider).declineJob(deliveryId);
      } catch (_) {}
    }

    state = state.copyWith(
      secondsRemaining: 0,
      outcome: DeliveryRequestOutcome.declined,
      clearError: true,
    );
  }

  void markRequestUnavailable() {
    _countdownTimer?.cancel();

    state = state.copyWith(
      secondsRemaining: 0,
      isResponding: false,
      outcome: DeliveryRequestOutcome.unavailable,
      errorMessage: 'This delivery is no longer available.',
    );
  }

  @override
  void dispose() {
    _socketSub?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }
}

final incomingDeliveryRequestProvider = StateNotifierProvider.autoDispose
    .family<IncomingDeliveryRequestNotifier, IncomingDeliveryRequestState,
        PartnerServiceType>(
  (ref, serviceType) {
    return IncomingDeliveryRequestNotifier(
      serviceType: serviceType,
      ref: ref,
      canAcceptRequest: () {
        final availability = ref.read(partnerAvailabilityProvider);
        return availability.canReceiveRequestsFor(
              PartnerServiceType.foodDelivery,
            ) ||
            availability.canReceiveRequestsFor(
              PartnerServiceType.groceryDelivery,
            );
      },
      beginActiveWork: (workId, jobServiceType) {
        return ref
            .read(
              partnerAvailabilityProvider.notifier,
            )
            .beginActiveWork(
              service: jobServiceType,
              workId: workId,
            );
      },
      onAccepted: (deliveryJob) {
        ref
            .read(
              foodGroceryDeliverySessionProvider(
                deliveryJob.serviceType,
              ).notifier,
            )
            .setActiveJob(deliveryJob);
        ref
            .read(
              foodGroceryDeliveryHomeProvider(
                deliveryJob.serviceType,
              ).notifier,
            )
            .setActiveDelivery(
              ActiveDeliverySummary(
                deliveryId: deliveryJob.deliveryId,
                orderId: deliveryJob.orderId,
                serviceType: deliveryJob.serviceType,
                businessName: deliveryJob.businessName,
                stage: deliveryJob.stage,
              ),
            );
      },
    );
  },
);
