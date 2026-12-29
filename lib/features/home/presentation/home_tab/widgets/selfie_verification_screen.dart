import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../../core/providers/dio_provider.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../partner_services/domain/models/partner_service_type.dart';

class SelfieVerificationScreen extends ConsumerStatefulWidget {
  final VoidCallback onVerified;
  final VoidCallback? onSubmittedPending;
  final bool showServiceSelection;
  final Set<PartnerServiceType>? initialSelectedServices;
  final List<PartnerServiceType>? availableServices;
  final Future<void> Function(Set<PartnerServiceType> selected)?
      onServicesConfirmed;

  const SelfieVerificationScreen({
    super.key,
    required this.onVerified,
    this.onSubmittedPending,
    this.showServiceSelection = false,
    this.initialSelectedServices,
    this.availableServices,
    this.onServicesConfirmed,
  });

  @override
  ConsumerState<SelfieVerificationScreen> createState() =>
      _SelfieVerificationScreenState();
}

class _SelfieVerificationScreenState extends ConsumerState<SelfieVerificationScreen> {
  XFile? _capturedImage;
  bool _isSubmitting = false;
  late Set<PartnerServiceType> _selectedServices;

  @override
  void initState() {
    super.initState();
    _selectedServices = Set<PartnerServiceType>.from(
      widget.initialSelectedServices ??
          const {
            PartnerServiceType.foodDelivery,
            PartnerServiceType.groceryDelivery,
          },
    );
  }

  void _toggleService(PartnerServiceType service) {
    final next = Set<PartnerServiceType>.from(_selectedServices);
    if (next.contains(service)) {
      if (next.length <= 1) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Select at least one service (Food or Grocery).'),
            ),
          );
        return;
      }
      next.remove(service);
    } else {
      next.add(service);
    }
    setState(() => _selectedServices = next);
  }

  Future<void> _takeSelfie() async {
    final picker = ImagePicker();
    try {
      final image = await picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 400,
        maxHeight: 400,
        imageQuality: 50,
      );
      if (image != null && mounted) {
        setState(() => _capturedImage = image);
      }
    } catch (e) {
      debugPrint('Failed to capture selfie: $e');
    }
  }



  Future<void> _submit() async {
    if (_capturedImage == null) return;
    setState(() => _isSubmitting = true);

    try {
      if (widget.showServiceSelection && widget.onServicesConfirmed != null) {
        await widget.onServicesConfirmed!(_selectedServices);
      }
      final dio = ref.read(dioProvider);
      final formData = FormData.fromMap({
        'selfie': await MultipartFile.fromFile(
          _capturedImage!.path,
          filename: 'selfie.jpg',
        ),
      });
      final response = await dio.post(
        '/drivers/me/verify-selfie',
        data: formData,
        options: Options(
          sendTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
        ),
      );

      final data = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{};
      final passed = data['passed'] == true;
      final serverMessage = data['message'] as String? ??
          'Selfie submitted for admin verification. You will be notified and placed online once approved.';

      if (!mounted) return;
      setState(() => _isSubmitting = false);
      Navigator.of(context).pop();

      if (passed) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Color(0xFF1A1A2E), size: 20),
                SizedBox(width: 8),
                Text('Selfie verified successfully', style: TextStyle(color: Color(0xFF1A1A2E))),
              ],
            ),
            backgroundColor: const Color(0xFFFACC15),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            duration: const Duration(seconds: 2),
          ),
        );
        widget.onVerified();
      } else {
        widget.onSubmittedPending?.call();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.hourglass_top_rounded, color: Color(0xFF1A1A2E), size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    serverMessage,
                    style: const TextStyle(color: Color(0xFF1A1A2E), fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFFFACC15),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to upload selfie: ${e.toString()}'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height *
          (widget.showServiceSelection ? 0.68 : 0.58),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppColors.backgroundPrimary
            : Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // Handle bar
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.textMuted.withOpacity(0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            // Title
            Text(
              'Selfie Verification',
              style: AppTextStyles.titleLarge.copyWith(
                fontSize: 20,
                color: Theme.of(context).textTheme.headlineMedium?.color,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Take a selfie to verify your identity before going online',
                maxLines: 1,
                style: AppTextStyles.bodySmall.copyWith(
                  fontSize: 12.5,
                  color: Theme.of(context).textTheme.bodyMedium?.color,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            if (widget.showServiceSelection) ...[
              const SizedBox(height: 14),
              Center(
                child: Text(
                  'Receive orders for (select one or both)',
                  style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).textTheme.bodyMedium?.color,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (widget.availableServices == null ||
                      widget.availableServices!
                          .contains(PartnerServiceType.foodDelivery))
                    Expanded(
                      child: _SelfieServiceChip(
                        label: 'Food',
                        icon: Icons.restaurant_rounded,
                        selected: _selectedServices
                            .contains(PartnerServiceType.foodDelivery),
                        onTap: () =>
                            _toggleService(PartnerServiceType.foodDelivery),
                      ),
                    ),
                  if ((widget.availableServices == null ||
                          widget.availableServices!
                              .contains(PartnerServiceType.foodDelivery)) &&
                      (widget.availableServices == null ||
                          widget.availableServices!
                              .contains(PartnerServiceType.groceryDelivery)))
                    const SizedBox(width: 10),
                  if (widget.availableServices == null ||
                      widget.availableServices!
                          .contains(PartnerServiceType.groceryDelivery))
                    Expanded(
                      child: _SelfieServiceChip(
                        label: 'Grocery',
                        icon: Icons.shopping_basket_rounded,
                        selected: _selectedServices
                            .contains(PartnerServiceType.groceryDelivery),
                        onTap: () =>
                            _toggleService(PartnerServiceType.groceryDelivery),
                      ),
                    ),
                ],
              ),
            ],
            const Spacer(),
            // Image preview area
            Container(
              width: 164,
              height: 164,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Theme.of(context).colorScheme.surface,
                border: Border.all(
                  color: AppColors.primaryGold.withOpacity(0.35),
                  width: 2.5,
                ),
              ),
              child: ClipOval(
                child: _capturedImage != null
                    ? Image.file(
                        File(_capturedImage!.path),
                        fit: BoxFit.cover,
                        width: 164,
                        height: 164,
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.camera_alt_rounded,
                            size: 40,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'No photo',
                            style: AppTextStyles.bodySmall.copyWith(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const Spacer(),
            // Buttons Row
            Row(
              children: [
                // Left Button (Cancel or Retake)
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      if (_capturedImage == null) {
                        Navigator.pop(context);
                      } else {
                        setState(() => _capturedImage = null);
                      }
                    },
                    child: Container(
                      height: 38,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(19),
                        border: Border.all(
                          color: Theme.of(context).textTheme.bodyMedium?.color ??
                              Colors.grey,
                          width: 1.2,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          _capturedImage == null ? 'Cancel' : 'Retake',
                          style: AppTextStyles.titleSmall.copyWith(
                            fontSize: 13,
                            color:
                                Theme.of(context).textTheme.bodyMedium?.color ??
                                    Colors.grey,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // Right Button (Take Selfie or Submit)
                Expanded(
                  flex: 2,
                  child: GestureDetector(
                    onTap: _capturedImage == null
                        ? _takeSelfie
                        : (_isSubmitting ? null : _submit),
                    child: Container(
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.primaryGold,
                        borderRadius: BorderRadius.circular(19),
                      ),
                      child: Center(
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.backgroundDark,
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (_capturedImage == null) ...[
                                    const Icon(
                                      Icons.camera_alt,
                                      color: AppColors.backgroundDark,
                                      size: 16,
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  Text(
                                    _capturedImage == null
                                        ? 'Take Selfie'
                                        : 'Submit',
                                    style: AppTextStyles.titleSmall.copyWith(
                                      fontSize: 13,
                                      color: AppColors.backgroundDark,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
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
      ),
    );
  }
}

class _SelfieServiceChip extends StatelessWidget {
  const _SelfieServiceChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryGold
              : (isDark ? const Color(0xFF1F2430) : const Color(0xFFF3F4F6)),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? AppColors.primaryGold
                : (isDark ? const Color(0xFF27272A) : const Color(0xFFE5E7EB)),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected
                  ? const Color(0xFF04213C)
                  : (isDark ? AppColors.textSecondary : AppColors.textSecondaryLight),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected
                    ? const Color(0xFF04213C)
                    : (isDark ? AppColors.textSecondary : AppColors.textSecondaryLight),
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 14,
              color: selected
                  ? const Color(0xFF04213C)
                  : (isDark ? AppColors.textMuted : AppColors.textSecondaryLight),
            ),
          ],
        ),
      ),
    );
  }
}

