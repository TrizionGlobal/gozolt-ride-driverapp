import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/food_grocery_remote_datasource.dart';
import '../../domain/models/delivery_payment_method.dart';
import '../../../partner_services/domain/models/partner_service_type.dart';
import '../../domain/models/delivery_history_record.dart';
import '../../domain/models/delivery_job.dart';

class DeliveryHistoryState {
  const DeliveryHistoryState({
    required this.serviceType,
    this.records = const <DeliveryHistoryRecord>[],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.page = 1,
    this.hasMore = true,
    this.errorMessage,
  });

  final PartnerServiceType serviceType;
  final List<DeliveryHistoryRecord> records;
  final bool isLoading;
  final bool isLoadingMore;
  final int page;
  final bool hasMore;
  final String? errorMessage;

  int get completedDeliveries {
    return records.length;
  }

  double get totalDeliveryEarnings {
    return records.fold<double>(
      0,
      (total, record) => total + record.deliveryEarning,
    );
  }

  double get totalCashCollected {
    return records.fold<double>(
      0,
      (total, record) => total + record.cashCollected,
    );
  }

  bool get isEmpty {
    return records.isEmpty;
  }

  DeliveryHistoryState copyWith({
    List<DeliveryHistoryRecord>? records,
    bool? isLoading,
    bool? isLoadingMore,
    int? page,
    bool? hasMore,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DeliveryHistoryState(
      serviceType: serviceType,
      records: records ?? this.records,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class DeliveryHistoryNotifier extends StateNotifier<DeliveryHistoryState> {
  final Ref _ref;

  DeliveryHistoryNotifier(
    PartnerServiceType serviceType,
    this._ref,
  ) : super(
          DeliveryHistoryState(
            serviceType: serviceType,
          ),
        ) {
    loadHistory();
  }

  static const int pageLimit = 30;

  List<DeliveryHistoryRecord> _parseRawHistory(
    List<Map<String, dynamic>> rawList,
  ) {
    return rawList.map((item) {
      final serviceTypeStr =
          item['serviceType']?.toString().toUpperCase() ?? '';
      final isFood = serviceTypeStr.contains('FOOD');
      final paymentStr =
          item['paymentMethod']?.toString().toUpperCase() ?? '';
      return DeliveryHistoryRecord(
        deliveryId: item['deliveryId']?.toString() ??
            item['id']?.toString() ??
            '',
        orderId: item['formattedBookingId']?.toString() ??
            item['orderReference']?.toString() ??
            item['orderId']?.toString() ??
            '',
        serviceType: isFood
            ? PartnerServiceType.foodDelivery
            : PartnerServiceType.groceryDelivery,
        businessName: item['businessName']?.toString() ??
            item['business']?['name']?.toString() ??
            'Gozolt Partner',
        customerName: item['customerName']?.toString() ??
            item['customer']?['name']?.toString() ??
            'Customer',
        paymentMethod: paymentStr == 'CASH'
            ? DeliveryPaymentMethod.cash
            : DeliveryPaymentMethod.card,
        deliveryEarning:
            (item['deliveryEarning'] as num?)?.toDouble() ??
                (item['driverEarnings'] as num?)?.toDouble() ??
                5.0,
        cashCollected:
            (item['cashCollected'] as num?)?.toDouble() ?? 0.0,
        completedAt: item['completedAt'] != null
            ? DateTime.tryParse(item['completedAt'].toString()) ??
                DateTime.now()
            : DateTime.now(),
      );
    }).toList();
  }

  Future<void> loadHistory() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final ds = _ref.read(foodGroceryDriverDatasourceProvider);
      final rawList = await ds.getDeliveryHistory(page: 1, limit: pageLimit);
      final parsed = _parseRawHistory(rawList);
      state = state.copyWith(
        records: List<DeliveryHistoryRecord>.unmodifiable(parsed),
        isLoading: false,
        page: 1,
        hasMore: parsed.length >= pageLimit,
        clearError: true,
      );
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) {
      return;
    }
    state = state.copyWith(isLoadingMore: true);
    try {
      final nextPage = state.page + 1;
      final ds = _ref.read(foodGroceryDriverDatasourceProvider);
      final rawList = await ds.getDeliveryHistory(
        page: nextPage,
        limit: pageLimit,
      );
      final parsed = _parseRawHistory(rawList);
      final existingIds = state.records.map((r) => r.deliveryId).toSet();
      final merged = [
        ...state.records,
        ...parsed.where((r) => !existingIds.contains(r.deliveryId)),
      ];
      state = state.copyWith(
        records: List<DeliveryHistoryRecord>.unmodifiable(merged),
        isLoadingMore: false,
        page: nextPage,
        hasMore: parsed.length >= pageLimit,
      );
    } catch (_) {
      state = state.copyWith(isLoadingMore: false);
    }
  }

  void recordCompletedDelivery(
    DeliveryJob job,
  ) {
    if (job.serviceType != state.serviceType) {
      state = state.copyWith(
        errorMessage:
            'The completed delivery does not match the selected service.',
      );
      return;
    }

    final alreadyRecorded = state.records.any(
      (record) => record.deliveryId == job.deliveryId,
    );

    if (alreadyRecorded) {
      return;
    }

    final record = DeliveryHistoryRecord(
      deliveryId: job.deliveryId,
      orderId: job.orderId,
      serviceType: job.serviceType,
      businessName: job.businessName,
      customerName: job.customerName,
      paymentMethod: job.paymentMethod,
      deliveryEarning: job.estimatedEarning,
      cashCollected: job.paymentMethod.requiresCashCollection
          ? job.cashAmountToCollect ?? 0
          : 0,
      completedAt: DateTime.now(),
    );

    state = state.copyWith(
      records: List<DeliveryHistoryRecord>.unmodifiable(
        <DeliveryHistoryRecord>[
          record,
          ...state.records,
        ],
      ),
      clearError: true,
    );

    // TODO(FOOD_GROCERY_API):
    // Replace this local record with completed delivery history
    // returned by the backend.
  }

  void replaceRecords(
    List<DeliveryHistoryRecord> records,
  ) {
    final matchingRecords = records
        .where(
          (record) => record.serviceType == state.serviceType,
        )
        .toList(growable: false);

    state = state.copyWith(
      records: List<DeliveryHistoryRecord>.unmodifiable(
        matchingRecords,
      ),
      isLoading: false,
      clearError: true,
    );
  }

  void setLoading(bool value) {
    state = state.copyWith(
      isLoading: value,
      clearError: value,
    );
  }

  void setError(String message) {
    state = state.copyWith(
      isLoading: false,
      errorMessage: message,
    );
  }
}

final deliveryHistoryProvider = StateNotifierProvider.family<
    DeliveryHistoryNotifier, DeliveryHistoryState, PartnerServiceType>(
  (ref, serviceType) {
    assert(
      serviceType == PartnerServiceType.foodDelivery ||
          serviceType == PartnerServiceType.groceryDelivery,
      'Delivery history supports only Food or Grocery services.',
    );

    return DeliveryHistoryNotifier(
      serviceType,
      ref,
    );
  },
);
