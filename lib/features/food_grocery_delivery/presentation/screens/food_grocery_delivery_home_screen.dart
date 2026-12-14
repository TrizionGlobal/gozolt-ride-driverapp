import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../partner_services/domain/models/partner_service_type.dart';
import '../../../partner_services/presentation/providers/partner_service_provider.dart';
import '../providers/food_grocery_delivery_home_provider.dart';
import '../../../driver/presentation/providers/location_provider.dart';
import '../../../driver/presentation/providers/driver_compliance_provider.dart';
import '../../../driver/presentation/widgets/driver_compliance_banner.dart';
import '../../../home/presentation/home_tab/widgets/selfie_verification_screen.dart';
import '../../../home/presentation/home_tab/widgets/status_confirmation_dialog.dart';
import '../../../partner_services/presentation/providers/partner_availability_provider.dart';
import '../../domain/models/active_delivery_summary.dart';
import '../../../home/presentation/widgets/bottom_nav_bar.dart';

class FoodGroceryDeliveryHomeScreen extends ConsumerWidget {
  const FoodGroceryDeliveryHomeScreen({
    super.key,
    required this.serviceType,
    this.onChangeService,
    this.onContinueDelivery,
    this.onSimulateIncomingRequest,
    this.onNavigationSelected,
    this.showBottomNav = true,
  }) : assert(
          serviceType == PartnerServiceType.foodDelivery ||
              serviceType == PartnerServiceType.groceryDelivery,
          'Delivery Home requires Food or Grocery service type.',
        );

  final PartnerServiceType serviceType;
  final VoidCallback? onChangeService;
  final VoidCallback? onContinueDelivery;
  final ValueChanged<int>? onNavigationSelected;
  final VoidCallback? onSimulateIncomingRequest;
  final bool showBottomNav;

  bool get _isFoodDelivery {
    return serviceType == PartnerServiceType.foodDelivery;
  }

  IconData get _serviceIcon {
    return _isFoodDelivery
        ? Icons.restaurant_rounded
        : Icons.shopping_basket_rounded;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keep live GPS location tracking active while online for Food/Grocery delivery
    ref.watch(locationUpdateProvider);

    ref.listen<DriverComplianceState>(driverComplianceProvider, (prev, next) {
      final alert = next.latestAlert;
      if (alert != null && alert != prev?.latestAlert && context.mounted) {
        showComplianceAlertDialog(context, ref, alert);
      }
    });

    ref.listen(
      foodGroceryDeliveryHomeProvider(serviceType),
      (prev, next) {
        if (next.errorMessage != null &&
            prev?.errorMessage != next.errorMessage) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(next.errorMessage!),
                backgroundColor: AppColors.error,
              ),
            );
        }
        if (next.shouldAutoResumeDelivery &&
            !(prev?.shouldAutoResumeDelivery ?? false)) {
          ref
              .read(foodGroceryDeliveryHomeProvider(serviceType).notifier)
              .clearAutoResumeDelivery();
          onContinueDelivery?.call();
        }
        if (next.pendingIncomingOffer != null &&
            prev?.pendingIncomingOffer != next.pendingIncomingOffer) {
          ref
              .read(foodGroceryDeliveryHomeProvider(serviceType).notifier)
              .clearPendingIncomingOffer();
          if (serviceType == PartnerServiceType.foodDelivery) {
            context.push(RouteNames.foodDeliveryRequest);
          } else {
            context.push(RouteNames.groceryDeliveryRequest);
          }
        }
      },
    );

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final homeState = ref.watch(
      foodGroceryDeliveryHomeProvider(serviceType),
    );

    final homeNotifier = ref.read(
      foodGroceryDeliveryHomeProvider(serviceType).notifier,
    );

    final partnerServiceState = ref.watch(
      partnerServiceProvider,
    );

    final availabilityState = ref.watch(
      partnerAvailabilityProvider,
    );

    final isServiceOnline =
        homeState.isOnline || availabilityState.isServiceOnline(serviceType);

    final backgroundColor =
        isDark ? AppColors.backgroundDarker : AppColors.backgroundLight;

    final primaryTextColor =
        isDark ? AppColors.textPrimary : AppColors.textPrimaryLight;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: backgroundColor,
        elevation: 0,
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.primaryGold.withValues(
                  alpha: isDark ? 0.18 : 0.15,
                ),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                _serviceIcon,
                size: 23,
                color: AppColors.primaryGold,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    partnerServiceState.approvedServices
                                .contains(PartnerServiceType.foodDelivery) &&
                            partnerServiceState.approvedServices
                                .contains(PartnerServiceType.groceryDelivery)
                        ? 'Food & Grocery Delivery'
                        : serviceType.displayName,
                    style: AppTextStyles.titleMedium.copyWith(
                      color: primaryTextColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'GOZOLT Go Partner',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.textSecondary
                          : AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              onPressed: () => homeNotifier.loadSummary(),
              tooltip: 'Refresh status',
              style: IconButton.styleFrom(
                backgroundColor:
                    isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.black.withValues(alpha: 0.07),
                  ),
                ),
              ),
              icon: Icon(
                Icons.refresh_rounded,
                size: 20,
                color: primaryTextColor,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          color: AppColors.primaryGold,
          onRefresh: () => homeNotifier.loadSummary(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              16,
              12,
              16,
              28,
            ),
            children: [
            if (availabilityState.errorMessage != null) ...[
              _ErrorBanner(
                message: availabilityState.errorMessage!,
                isDark: isDark,
              ),
              const SizedBox(height: 12),
            ],
            if (homeState.errorMessage != null) ...[
              _ErrorBanner(
                message: homeState.errorMessage!,
                isDark: isDark,
              ),
              const SizedBox(height: 12),
            ],
            const DriverComplianceBanner(),
            const SizedBox(height: 12),
            _AvailabilityCard(
                isDark: isDark,
                isOnline: homeState.isOnline,
                isUpdating: availabilityState.isUpdating ||
                    homeState.isUpdatingAvailability,
                selectedOrderServices: homeState.selectedOrderServices,
                onChanged: (value) async {
                  Future<void> applyToggle(bool online) async {
                    await homeNotifier.setOnline(online);
                  }

                  if (value) {
                    final compliance = ref.read(driverComplianceProvider);
                    if (compliance.isBlockedFromGoingOnline) {
                      final msg = compliance.restRequired
                          ? 'Rest Period Active. You can resume at ${compliance.restUntil != null ? DriverComplianceNotifier.formatResumeDateTime(compliance.restUntil!) : DriverComplianceNotifier.formatCountdown(compliance.restRemainingSeconds)}.'
                          : compliance.breakPendingStart
                              ? 'Mandatory 30-minute break required. Tap Start 30-Minute Break first.'
                              : 'Mandatory 30-minute break active. Try again in ${DriverComplianceNotifier.formatCountdown(compliance.breakRemainingSeconds)}.';
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(msg),
                            backgroundColor: const Color(0xFFE53935),
                          ),
                        );
                      return;
                    }
                    if (homeState.isSelfiePending) {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Your selfie is already under admin verification. Please wait for approval.',
                            ),
                          ),
                        );
                      return;
                    }
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => SelfieVerificationScreen(
                        showServiceSelection: true,
                        initialSelectedServices:
                            homeState.selectedOrderServices,
                        availableServices:
                            partnerServiceState.approvedServices.toList(),
                        onServicesConfirmed: (selected) =>
                            homeNotifier.setOrderServices(selected),
                        onSubmittedPending: () =>
                            homeNotifier.setSelfiePending(true),
                        onVerified: () {
                          if (!context.mounted) return;
                          showDialog(
                            context: context,
                            builder: (_) => StatusConfirmationDialog(
                              goingOnline: true,
                              onConfirm: () => applyToggle(true),
                            ),
                          );
                        },
                      ),
                    );
                  } else {
                    if (homeState.hasActiveDelivery) {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Complete the active delivery before going offline.',
                            ),
                          ),
                        );
                      return;
                    }
                    showDialog(
                      context: context,
                      builder: (_) => StatusConfirmationDialog(
                        goingOnline: false,
                        onConfirm: () => applyToggle(false),
                      ),
                    );
                  }
                },
              ),
            const SizedBox(height: 16),
            if (!homeState.isOnline && homeState.isSelfiePending) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primaryGold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.primaryGold.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.hourglass_top_rounded,
                      color: AppColors.primaryGold,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Selfie Verification Pending',
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? AppColors.textPrimary
                                  : AppColors.textPrimaryLight,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Your selfie has been uploaded for admin verification. You will automatically go online once approved.',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: isDark
                                  ? AppColors.textSecondary
                                  : AppColors.textSecondaryLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            _SectionHeading(
              title: 'Current delivery',
              isDark: isDark,
            ),
            const SizedBox(height: 10),
            if (homeState.hasActiveDelivery)
              _ActiveDeliveryCard(
                isDark: isDark,
                delivery: homeState.activeDelivery!,
                onContinue: onContinueDelivery,
              )
            else ...[
              _NoActiveDeliveryCard(
                isDark: isDark,
                isOnline: isServiceOnline,
                serviceType: serviceType,
              ),
              if (isServiceOnline && onSimulateIncomingRequest != null) ...[
                const SizedBox(height: 12),

                // TODO(FOOD_GROCERY_SOCKET):
                // Remove this temporary button when delivery offers are opened
                // automatically from WebSocket events
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: onSimulateIncomingRequest,
                    icon: const Icon(
                      Icons.notifications_active_outlined,
                      size: 20,
                    ),
                    label: const Text(
                      'Simulate incoming request',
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
              ],
            ],
            const SizedBox(height: 20),
            _SectionHeading(
              title: 'Today’s summary',
              isDark: isDark,
              actionLabel: 'View earnings',
              onActionTap: onNavigationSelected == null
                  ? null
                  : () => onNavigationSelected!(1),
            ),
            const SizedBox(height: 10),
            _TodaySummaryGrid(
              isDark: isDark,
              completedDeliveries: homeState.todaySummary.completedDeliveries,
              deliveryEarnings: homeState.todaySummary.deliveryEarnings,
              pendingEarnings: homeState.todaySummary.pendingEarnings,
              cashCollected: homeState.todaySummary.cashCollected,
            ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: showBottomNav
          ? AppBottomNavBar(
              currentIndex: 0,
              onTap: (index) {
                if (index == 0) {
                  return;
                }

                if (onNavigationSelected != null) {
                  onNavigationSelected!(index);
                  return;
                }

                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text(
                        'This delivery section will be available soon.',
                      ),
                    ),
                  );
              },
            )
          : null,
    );
  }
}

class _AvailabilityCard extends StatelessWidget {
  const _AvailabilityCard({
    required this.isDark,
    required this.isOnline,
    required this.isUpdating,
    required this.selectedOrderServices,
    required this.onChanged,
  });

  final bool isDark;
  final bool isOnline;
  final bool isUpdating;
  final Set<PartnerServiceType> selectedOrderServices;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final cardColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final primaryTextColor = isOnline
        ? Colors.white
        : (isDark ? AppColors.textPrimary : AppColors.textPrimaryLight);
    final secondaryTextColor = isOnline
        ? Colors.white.withValues(alpha: 0.78)
        : (isDark ? AppColors.textSecondary : AppColors.textSecondaryLight);
    final statusColor = isOnline
        ? AppColors.success
        : (isDark ? AppColors.textSecondary : AppColors.textSecondaryLight);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: isOnline
            ? const LinearGradient(
                colors: [Color(0xFF072B52), Color(0xFF04213C)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: isOnline ? null : cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isOnline
              ? AppColors.success.withValues(alpha: 0.45)
              : (isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.07)),
        ),
        boxShadow: isOnline
            ? [
                BoxShadow(
                  color: const Color(0xFF04213C).withValues(alpha: 0.20),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: isOnline
                      ? AppColors.success.withValues(alpha: 0.18)
                      : statusColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: isUpdating
                    ? Padding(
                        padding: const EdgeInsets.all(14),
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: isOnline ? AppColors.primaryGold : statusColor,
                        ),
                      )
                    : Icon(
                        isOnline
                            ? Icons.wifi_tethering_rounded
                            : Icons.power_settings_new_rounded,
                        color: statusColor,
                        size: 26,
                      ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: statusColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isOnline ? 'You’re online' : 'You’re offline',
                          style: AppTextStyles.titleMedium.copyWith(
                            color: primaryTextColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isOnline
                          ? 'Receiving eligible Food & Grocery requests.'
                          : 'Go online to receive delivery requests.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: secondaryTextColor,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch.adaptive(
                value: isOnline,
                onChanged: isUpdating ? null : onChanged,
                activeTrackColor: AppColors.success,
                activeThumbColor: Colors.white,
              ),
            ],
          ),
          if (isOnline && selectedOrderServices.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (selectedOrderServices
                    .contains(PartnerServiceType.foodDelivery))
                  const _ServiceChipBadge(
                    icon: Icons.restaurant_rounded,
                    label: 'Food Orders',
                  ),
                if (selectedOrderServices
                    .contains(PartnerServiceType.groceryDelivery))
                  const _ServiceChipBadge(
                    icon: Icons.shopping_basket_rounded,
                    label: 'Grocery Orders',
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ServiceChipBadge extends StatelessWidget {
  const _ServiceChipBadge({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.primaryGold.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.primaryGold.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.primaryGold),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.isDark,
    this.actionLabel,
    this.onActionTap,
  });

  final String title;
  final bool isDark;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppTextStyles.titleMedium.copyWith(
              color:
                  isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (actionLabel != null && onActionTap != null)
          GestureDetector(
            onTap: onActionTap,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  actionLabel!,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: AppColors.primaryGold,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.primaryGold,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _NoActiveDeliveryCard extends StatelessWidget {
  const _NoActiveDeliveryCard({
    required this.isDark,
    required this.isOnline,
    required this.serviceType,
  });

  final bool isDark;
  final bool isOnline;
  final PartnerServiceType serviceType;

  @override
  Widget build(BuildContext context) {
    final primaryTextColor =
        isDark ? AppColors.textPrimary : AppColors.textPrimaryLight;

    final secondaryTextColor =
        isDark ? AppColors.textSecondary : AppColors.textSecondaryLight;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: AppColors.primaryGold.withValues(
                alpha: isDark ? 0.16 : 0.13,
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              serviceType == PartnerServiceType.foodDelivery
                  ? Icons.delivery_dining_rounded
                  : Icons.local_shipping_outlined,
              color: AppColors.primaryGold,
              size: 31,
            ),
          ),
          const SizedBox(height: 13),
          Text(
            'No active delivery',
            style: AppTextStyles.titleMedium.copyWith(
              color: primaryTextColor,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isOnline
                ? 'You’re ready. A new delivery request will appear here.'
                : 'Go online when you’re ready to start receiving requests.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: secondaryTextColor,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveDeliveryCard extends StatelessWidget {
  const _ActiveDeliveryCard({
    required this.isDark,
    required this.delivery,
    required this.onContinue,
  });

  final bool isDark;
  final ActiveDeliverySummary delivery;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final primaryTextColor =
        isDark ? AppColors.textPrimary : AppColors.textPrimaryLight;

    final secondaryTextColor =
        isDark ? AppColors.textSecondary : AppColors.textSecondaryLight;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: AppColors.primaryGold.withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.delivery_dining_rounded,
                color: AppColors.primaryGold,
                size: 27,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  delivery.businessName,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: primaryTextColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryGold.withValues(
                    alpha: 0.14,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  delivery.businessTypeLabel,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.primaryGold,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _DeliveryDetailRow(
            label: 'Order',
            value: delivery.orderId,
            isDark: isDark,
          ),
          const SizedBox(height: 9),
          _DeliveryDetailRow(
            label: 'Current stage',
            value: delivery.stage.displayName,
            isDark: isDark,
          ),
          const SizedBox(height: 15),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: onContinue,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGold,
                foregroundColor: const Color(0xFF04213C),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                'Continue delivery',
                style: AppTextStyles.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          if (onContinue == null) ...[
            const SizedBox(height: 8),
            Text(
              'Delivery continuation will be connected in FG-GP-03.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: secondaryTextColor,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DeliveryDetailRow extends StatelessWidget {
  const _DeliveryDetailRow({
    required this.label,
    required this.value,
    required this.isDark,
  });

  final String label;
  final String value;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 3,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark
                  ? AppColors.textSecondary
                  : AppColors.textSecondaryLight,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 4,
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: AppTextStyles.bodyMedium.copyWith(
              color:
                  isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _TodaySummaryGrid extends StatelessWidget {
  const _TodaySummaryGrid({
    required this.isDark,
    required this.completedDeliveries,
    required this.deliveryEarnings,
    required this.pendingEarnings,
    required this.cashCollected,
  });

  final bool isDark;
  final int completedDeliveries;
  final double deliveryEarnings;
  final double pendingEarnings;
  final double cashCollected;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _SummaryCard(
                isDark: isDark,
                icon: Icons.check_circle_outline_rounded,
                label: 'Completed',
                value: '$completedDeliveries',
                color: AppColors.success,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SummaryCard(
                isDark: isDark,
                icon: Icons.payments_outlined,
                label: 'Delivery earnings',
                value: '€${deliveryEarnings.toStringAsFixed(2)}',
                color: AppColors.primaryGold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _SummaryCard(
                isDark: isDark,
                icon: Icons.schedule_rounded,
                label: 'Pending earnings',
                value: '€${pendingEarnings.toStringAsFixed(2)}',
                color: AppColors.warning,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SummaryCard(
                isDark: isDark,
                icon: Icons.account_balance_wallet_outlined,
                label: 'Cash collected',
                value: '€${cashCollected.toStringAsFixed(2)}',
                color: AppColors.info,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.isDark,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final bool isDark;
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.07),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 22,
            color: color,
          ),
          const SizedBox(height: 13),
          Text(
            value,
            style: AppTextStyles.titleLarge.copyWith(
              color:
                  isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark
                  ? AppColors.textSecondary
                  : AppColors.textSecondaryLight,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({
    required this.message,
    required this.isDark,
  });

  final String message;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: AppColors.error.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.error,
            size: 21,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.bodySmall.copyWith(
                color:
                    isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
