import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

abstract final class ApiConstants {
  // ── Config ──────────────────────────────────────────────
  static const String appVersion = '/config/app-version';

  /// ── Base URL ───────────────────────────────────────────
  static const bool useLocal = false;

  static const String baseUrl = useLocal 
      ? 'http://127.0.0.1:4000/v1' 
      : 'https://gozolt-new-ride-backend-gozoltridedemo.up.railway.app/v1';

  static const String wsUrl = useLocal
      ? 'ws://192.168.1.3:4000'
      : 'wss://gozolt-new-ride-backend-gozoltridedemo.up.railway.app';

  

  // Auth endpoints
  static const String loginDriver = '/auth/driver/login';
  static const String registerDriver = '/auth/driver/register';
  static const String sendRegisterOtp = '/auth/driver/register/send-otp';
  static const String verifyRegisterOtp = '/auth/driver/register/verify-otp';
  static const String sendOtp = '/auth/driver/send-otp';
  static const String verifyOtp = '/auth/driver/verify-otp';
  static const String checkPhone = '/auth/driver/check-phone';
  static const String refreshToken = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String changePassword = '/auth/change-password';

  static const String driverRegistrationStatus = '/auth/driver/registration-status';
  static const String driverForgotPassword = '/auth/driver/forgot-password';
  static const String driverResetPassword = '/auth/driver/reset-password';

  // Driver endpoints
  static const String driverMe = '/drivers/me';
  static const String driverGoOnline = '/drivers/me/go-online';
  static const String driverGoOffline = '/drivers/me/go-offline';
  static const String driverLocation = '/drivers/me/location';

  // Earnings endpoints
  static const String driverEarnings = '/drivers/me/earnings';
  static const String driverEarningsBalance = '/drivers/me/earnings/balance';

  // Driver ride history
  static const String driverRides = '/drivers/me/rides';

  // Driver active ride
  static const String driverActiveRide = '/drivers/me/active-ride';

  // Ride endpoints
  static const String ridesActive = '/rides/active';
  static const String ridesHistory = '/rides/history';
  static String rideDetails(String id) => '/rides/$id';
  static String rideAccept(String id) => '/rides/$id/accept';
  static String rideRespond(String id) => '/rides/$id/respond';
  static String rideEnRoute(String id) => '/rides/$id/en-route';
  static String rideArrive(String id) => '/rides/$id/arrive';
  static String rideVerifyOtp(String id) => '/rides/$id/verify-otp';
  static String rideStart(String id) => '/rides/$id/start';
  static String rideComplete(String id) => '/rides/$id/complete';
  static String rideFarePreview(String id) => '/rides/$id/fare-preview';
  static String rideCancel(String id) => '/rides/$id/cancel';
  static String rideNextStop(String id) => '/rides/$id/next-stop';
  static String rideNoShow(String id) => '/rides/$id/no-show';
  static String rideRateRider(String id) => '/rides/$id/rate-rider';

  // Shift endpoints
  static const String driverShiftStart = '/drivers/me/shift/start';
  static const String driverShiftEnd = '/drivers/me/shift/end';

  // Selfie verification
  static const String driverVerifySelfie = '/drivers/me/verify-selfie';
  static const String driverComplianceStatus = '/drivers/me/compliance-status';
  static const String driverStartBreak = '/drivers/me/start-break';

  // Data export
  static const String driverExport = '/drivers/me/export';
  static const String driverRequestDeactivation = '/drivers/me/request-deactivation';

  // Wallet actions
  static const String driverWalletAddMoney = '/drivers/me/wallet/add-money';
  static const String driverWalletWithdraw = '/drivers/me/wallet/withdraw';

  // Notification endpoints
  static const String notifications = '/users/me/notifications';
  static const String driverFcmToken = '/drivers/me/fcm-token';

  // Driver avatar
  static const String driverAvatar = '/drivers/me/avatar';

  // ── Food & Grocery Delivery Endpoints ────────────────────────
  static const String foodGroceryDriverSummary = '/food-grocery/driver/summary';
  static const String foodGroceryDriverOffers = '/food-grocery/driver/offers';
  static const String foodGroceryDriverHistory = '/food-grocery/driver/history';
  static const String driverPartnerAvailability = '/drivers/me/partner-availability';
  static String foodGroceryDriverJobDetails(String id) => '/food-grocery/driver/jobs/$id';
  static String foodGroceryDriverJobPickupStatus(String id) => '/food-grocery/driver/jobs/$id/pickup-status';
  static String foodGroceryDriverAccept(String id) => '/food-grocery/driver/jobs/$id/accept';
  static String foodGroceryDriverDecline(String id) => '/food-grocery/driver/jobs/$id/decline';
  static String foodGroceryDriverArrivePickup(String id) => '/food-grocery/driver/jobs/$id/arrive-pickup';
  static String foodGroceryDriverVerifyPickup(String id) => '/food-grocery/driver/jobs/$id/verify-pickup-pin';
  static String foodGroceryDriverStartDelivery(String id) => '/food-grocery/driver/jobs/$id/start-delivery';
  static String foodGroceryDriverArriveCustomer(String id) => '/food-grocery/driver/jobs/$id/arrive-customer';
  static String foodGroceryDriverVerifyHandover(String id) => '/food-grocery/driver/jobs/$id/verify-handover-pin';
  static String foodGroceryDriverCollectCash(String id) => '/food-grocery/driver/jobs/$id/collect-cash';
  static String foodGroceryDriverComplete(String id) => '/food-grocery/driver/jobs/$id/complete';
  static String foodGroceryOrderMessages(String id) => '/food-grocery/orders/$id/messages';

  static String fullUrl(String path) {
    if (path.startsWith('http')) return path;
    final base = baseUrl.replaceAll('/v1', '');
    return '$base$path';
  }

  // Timeouts
  static const Duration connectTimeout = Duration(seconds: 60);
  static const Duration receiveTimeout = Duration(seconds: 60);
}
