import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../providers/driver_compliance_provider.dart';

class DriverComplianceBanner extends ConsumerWidget {
  const DriverComplianceBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final compliance = ref.watch(driverComplianceProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (compliance.hasExpiredDocuments) {
      return _BannerCard(
        icon: Icons.description_outlined,
        accentColor: const Color(0xFFE53935),
        title: 'Document Expired',
        subtitle:
            '${compliance.expiredDocumentsMessage}\n\nGo to Account → Driver Profile → Verification Documents to re-upload.',
        isDark: isDark,
      );
    }

    if (compliance.restRequired && compliance.restRemainingSeconds > 0) {
      final resumeText = compliance.restUntil != null
          ? 'You can resume work at:\n${DriverComplianceNotifier.formatResumeDateTime(compliance.restUntil!)} (${DriverComplianceNotifier.formatCountdown(compliance.restRemainingSeconds)})'
          : 'You can resume work in ${DriverComplianceNotifier.formatCountdown(compliance.restRemainingSeconds)}.';
      return _BannerCard(
        icon: Icons.nightlight_round,
        accentColor: const Color(0xFFE53935),
        title: 'Rest Period Active',
        subtitle: resumeText,
        isDark: isDark,
      );
    }

    if (compliance.breakPendingStart) {
      return _BannerCard(
        icon: Icons.coffee_rounded,
        accentColor: const Color(0xFFF59E0B),
        title: 'Mandatory Rest Break',
        subtitle:
            'You have completed six hours of paid driving. A minimum 30-minute break is required.\n\nThe regulation states that the driver should spend this break outside the vehicle when it can be parked safely and legally.',
        isDark: isDark,
        action: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: compliance.isStartingBreak
                ? null
                : () => ref
                    .read(driverComplianceProvider.notifier)
                    .startMandatoryBreak(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGold,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: compliance.isStartingBreak
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(
                    'Start 30-Minute Break',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
          ),
        ),
      );
    }

    if (compliance.breakRequired && compliance.breakRemainingSeconds > 0) {
      return _BannerCard(
        icon: Icons.coffee_rounded,
        accentColor: const Color(0xFFF59E0B),
        title: 'Mandatory Rest Break Active',
        subtitle:
            '30-minute break in progress. You can resume work in ${DriverComplianceNotifier.formatCountdown(compliance.breakRemainingSeconds)}.',
        isDark: isDark,
      );
    }

    if (compliance.pendingOfflineReason != null) {
      return _BannerCard(
        icon: Icons.schedule_rounded,
        accentColor: const Color(0xFFF59E0B),
        title: 'Auto-Offline After Current Job',
        subtitle:
            'A driving-hour limit was reached. Finish your current trip safely — new bookings are paused.',
        isDark: isDark,
      );
    }

    if (compliance.approaching12hWarning && compliance.isOnline) {
      return _BannerCard(
        icon: Icons.warning_amber_rounded,
        accentColor: const Color(0xFFF59E0B),
        title: 'Approaching Daily Driving Limit',
        subtitle:
            'Warning: ${DriverComplianceNotifier.formatCountdown(compliance.remainingTo12hSeconds)} remaining before your mandatory 8-hour rest.',
        isDark: isDark,
      );
    }

    if (!compliance.isOnline && compliance.requireFreshSelfie) {
      return _BannerCard(
        icon: Icons.verified_user_outlined,
        accentColor: AppColors.primaryGold,
        title: 'Identity Re-verification Required',
        subtitle:
            'Please park safely and complete live selfie verification before continuing.',
        isDark: isDark,
      );
    }

    if (compliance.isOnline) {
      final text = compliance.paidJourneyActive
          ? '3h Face Check in ${DriverComplianceNotifier.formatCountdown(compliance.remainingTo3hSeconds)}  •  Daily Limit in ${DriverComplianceNotifier.formatCountdown(compliance.remainingTo12hSeconds)}'
          : 'Online  •  Driving timer starts on your first paid journey';
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: (isDark ? const Color(0xFF141821) : Colors.white)
              .withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.primaryGold.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.timer_outlined,
              size: 16,
              color: AppColors.primaryGold,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: AppTextStyles.bodySmall.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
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

    return const SizedBox.shrink();
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.isDark,
    this.action,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final bool isDark;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? accentColor.withValues(alpha: 0.16)
            : accentColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: accentColor, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? AppColors.textPrimary
                            : AppColors.textPrimaryLight,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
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
          if (action != null) ...[
            const SizedBox(height: 10),
            action!,
          ],
        ],
      ),
    );
  }
}

void showComplianceAlertDialog(
  BuildContext context,
  WidgetRef ref,
  ComplianceAlert alert,
) {
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogCtx) => AlertDialog(
      title: Text(alert.title),
      content: Text(alert.message),
      actions: [
        ElevatedButton(
          onPressed: () {
            ref.read(driverComplianceProvider.notifier).clearAlert();
            Navigator.of(dialogCtx).pop();
          },
          child: const Text('OK'),
        ),
      ],
    ),
  );
}
