import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/food_grocery_remote_datasource.dart';
import '../../../partner_services/domain/models/partner_service_type.dart';

class CashCollectionState {
  const CashCollectionState({
    required this.serviceType,
    this.isConfirming = false,
    this.isCollected = false,
    this.errorMessage,
  });

  final PartnerServiceType serviceType;
  final bool isConfirming;
  final bool isCollected;
  final String? errorMessage;

  bool get canConfirm {
    return !isConfirming && !isCollected;
  }

  CashCollectionState copyWith({
    bool? isConfirming,
    bool? isCollected,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CashCollectionState(
      serviceType: serviceType,
      isConfirming: isConfirming ?? this.isConfirming,
      isCollected: isCollected ?? this.isCollected,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class CashCollectionNotifier extends StateNotifier<CashCollectionState> {
  final Ref _ref;

  CashCollectionNotifier(
    PartnerServiceType serviceType,
    this._ref,
  ) : super(
          CashCollectionState(
            serviceType: serviceType,
          ),
        );

  Future<bool> confirmCashCollected({
    required String deliveryId,
    required double amount,
  }) async {
    if (!state.canConfirm) {
      return state.isCollected;
    }

    if (deliveryId.trim().isEmpty || amount <= 0) {
      state = state.copyWith(
        isConfirming: false,
        errorMessage: 'The cash collection details are not valid.',
      );
      return false;
    }

    state = state.copyWith(
      isConfirming: true,
      clearError: true,
    );

    try {
      final ds = _ref.read(foodGroceryDriverDatasourceProvider);
      await ds.collectCash(deliveryId, amount);

      state = state.copyWith(
        isConfirming: false,
        isCollected: true,
        clearError: true,
      );
      return true;
    } catch (e) {
      String message = 'Unable to record cash collection. Please try again.';
      if (e is DioException) {
        final data = e.response?.data;
        if (data is Map && data['message'] != null) {
          message = data['message'].toString();
        }
      }
      state = state.copyWith(
        isConfirming: false,
        errorMessage: message,
      );
      return false;
    }
  }

  void setError(String message) {
    if (state.isCollected) {
      return;
    }

    state = state.copyWith(
      isConfirming: false,
      errorMessage: message,
    );
  }

  void reset() {
    state = CashCollectionState(
      serviceType: state.serviceType,
    );
  }
}

final cashCollectionProvider = StateNotifierProvider.family<
    CashCollectionNotifier, CashCollectionState, PartnerServiceType>(
  (ref, serviceType) {
    assert(
      serviceType == PartnerServiceType.foodDelivery ||
          serviceType == PartnerServiceType.groceryDelivery,
      'Cash collection supports only Food or Grocery deliveries.',
    );

    return CashCollectionNotifier(
      serviceType,
      ref,
    );
  },
);
