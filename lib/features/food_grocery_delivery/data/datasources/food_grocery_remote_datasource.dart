import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/providers/dio_provider.dart';

class FoodGroceryDriverDatasource {
  final Dio _dio;

  FoodGroceryDriverDatasource(this._dio);

  dynamic _unwrap(dynamic data) {
    if (data is Map && data.containsKey('data')) {
      return data['data'];
    }
    return data;
  }

  Future<Map<String, dynamic>> getDriverSummary([String? serviceType]) async {
    final res = await _dio.get(
      ApiConstants.foodGroceryDriverSummary,
      queryParameters: serviceType != null ? {'serviceType': serviceType} : null,
    );
    return Map<String, dynamic>.from(_unwrap(res.data) as Map);
  }

  Future<List<Map<String, dynamic>>> getDriverOffers() async {
    final res = await _dio.get(ApiConstants.foodGroceryDriverOffers);
    final raw = _unwrap(res.data);
    if (raw is List) {
      return raw.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    }
    return [];
  }

  Future<Map<String, dynamic>> getJobDetails(String jobId) async {
    final res = await _dio.get(ApiConstants.foodGroceryDriverJobDetails(jobId));
    return Map<String, dynamic>.from(_unwrap(res.data) as Map);
  }

  Future<Map<String, dynamic>> acceptJob(String jobId) async {
    final res = await _dio.post(ApiConstants.foodGroceryDriverAccept(jobId));
    final data = _unwrap(res.data);
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return {};
  }

  Future<void> declineJob(String jobId) async {
    await _dio.post(ApiConstants.foodGroceryDriverDecline(jobId));
  }

  Future<Map<String, dynamic>> getPickupStatus(String jobId) async {
    final res = await _dio.get(ApiConstants.foodGroceryDriverJobPickupStatus(jobId));
    return Map<String, dynamic>.from(_unwrap(res.data) as Map);
  }

  Future<Map<String, dynamic>> verifyPickupPin(String jobId, String pin) async {
    final res = await _dio.post(
      ApiConstants.foodGroceryDriverVerifyPickup(jobId),
      data: {'pin': pin},
    );
    return Map<String, dynamic>.from(_unwrap(res.data) as Map);
  }

  Future<void> arrivePickup(String jobId) async {
    await _dio.post(ApiConstants.foodGroceryDriverArrivePickup(jobId));
  }

  Future<void> startDelivery(String jobId) async {
    await _dio.post(ApiConstants.foodGroceryDriverStartDelivery(jobId));
  }

  Future<void> arriveCustomer(String jobId) async {
    await _dio.post(ApiConstants.foodGroceryDriverArriveCustomer(jobId));
  }

  Future<Map<String, dynamic>> verifyHandoverPin(String jobId, String pin) async {
    final res = await _dio.post(
      ApiConstants.foodGroceryDriverVerifyHandover(jobId),
      data: {'pin': pin},
    );
    return Map<String, dynamic>.from(_unwrap(res.data) as Map);
  }

  Future<void> collectCash(String jobId, double amount) async {
    await _dio.post(
      ApiConstants.foodGroceryDriverCollectCash(jobId),
      data: {'amount': amount},
    );
  }

  Future<void> completeDelivery(String jobId) async {
    await _dio.post(ApiConstants.foodGroceryDriverComplete(jobId));
  }

  Future<List<Map<String, dynamic>>> getChatMessages(String orderId) async {
    final res = await _dio.get(ApiConstants.foodGroceryOrderMessages(orderId));
    final raw = _unwrap(res.data);
    if (raw is List) {
      return raw.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    }
    return [];
  }

  Future<Map<String, dynamic>> sendChatMessage(
    String orderId,
    String message,
  ) async {
    final res = await _dio.post(
      ApiConstants.foodGroceryOrderMessages(orderId),
      data: {'message': message},
    );
    final raw = _unwrap(res.data);
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return {};
  }

  Future<List<Map<String, dynamic>>> getDeliveryHistory({
    int page = 1,
    int limit = 30,
  }) async {
    final res = await _dio.get(
      ApiConstants.foodGroceryDriverHistory,
      queryParameters: {'page': page, 'limit': limit},
    );
    final raw = _unwrap(res.data);
    if (raw is List) {
      return raw.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    }
    return [];
  }

  Future<void> updatePartnerAvailability({
    String? serviceType,
    bool? isOnline,
    List<String>? onlineServices,
  }) async {
    await _dio.patch(
      ApiConstants.driverPartnerAvailability,
      data: {
        if (serviceType != null) 'serviceType': serviceType,
        if (isOnline != null) 'isOnline': isOnline,
        if (onlineServices != null) 'onlineServices': onlineServices,
      },
    );
  }

  Future<void> savePreferredServices(List<String> preferredServices) async {
    await _dio.patch(
      ApiConstants.driverPartnerAvailability,
      data: {
        'preferredServices': preferredServices,
      },
    );
  }
}

final foodGroceryDriverDatasourceProvider =
    Provider<FoodGroceryDriverDatasource>((ref) {
  final dio = ref.watch(dioProvider);
  return FoodGroceryDriverDatasource(dio);
});

