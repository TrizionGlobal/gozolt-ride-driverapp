import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../home/presentation/widgets/bottom_nav_bar.dart';
import '../../../partner_services/domain/models/partner_service_type.dart';
import '../providers/delivery_history_provider.dart';
import '../providers/food_grocery_delivery_home_provider.dart';

enum _EarningsRange { today, allTime }

class DeliveryEarningsScreen extends ConsumerStatefulWidget {
  const DeliveryEarningsScreen({
    super.key,
    required this.serviceType,
    required this.onNavigationSelected,
    this.showBottomNav = true,
  });

  final PartnerServiceType serviceType;
  final ValueChanged<int> onNavigationSelected;
  final bool showBottomNav;

  @override
  ConsumerState<DeliveryEarningsScreen> createState() =>
      _DeliveryEarningsScreenState();
}

class _DeliveryEarningsScreenState
    extends ConsumerState<DeliveryEarningsScreen> {
  _EarningsRange _selectedRange = _EarningsRange.today;

  Future<void> _refresh() async {
    await Future.wait([
      ref
          .read(foodGroceryDeliveryHomeProvider(widget.serviceType).notifier)
          .loadSummary(),
      ref
          .read(deliveryHistoryProvider(widget.serviceType).notifier)
          .loadHistory(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final homeState = ref.watch(
      foodGroceryDeliveryHomeProvider(widget.serviceType),
    );
    final historyState = ref.watch(
      deliveryHistoryProvider(widget.serviceType),
    );

    final backgroundColor =
        isDark ? AppColors.backgroundDarker : AppColors.backgroundLight;
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.07);
    final primaryTextColor =
        isDark ? AppColors.textPrimary : AppColors.textPrimaryLight;
    final secondaryTextColor =
        isDark ? AppColors.textSecondary : AppColors.textSecondaryLight;

    final records = historyState.records;
    final isToday = _selectedRange == _EarningsRange.today;

    final completedCount = isToday
        ? homeState.todaySummary.completedDeliveries
        : records.length;
    final deliveryEarnings = isToday
        ? homeState.todaySummary.deliveryEarnings
        : historyState.totalDeliveryEarnings;
    final pendingEarnings = homeState.todaySummary.pendingEarnings;
    final cashCollected = isToday
        ? homeState.todaySummary.cashCollected
        : historyState.totalCashCollected;

    final now = DateTime.now();
    final scopedRecords = isToday
        ? records.where((r) {
            final local = r.completedAt.toLocal();
            return local.year == now.year &&
                local.month == now.month &&
                local.day == now.day;
          }).toList()
        : records;

    final foodRecords =
        scopedRecords.where((r) => r.isFoodDelivery).toList();
    final groceryRecords =
        scopedRecords.where((r) => !r.isFoodDelivery).toList();
    final foodEarnings = foodRecords.fold<double>(
      0,
      (sum, r) => sum + r.deliveryEarning,
    );
    final groceryEarnings = groceryRecords.fold<double>(
      0,
      (sum, r) => sum + r.deliveryEarning,
    );

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primaryGold,
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              // Header
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Earnings',
                          style: AppTextStyles.headlineSmall.copyWith(
                            color: primaryTextColor,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Food & Grocery Delivery',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: secondaryTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _refresh,
                    tooltip: 'Refresh earnings',
                    style: IconButton.styleFrom(
                      backgroundColor: surfaceColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: borderColor),
                      ),
                    ),
                    icon: Icon(
                      Icons.refresh_rounded,
                      size: 20,
                      color: primaryTextColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Period Toggle
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _PeriodTab(
                        label: 'Today',
                        selected: isToday,
                        isDark: isDark,
                        onTap: () => setState(
                          () => _selectedRange = _EarningsRange.today,
                        ),
                      ),
                    ),
                    Expanded(
                      child: _PeriodTab(
                        label: 'All Time',
                        selected: !isToday,
                        isDark: isDark,
                        onTap: () => setState(
                          () => _selectedRange = _EarningsRange.allTime,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Hero Earnings Banner
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF072B52),
                      Color(0xFF04213C),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF04213C).withValues(alpha: 0.22),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryGold.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            isToday ? 'TODAY\'S EARNINGS' : 'TOTAL EARNINGS',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.primaryGold,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.account_balance_wallet_rounded,
                          color: AppColors.primaryGold,
                          size: 22,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '€${deliveryEarnings.toStringAsFixed(2)}',
                      style: AppTextStyles.headlineLarge.copyWith(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _HeroMetricPill(
                          icon: Icons.check_circle_rounded,
                          label: '$completedCount Completed',
                          color: AppColors.success,
                        ),
                        const SizedBox(width: 10),
                        _HeroMetricPill(
                          icon: Icons.schedule_rounded,
                          label: '€${pendingEarnings.toStringAsFixed(2)} Pending',
                          color: AppColors.primaryGold,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Summary Grid
              Text(
                'Breakdown',
                style: AppTextStyles.titleMedium.copyWith(
                  color: primaryTextColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _MetricTile(
                      isDark: isDark,
                      icon: Icons.check_circle_outline_rounded,
                      label: 'Completed orders',
                      value: '$completedCount',
                      accentColor: AppColors.success,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MetricTile(
                      isDark: isDark,
                      icon: Icons.payments_outlined,
                      label: 'Delivery earnings',
                      value: '€${deliveryEarnings.toStringAsFixed(2)}',
                      accentColor: AppColors.primaryGold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _MetricTile(
                      isDark: isDark,
                      icon: Icons.hourglass_bottom_rounded,
                      label: 'Pending payout',
                      value: '€${pendingEarnings.toStringAsFixed(2)}',
                      accentColor: AppColors.warning,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MetricTile(
                      isDark: isDark,
                      icon: Icons.account_balance_wallet_outlined,
                      label: 'Cash collected',
                      value: '€${cashCollected.toStringAsFixed(2)}',
                      accentColor: AppColors.info,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Service Split (Food vs Grocery)
              Text(
                'By service',
                style: AppTextStyles.titleMedium.copyWith(
                  color: primaryTextColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  children: [
                    _ServiceSplitRow(
                      icon: Icons.restaurant_rounded,
                      iconColor: AppColors.primaryGold,
                      title: 'Food Delivery',
                      subtitle: '${foodRecords.length} orders',
                      amount: foodEarnings,
                      primaryTextColor: primaryTextColor,
                      secondaryTextColor: secondaryTextColor,
                    ),
                    Divider(height: 22, color: borderColor),
                    _ServiceSplitRow(
                      icon: Icons.shopping_basket_rounded,
                      iconColor: AppColors.success,
                      title: 'Grocery Delivery',
                      subtitle: '${groceryRecords.length} orders',
                      amount: groceryEarnings,
                      primaryTextColor: primaryTextColor,
                      secondaryTextColor: secondaryTextColor,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Settlement note
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primaryGold.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.primaryGold.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.account_balance_outlined,
                      color: AppColors.primaryGold,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'You earn 100% of the Delivery Fee on every completed order. For COD cash orders, keep your Delivery Fee and settle the remaining cash with GOZOLT Admin; card/online payouts are settled to your bank account.',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: secondaryTextColor,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: widget.showBottomNav
          ? AppBottomNavBar(
              currentIndex: 1,
              onTap: widget.onNavigationSelected,
            )
          : null,
    );
  }
}

class _PeriodTab extends StatelessWidget {
  const _PeriodTab({
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryGold : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTextStyles.labelLarge.copyWith(
            color: selected
                ? const Color(0xFF04213C)
                : (isDark
                    ? AppColors.textSecondary
                    : AppColors.textSecondaryLight),
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _HeroMetricPill extends StatelessWidget {
  const _HeroMetricPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.isDark,
    required this.icon,
    required this.label,
    required this.value,
    required this.accentColor,
  });

  final bool isDark;
  final IconData icon;
  final String label;
  final String value;
  final Color accentColor;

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
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: accentColor),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: AppTextStyles.titleLarge.copyWith(
              color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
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

class _ServiceSplitRow extends StatelessWidget {
  const _ServiceSplitRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.primaryTextColor,
    required this.secondaryTextColor,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final double amount;
  final Color primaryTextColor;
  final Color secondaryTextColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: primaryTextColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: AppTextStyles.bodySmall.copyWith(
                  color: secondaryTextColor,
                ),
              ),
            ],
          ),
        ),
        Text(
          '€${amount.toStringAsFixed(2)}',
          style: AppTextStyles.titleMedium.copyWith(
            color: primaryTextColor,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
