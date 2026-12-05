import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/network/socket_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../driver/presentation/providers/location_provider.dart';
import '../../../partner_services/domain/models/partner_service_type.dart';
import '../../data/datasources/food_grocery_remote_datasource.dart';
import '../../domain/models/delivery_job_stage.dart';
import '../providers/delivery_chat_provider.dart';
import '../providers/food_grocery_delivery_session_provider.dart';
import '../widgets/delivery_map_icons.dart';
import 'delivery_chat_screen.dart';

class NavigateToCustomerScreen extends ConsumerStatefulWidget {
  const NavigateToCustomerScreen({
    super.key,
    required this.serviceType,
    required this.onBack,
    required this.onArrivedAtCustomer,
    this.onViewDetails,
  });

  final PartnerServiceType serviceType;
  final VoidCallback onBack;
  final VoidCallback onArrivedAtCustomer;
  final VoidCallback? onViewDetails;

  @override
  ConsumerState<NavigateToCustomerScreen> createState() =>
      _NavigateToCustomerScreenState();
}

class _NavigateToCustomerScreenState
    extends ConsumerState<NavigateToCustomerScreen> {
  GoogleMapController? _mapController;
  BitmapDescriptor? _navigatorIcon;
  bool _isArriving = false;

  @override
  void initState() {
    super.initState();
    _loadMapIcons();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final job = ref
          .read(foodGroceryDeliverySessionProvider(widget.serviceType))
          .activeJob;
      if (job != null) {
        ref.read(socketServiceProvider).joinFoodGroceryOrder(job.deliveryId);
        if (job.stage == DeliveryJobStage.pickedUp) {
          try {
            await ref
                .read(foodGroceryDriverDatasourceProvider)
                .startDelivery(job.deliveryId);
            if (mounted) {
              ref
                  .read(foodGroceryDeliverySessionProvider(widget.serviceType)
                      .notifier)
                  .updateStage(DeliveryJobStage.navigatingToCustomer);
            }
          } catch (_) {}
        }
      }
    });
  }

  Future<void> _handleArrivedAtCustomer(String deliveryId) async {
    if (_isArriving) return;
    setState(() => _isArriving = true);
    try {
      await ref
          .read(foodGroceryDriverDatasourceProvider)
          .arriveCustomer(deliveryId);
    } catch (_) {}
    if (!mounted) return;
    setState(() => _isArriving = false);
    widget.onArrivedAtCustomer();
  }

  Future<void> _focusOnDriverLocation(
    LatLng? driverLocation,
    LatLng fallbackLocation,
  ) async {
    final controller = _mapController;
    if (controller == null) return;
    final target = driverLocation ?? fallbackLocation;
    await controller.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(target: target, zoom: 16),
      ),
    );
  }

  Future<void> _loadMapIcons() async {
    final icon = await loadFoodGroceryNavigatorIcon();
    if (!mounted) return;
    setState(() => _navigatorIcon = icon);
  }

  static const String _darkMapStyle = '''
[
  {
    "elementType": "geometry",
    "stylers": [{"color": "#212121"}]
  },
  {
    "elementType": "labels.icon",
    "stylers": [{"visibility": "off"}]
  },
  {
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#757575"}]
  },
  {
    "elementType": "labels.text.stroke",
    "stylers": [{"color": "#212121"}]
  },
  {
    "featureType": "road",
    "elementType": "geometry.fill",
    "stylers": [{"color": "#2C2C2C"}]
  },
  {
    "featureType": "water",
    "elementType": "geometry",
    "stylers": [{"color": "#000000"}]
  }
]
''';

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _openExternalNavigation(
    double latitude,
    double longitude,
  ) async {
    final googleNavigation = Uri.parse(
      'google.navigation:q=$latitude,$longitude&mode=d',
    );

    final googleMapsWeb = Uri.parse(
      'https://www.google.com/maps/dir/'
      '?api=1&destination=$latitude,$longitude'
      '&travelmode=driving',
    );

    final appleMaps = Uri.parse(
      'https://maps.apple.com/'
      '?daddr=$latitude,$longitude&dirflg=d',
    );

    try {
      if (await canLaunchUrl(googleNavigation)) {
        await launchUrl(googleNavigation);
        return;
      }

      if (Platform.isIOS && await canLaunchUrl(appleMaps)) {
        await launchUrl(
          appleMaps,
          mode: LaunchMode.externalApplication,
        );
        return;
      }

      await launchUrl(
        googleMapsWeb,
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Unable to open navigation.',
            ),
            backgroundColor: AppColors.error,
          ),
        );
    }
  }

  Future<void> _callCustomer(String phone) async {
    final uri = Uri(
      scheme: 'tel',
      path: phone,
    );

    try {
      final launched = await launchUrl(uri);

      if (!launched && mounted) {
        _showCallError();
      }
    } catch (_) {
      if (mounted) {
        _showCallError();
      }
    }
  }

  void _showCallError() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to open the phone application.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final session = ref.watch(
      foodGroceryDeliverySessionProvider(
        widget.serviceType,
      ),
    );

    final job = session.activeJob;

    if (job == null) {
      return _MissingDeliveryView(
        isDark: isDark,
        onReturn: widget.onBack,
      );
    }

    final position = ref
        .watch(
          currentPositionProvider,
        )
        .valueOrNull;

    final customerLocation = LatLng(
      job.deliveryLatitude,
      job.deliveryLongitude,
    );

    final driverLocation = position == null
        ? null
        : LatLng(
            position.latitude,
            position.longitude,
          );

    final markers = <Marker>{
      Marker(
        markerId: const MarkerId('customer'),
        position: customerLocation,
        infoWindow: InfoWindow(
          title: job.customerName,
          snippet: job.deliveryAddress,
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(
          BitmapDescriptor.hueGreen,
        ),
      ),
      if (driverLocation != null)
        Marker(
          markerId: const MarkerId('driver'),
          position: driverLocation,
          infoWindow: const InfoWindow(
            title: 'Your location',
          ),
          anchor: const Offset(0.5, 0.5),
          flat: true,
          icon: _navigatorIcon ??
              BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueAzure,
              ),
        ),
    };

    final polylines = <Polyline>{
      if (driverLocation != null)
        Polyline(
          polylineId: const PolylineId(
            'temporary-customer-route',
          ),
          points: [
            driverLocation,
            customerLocation,
          ],
          color: AppColors.primaryGold,
          width: 5,
        ),
    };

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.backgroundDarker : AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor:
            isDark ? AppColors.backgroundDarker : AppColors.backgroundLight,
        elevation: 0,
        leading: IconButton(
          onPressed: widget.onBack,
          icon: Icon(
            Icons.arrow_back_rounded,
            color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
          ),
        ),
        centerTitle: true,
        title: Text(
          'Navigate to customer',
          style: AppTextStyles.titleLarge.copyWith(
            color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (widget.onViewDetails != null)
            IconButton(
              onPressed: widget.onViewDetails,
              tooltip: 'Delivery details',
              icon: Icon(
                Icons.receipt_long_outlined,
                color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                GoogleMap(
                  style: isDark ? _darkMapStyle : null,
                  initialCameraPosition: CameraPosition(
                    target: customerLocation,
                    zoom: 14.5,
                  ),
                  markers: markers,
                  polylines: polylines,
                  compassEnabled: true,
                  zoomControlsEnabled: false,
                  mapToolbarEnabled: false,
                  myLocationEnabled: driverLocation != null,
                  myLocationButtonEnabled: false,
                  onMapCreated: (controller) async {
                _mapController = controller;

                if (driverLocation != null) {
                  await Future<void>.delayed(
                    const Duration(milliseconds: 300),
                  );

                  if (!mounted) {
                    return;
                  }

                  final southwest = LatLng(
                    driverLocation.latitude < customerLocation.latitude
                        ? driverLocation.latitude
                        : customerLocation.latitude,
                    driverLocation.longitude < customerLocation.longitude
                        ? driverLocation.longitude
                        : customerLocation.longitude,
                  );

                  final northeast = LatLng(
                    driverLocation.latitude > customerLocation.latitude
                        ? driverLocation.latitude
                        : customerLocation.latitude,
                    driverLocation.longitude > customerLocation.longitude
                        ? driverLocation.longitude
                        : customerLocation.longitude,
                  );

                  final hasSpan =
                      (southwest.latitude - northeast.latitude).abs() > 0.0001 ||
                          (southwest.longitude - northeast.longitude).abs() >
                              0.0001;

                  await controller.animateCamera(
                    hasSpan
                        ? CameraUpdate.newLatLngBounds(
                            LatLngBounds(
                              southwest: southwest,
                              northeast: northeast,
                            ),
                            64,
                          )
                        : CameraUpdate.newLatLngZoom(customerLocation, 15.5),
                  );
                }
              },
                ),
                Positioned(
                  right: 16,
                  bottom: 16,
                  child: Material(
                    color: isDark ? AppColors.surfaceDark : Colors.white,
                    elevation: 4,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => _focusOnDriverLocation(
                        driverLocation,
                        customerLocation,
                      ),
                      child: const SizedBox(
                        width: 46,
                        height: 46,
                        child: Icon(
                          Icons.my_location_rounded,
                          size: 22,
                          color: AppColors.primaryGold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          _CustomerInformationPanel(
            isDark: isDark,
            orderId: job.orderId,
            packageLabel: job.packageLabel,
            estimatedEarning: job.estimatedEarning,
            customerName: job.customerName,
            customerImageUrl: job.customerImageUrl,
            deliveryAddress: job.deliveryAddress,
            deliveryInstructions: job.deliveryInstructions,
            unreadChatCount: ref.watch(
              deliveryChatProvider(job.deliveryId).select((s) => s.unreadCount),
            ),
            onMessage: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) {
                    return DeliveryChatScreen(
                      deliveryId: job.deliveryId,
                      customerName: job.customerName,
                    );
                  },
                ),
              );
            },
            onCall: job.customerPhone == null
                ? null
                : () => _callCustomer(
                      job.customerPhone!,
                    ),
            onOpenNavigation: () {
              _focusOnDriverLocation(customerLocation, customerLocation);
              _openExternalNavigation(
                job.deliveryLatitude,
                job.deliveryLongitude,
              );
            },
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            16,
            10,
            16,
            12,
          ),
          color:
              isDark ? AppColors.backgroundSecondary : AppColors.surfaceLight,
          child: SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _isArriving
                  ? null
                  : () => _handleArrivedAtCustomer(job.deliveryId),
              icon: _isArriving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF04213C),
                      ),
                    )
                  : const Icon(
                      Icons.location_on_outlined,
                      size: 20,
                    ),
              label: Text(
                _isArriving ? 'Updating status...' : 'Arrived at customer',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGold,
                foregroundColor: const Color(0xFF04213C),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                textStyle: AppTextStyles.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CustomerInformationPanel extends StatelessWidget {
  const _CustomerInformationPanel({
    required this.isDark,
    required this.orderId,
    required this.packageLabel,
    required this.estimatedEarning,
    required this.customerName,
    required this.customerImageUrl,
    required this.deliveryAddress,
    required this.deliveryInstructions,
    required this.unreadChatCount,
    required this.onMessage,
    required this.onCall,
    required this.onOpenNavigation,
  });

  final bool isDark;
  final String orderId;
  final String packageLabel;
  final double estimatedEarning;
  final String customerName;
  final String? customerImageUrl;
  final String? deliveryAddress;
  final String? deliveryInstructions;
  final int unreadChatCount;
  final VoidCallback? onCall;
  final VoidCallback onOpenNavigation;
  final VoidCallback onMessage;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        16,
        10,
        16,
        14,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: (isDark ? Colors.white : Colors.black)
                    .withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryGold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  orderId,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.primaryGold,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                packageLabel,
                style: AppTextStyles.labelSmall.copyWith(
                  color: isDark
                      ? AppColors.textSecondary
                      : AppColors.textSecondaryLight,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                '+€${estimatedEarning.toStringAsFixed(2)}',
                style: AppTextStyles.titleSmall.copyWith(
                  color: AppColors.success,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ClipOval(
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.primaryGold.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: (customerImageUrl != null &&
                          customerImageUrl!.trim().isNotEmpty)
                      ? Image.network(
                          customerImageUrl!.trim(),
                          width: 52,
                          height: 52,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.person_rounded,
                            size: 28,
                            color: AppColors.primaryGold,
                          ),
                        )
                      : const Icon(
                          Icons.person_rounded,
                          size: 28,
                          color: AppColors.primaryGold,
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CUSTOMER',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.primaryGold,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      customerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleMedium.copyWith(
                        color: isDark
                            ? AppColors.textPrimary
                            : AppColors.textPrimaryLight,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: isDark
                              ? AppColors.textSecondary
                              : AppColors.textSecondaryLight,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            deliveryAddress ?? 'Address not available',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: isDark
                                  ? AppColors.textSecondary
                                  : AppColors.textSecondaryLight,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (deliveryInstructions != null &&
              deliveryInstructions!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primaryGold.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.primaryGold.withValues(alpha: 0.32),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.notes_rounded,
                    size: 17,
                    color: AppColors.primaryGold,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      deliveryInstructions!,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: isDark
                            ? AppColors.textSecondary
                            : AppColors.textSecondaryLight,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              if (onCall != null) ...[
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton(
                      onPressed: onCall,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryGold,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        side: const BorderSide(
                          color: AppColors.primaryGold,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.call_outlined, size: 17),
                            SizedBox(width: 5),
                            Text('Call Customer'),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      SizedBox.expand(
                        child: OutlinedButton(
                          onPressed: onMessage,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primaryGold,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            side: const BorderSide(
                              color: AppColors.primaryGold,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  size: 17,
                                ),
                                SizedBox(width: 5),
                                Text('Chat'),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (unreadChatCount > 0)
                        Positioned(
                          top: -5,
                          right: -4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.error,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: isDark
                                    ? AppColors.surfaceDark
                                    : AppColors.surfaceLight,
                                width: 1.5,
                              ),
                            ),
                            child: Text(
                              unreadChatCount > 9
                                  ? '9+'
                                  : '$unreadChatCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                height: 1.1,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: OutlinedButton(
                    onPressed: onOpenNavigation,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryGold,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      side: const BorderSide(
                        color: AppColors.primaryGold,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.navigation_rounded, size: 17),
                          SizedBox(width: 5),
                          Text('Navigate'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MissingDeliveryView extends StatelessWidget {
  const _MissingDeliveryView({
    required this.isDark,
    required this.onReturn,
  });

  final bool isDark;
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          isDark ? AppColors.backgroundDarker : AppColors.backgroundLight,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.location_off_outlined,
                  size: 58,
                  color: AppColors.warning,
                ),
                const SizedBox(height: 18),
                Text(
                  'Delivery details unavailable',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.headlineSmall.copyWith(
                    color: isDark
                        ? AppColors.textPrimary
                        : AppColors.textPrimaryLight,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: onReturn,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGold,
                      foregroundColor: const Color(0xFF04213C),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: const Text('Return to details'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
