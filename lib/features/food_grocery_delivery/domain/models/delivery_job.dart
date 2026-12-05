import '../../../partner_services/domain/models/partner_service_type.dart';
import 'delivery_job_stage.dart';
import 'delivery_payment_method.dart';

class DeliveryJob {
  const DeliveryJob({
    required this.deliveryId,
    required this.orderId,
    required this.serviceType,
    required this.businessName,
    required this.pickupAddress,
    required this.customerName,
    required this.deliveryAddress,
    required this.paymentMethod,
    required this.packageCount,
    required this.estimatedEarning,
    required this.pickupLatitude,
    required this.pickupLongitude,
    required this.deliveryLatitude,
    required this.deliveryLongitude,
    required this.stage,
    this.businessImageUrl,
    this.businessPhone,
    this.customerImageUrl,
    this.customerPhone,
    this.deliveryInstructions,
    this.specialHandlingNote,
    this.cashAmountToCollect,
  })  : assert(
          serviceType == PartnerServiceType.foodDelivery ||
              serviceType == PartnerServiceType.groceryDelivery,
          'DeliveryJob requires Food or Grocery service type.',
        ),
        assert(
          paymentMethod != DeliveryPaymentMethod.cash ||
              cashAmountToCollect != null,
          'Cash deliveries require an exact collection amount.',
        );

  final String deliveryId;
  final String orderId;
  final PartnerServiceType serviceType;

  final String businessName;
  final String? businessImageUrl;
  final String pickupAddress;
  final String? businessPhone;

  final String customerName;
  final String? customerImageUrl;
  final String? customerPhone;
  final String deliveryAddress;
  final String? deliveryInstructions;

  final DeliveryPaymentMethod paymentMethod;
  final double? cashAmountToCollect;

  final int packageCount;
  final String? specialHandlingNote;
  final double estimatedEarning;

  final double pickupLatitude;
  final double pickupLongitude;
  final double deliveryLatitude;
  final double deliveryLongitude;

  final DeliveryJobStage stage;

  bool get isFoodDelivery {
    return serviceType == PartnerServiceType.foodDelivery;
  }

  bool get isGroceryDelivery {
    return serviceType == PartnerServiceType.groceryDelivery;
  }

  String get deliveryTypeLabel {
    return isFoodDelivery ? 'Food Delivery' : 'Grocery Delivery';
  }

  String get businessTypeLabel {
    return isFoodDelivery ? 'Restaurant' : 'Store';
  }

  String get pickupActionLabel {
    return isFoodDelivery ? 'Navigate to restaurant' : 'Navigate to store';
  }

  String get packageLabel {
    return packageCount == 1 ? '1 package' : '$packageCount packages';
  }

  DeliveryJob copyWith({
    DeliveryJobStage? stage,
    String? deliveryInstructions,
    String? specialHandlingNote,
  }) {
    return DeliveryJob(
      deliveryId: deliveryId,
      orderId: orderId,
      serviceType: serviceType,
      businessName: businessName,
      businessImageUrl: businessImageUrl,
      pickupAddress: pickupAddress,
      businessPhone: businessPhone,
      customerName: customerName,
      customerImageUrl: customerImageUrl,
      customerPhone: customerPhone,
      deliveryAddress: deliveryAddress,
      deliveryInstructions: deliveryInstructions ?? this.deliveryInstructions,
      paymentMethod: paymentMethod,
      cashAmountToCollect: cashAmountToCollect,
      packageCount: packageCount,
      specialHandlingNote: specialHandlingNote ?? this.specialHandlingNote,
      estimatedEarning: estimatedEarning,
      pickupLatitude: pickupLatitude,
      pickupLongitude: pickupLongitude,
      deliveryLatitude: deliveryLatitude,
      deliveryLongitude: deliveryLongitude,
      stage: stage ?? this.stage,
    );
  }

  factory DeliveryJob.fromMap(Map<String, dynamic> map) {
    final isCash = map['paymentMethod']?.toString().toUpperCase() == 'CASH';
    final rawStage = map['stage']?.toString();
    DeliveryJobStage stage = DeliveryJobStage.accepted;
    if (rawStage != null) {
      for (final s in DeliveryJobStage.values) {
        if (s.name.toLowerCase() == rawStage.toLowerCase()) {
          stage = s;
          break;
        }
      }
    }

    final double? cashAmount = isCash
        ? ((map['cashAmountToCollect'] as num?)?.toDouble() ??
            (map['totalAmount'] as num?)?.toDouble() ??
            0.0)
        : null;

    final rawServiceType =
        (map['serviceType'] ?? map['businessType'] ?? '').toString().toUpperCase();
    final serviceType =
        rawServiceType.contains('GROCERY') || rawServiceType.contains('STORE')
            ? PartnerServiceType.groceryDelivery
            : PartnerServiceType.foodDelivery;

    return DeliveryJob(
      deliveryId: map['deliveryId']?.toString() ??
          map['id']?.toString() ??
          map['orderUuid']?.toString() ??
          '',
      orderId: map['formattedBookingId']?.toString() ??
          map['orderReference']?.toString() ??
          map['orderId']?.toString() ??
          '',
      serviceType: serviceType,
      businessName: map['businessName']?.toString() ??
          map['business']?['name']?.toString() ??
          'Partner Store',
      businessImageUrl: map['businessImageUrl']?.toString() ??
          map['business']?['imageUrl']?.toString(),
      pickupAddress: map['pickupAddress']?.toString() ??
          map['pickupArea']?.toString() ??
          map['business']?['address']?.toString() ??
          'Pickup Location',
      businessPhone: map['businessPhone']?.toString() ??
          map['business']?['phone']?.toString(),
      customerName: map['customerName']?.toString() ??
          map['user']?['firstName']?.toString() ??
          'Customer',
      customerImageUrl: map['customerImageUrl']?.toString() ??
          map['user']?['avatarUrl']?.toString(),
      customerPhone: map['customerPhone']?.toString() ??
          map['user']?['phone']?.toString(),
      deliveryAddress: map['deliveryAddress']?.toString() ??
          map['customerDropArea']?.toString() ??
          'Customer Address',
      deliveryInstructions: map['deliveryInstructions']?.toString(),
      paymentMethod:
          isCash ? DeliveryPaymentMethod.cash : DeliveryPaymentMethod.card,
      cashAmountToCollect: cashAmount,
      packageCount: (map['packageCount'] as num?)?.toInt() ?? 1,
      specialHandlingNote: map['specialHandlingNote']?.toString(),
      estimatedEarning: (map['driverEarnings'] as num?)?.toDouble() ??
          (map['estimatedEarning'] as num?)?.toDouble() ??
          (map['driverEarning'] as num?)?.toDouble() ??
          4.50,
      pickupLatitude: (map['pickupLatitude'] as num?)?.toDouble() ?? 35.9122,
      pickupLongitude: (map['pickupLongitude'] as num?)?.toDouble() ?? 14.5034,
      deliveryLatitude: (map['deliveryLatitude'] as num?)?.toDouble() ??
          (map['deliveryLat'] as num?)?.toDouble() ??
          35.9059,
      deliveryLongitude: (map['deliveryLongitude'] as num?)?.toDouble() ??
          (map['deliveryLng'] as num?)?.toDouble() ??
          14.4881,
      stage: stage,
    );
  }
}
