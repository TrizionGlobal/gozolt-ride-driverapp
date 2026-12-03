import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../home/presentation/widgets/bottom_nav_bar.dart';
import '../../../partner_services/domain/models/partner_service_type.dart';
import '../../domain/models/delivery_history_record.dart';
import '../providers/delivery_history_provider.dart';

enum _HistoryFilter { all, food, grocery, cash, card }

class DeliveryHistoryScreen extends ConsumerStatefulWidget {
  const DeliveryHistoryScreen({
    super.key,
    required this.serviceType,
    required this.onNavigationSelected,
    this.showBottomNav = true,
  });

  final PartnerServiceType serviceType;
  final ValueChanged<int> onNavigationSelected;
  final bool showBottomNav;

  @override
  ConsumerState<DeliveryHistoryScreen> createState() =>
      _DeliveryHistoryScreenState();
}

class _DeliveryHistoryScreenState extends ConsumerState<DeliveryHistoryScreen> {
  _HistoryFilter _filter = _HistoryFilter.all;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 200) {
      ref
          .read(deliveryHistoryProvider(widget.serviceType).notifier)
          .loadMore();
    }
  }

  List<DeliveryHistoryRecord> _applyFilter(
    List<DeliveryHistoryRecord> records,
  ) {
    switch (_filter) {
      case _HistoryFilter.all:
        return records;
      case _HistoryFilter.food:
        return records.where((r) => r.isFoodDelivery).toList();
      case _HistoryFilter.grocery:
        return records.where((r) => !r.isFoodDelivery).toList();
      case _HistoryFilter.cash:
        return records.where((r) => r.wasCashPayment).toList();
      case _HistoryFilter.card:
        return records.where((r) => !r.wasCashPayment).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final history = ref.watch(
      deliveryHistoryProvider(widget.serviceType),
    );
    final filteredRecords = _applyFilter(history.records);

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

    final foodCount = history.records.where((r) => r.isFoodDelivery).length;
    final groceryCount = history.records.where((r) => !r.isFoodDelivery).length;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Delivery History',
                          style: AppTextStyles.headlineSmall.copyWith(
                            color: primaryTextColor,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Completed Food & Grocery orders',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: secondaryTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => ref
                        .read(
                          deliveryHistoryProvider(widget.serviceType).notifier,
                        )
                        .loadHistory(),
                    tooltip: 'Refresh history',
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
            ),

            // Summary strip
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _SummaryChip(
                      label: 'Total',
                      value: '${history.records.length}',
                      color: AppColors.primaryGold,
                      surfaceColor: surfaceColor,
                      borderColor: borderColor,
                      primaryTextColor: primaryTextColor,
                      secondaryTextColor: secondaryTextColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SummaryChip(
                      label: 'Food',
                      value: '$foodCount',
                      color: AppColors.warning,
                      surfaceColor: surfaceColor,
                      borderColor: borderColor,
                      primaryTextColor: primaryTextColor,
                      secondaryTextColor: secondaryTextColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SummaryChip(
                      label: 'Grocery',
                      value: '$groceryCount',
                      color: AppColors.success,
                      surfaceColor: surfaceColor,
                      borderColor: borderColor,
                      primaryTextColor: primaryTextColor,
                      secondaryTextColor: secondaryTextColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Filter chips
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _FilterPill(
                    label: 'All',
                    selected: _filter == _HistoryFilter.all,
                    isDark: isDark,
                    onTap: () => setState(() => _filter = _HistoryFilter.all),
                  ),
                  const SizedBox(width: 8),
                  _FilterPill(
                    label: 'Food',
                    selected: _filter == _HistoryFilter.food,
                    isDark: isDark,
                    onTap: () => setState(() => _filter = _HistoryFilter.food),
                  ),
                  const SizedBox(width: 8),
                  _FilterPill(
                    label: 'Grocery',
                    selected: _filter == _HistoryFilter.grocery,
                    isDark: isDark,
                    onTap: () =>
                        setState(() => _filter = _HistoryFilter.grocery),
                  ),
                  const SizedBox(width: 8),
                  _FilterPill(
                    label: 'Cash',
                    selected: _filter == _HistoryFilter.cash,
                    isDark: isDark,
                    onTap: () => setState(() => _filter = _HistoryFilter.cash),
                  ),
                  const SizedBox(width: 8),
                  _FilterPill(
                    label: 'Card',
                    selected: _filter == _HistoryFilter.card,
                    isDark: isDark,
                    onTap: () => setState(() => _filter = _HistoryFilter.card),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // List
            Expanded(
              child: history.isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primaryGold,
                      ),
                    )
                  : RefreshIndicator(
                      color: AppColors.primaryGold,
                      onRefresh: () => ref
                          .read(
                            deliveryHistoryProvider(widget.serviceType)
                                .notifier,
                          )
                          .loadHistory(),
                      child: filteredRecords.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(24),
                              children: [
                                SizedBox(
                                  height:
                                      MediaQuery.of(context).size.height * 0.48,
                                  child: _EmptyHistoryState(
                                    isDark: isDark,
                                    isFiltered: _filter != _HistoryFilter.all,
                                  ),
                                ),
                              ],
                            )
                          : ListView.separated(
                              controller: _scrollController,
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                4,
                                16,
                                28,
                              ),
                              itemCount: filteredRecords.length +
                                  (history.errorMessage == null ? 0 : 1) +
                                  (history.isLoadingMore ? 1 : 0),
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                if (history.errorMessage != null &&
                                    index == 0) {
                                  return _HistoryErrorCard(
                                    isDark: isDark,
                                    message: history.errorMessage!,
                                  );
                                }
                                final adjustedIndex =
                                    history.errorMessage == null
                                        ? index
                                        : index - 1;
                                if (adjustedIndex >= filteredRecords.length) {
                                  return const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 14),
                                    child: Center(
                                      child: CircularProgressIndicator(
                                        color: AppColors.primaryGold,
                                        strokeWidth: 2.5,
                                      ),
                                    ),
                                  );
                                }
                                final record = filteredRecords[adjustedIndex];
                                return _DeliveryCard(
                                  isDark: isDark,
                                  record: record,
                                );
                              },
                            ),
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: widget.showBottomNav
          ? AppBottomNavBar(
              currentIndex: 2,
              onTap: widget.onNavigationSelected,
            )
          : null,
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.label,
    required this.value,
    required this.color,
    required this.surfaceColor,
    required this.borderColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
  });

  final String label;
  final String value;
  final Color color;
  final Color surfaceColor;
  final Color borderColor;
  final Color primaryTextColor;
  final Color secondaryTextColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(
                color: secondaryTextColor,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            value,
            style: AppTextStyles.titleSmall.copyWith(
              color: primaryTextColor,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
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
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryGold
              : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? AppColors.primaryGold
                : (isDark
                    ? Colors.white.withValues(alpha: 0.10)
                    : Colors.black.withValues(alpha: 0.08)),
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.labelMedium.copyWith(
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

class _DeliveryCard extends StatelessWidget {
  const _DeliveryCard({
    required this.isDark,
    required this.record,
  });

  final bool isDark;
  final DeliveryHistoryRecord record;

  String _formatCompletedAt(DateTime value) {
    final local = value.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year.toString();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/$year • $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final primaryTextColor =
        isDark ? AppColors.textPrimary : AppColors.textPrimaryLight;
    final secondaryTextColor =
        isDark ? AppColors.textSecondary : AppColors.textSecondaryLight;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.09)
        : Colors.black.withValues(alpha: 0.07);

    final isFood = record.isFoodDelivery;
    final serviceColor = isFood ? AppColors.primaryGold : AppColors.success;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: serviceColor.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  isFood
                      ? Icons.restaurant_rounded
                      : Icons.shopping_basket_rounded,
                  color: serviceColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: serviceColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isFood ? 'Food' : 'Grocery',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: serviceColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            record.orderId,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelSmall.copyWith(
                              color: secondaryTextColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      record.businessName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: primaryTextColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatCompletedAt(record.completedAt),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '+€${record.deliveryEarning.toStringAsFixed(2)}',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: (record.wasCashPayment
                              ? AppColors.warning
                              : AppColors.info)
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      record.paymentMethodLabel,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: record.wasCashPayment
                            ? AppColors.warning
                            : AppColors.info,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: borderColor),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.person_outline_rounded,
                size: 16,
                color: secondaryTextColor,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  record.customerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: primaryTextColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (record.wasCashPayment) ...[
                Text(
                  'Cash: €${record.cashCollected.toStringAsFixed(2)}',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.warning,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyHistoryState extends StatelessWidget {
  const _EmptyHistoryState({
    required this.isDark,
    required this.isFiltered,
  });

  final bool isDark;
  final bool isFiltered;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: AppColors.primaryGold.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.history_rounded,
              color: AppColors.primaryGold,
              size: 32,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isFiltered ? 'No matching deliveries' : 'No completed deliveries yet',
            style: AppTextStyles.titleMedium.copyWith(
              color:
                  isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isFiltered
                ? 'Try selecting a different filter above.'
                : 'Completed Food & Grocery deliveries will appear here.',
            textAlign: TextAlign.center,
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

class _HistoryErrorCard extends StatelessWidget {
  const _HistoryErrorCard({
    required this.isDark,
    required this.message,
  });

  final bool isDark;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.error.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark
                    ? AppColors.textPrimary
                    : AppColors.textPrimaryLight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
