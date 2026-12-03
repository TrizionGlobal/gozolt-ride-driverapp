import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/models/partner_service_type.dart';
import '../providers/partner_service_provider.dart';
import '../../../driver/presentation/providers/driver_provider.dart';

class PartnerServiceSelectionScreen extends ConsumerStatefulWidget {
  const PartnerServiceSelectionScreen({
    super.key,
    this.onServiceSelected,
  });

  final ValueChanged<PartnerServiceType>? onServiceSelected;

  @override
  ConsumerState<PartnerServiceSelectionScreen> createState() =>
      _PartnerServiceSelectionScreenState();
}

class _PartnerServiceSelectionScreenState
    extends ConsumerState<PartnerServiceSelectionScreen> {
  bool _autoNavigated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final profileState = ref.read(driverProfileProvider);
      if (!profileState.hasValue) {
        ref.read(driverProfileProvider.notifier).fetchProfile();
      } else {
        final profile = profileState.value!;
        final raw = profile.approvedServices.isNotEmpty
            ? profile.approvedServices
            : profile.selectedServices;
        ref.read(partnerServiceProvider.notifier).setFromApiStrings(raw);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final serviceState = ref.watch(
      partnerServiceProvider,
    );

    final hasFoodOrGrocery = serviceState.approvedServices
            .contains(PartnerServiceType.foodDelivery) ||
        serviceState.approvedServices
            .contains(PartnerServiceType.groceryDelivery);

    if (!_autoNavigated && !serviceState.isLoading) {
      _autoNavigated = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (!hasFoodOrGrocery) {
          ref
              .read(partnerServiceProvider.notifier)
              .selectService(PartnerServiceType.cabBooking);
          context.go(RouteNames.home);
        } else if (serviceState.approvedServices
            .contains(PartnerServiceType.foodDelivery)) {
          ref
              .read(partnerServiceProvider.notifier)
              .selectService(PartnerServiceType.foodDelivery);
          context.go(RouteNames.foodDeliveryHome);
        } else {
          ref
              .read(partnerServiceProvider.notifier)
              .selectService(PartnerServiceType.groceryDelivery);
          context.go(RouteNames.groceryDeliveryHome);
        }
      });
    }

    final backgroundColor =
        isDark ? AppColors.backgroundDarker : AppColors.backgroundLight;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: const Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}

