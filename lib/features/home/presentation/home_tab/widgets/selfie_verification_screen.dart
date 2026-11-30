import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../../core/providers/dio_provider.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';

class SelfieVerificationScreen extends ConsumerStatefulWidget {
  final VoidCallback onVerified;

  const SelfieVerificationScreen({super.key, required this.onVerified});

  @override
  ConsumerState<SelfieVerificationScreen> createState() =>
      _SelfieVerificationScreenState();
}

class _SelfieVerificationScreenState extends ConsumerState<SelfieVerificationScreen> {
  XFile? _capturedImage;
  bool _isSubmitting = false;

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
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark 
          ? AppColors.backgroundPrimary 
          : Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Column(
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.textMuted.withOpacity(0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),
          // Title
          Text(
            'Selfie Verification',
            style: AppTextStyles.headlineMedium.copyWith(
                color: Theme.of(context).textTheme.headlineMedium?.color,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Take a selfie to verify your identity before going online',
            style: AppTextStyles.bodyMedium.copyWith(
              color: Theme.of(context).textTheme.bodyMedium?.color,
            ),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          // Image preview area
          Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
                color: Theme.of(context).colorScheme.surface,
              border: Border.all(
                color: AppColors.primaryGold.withOpacity(0.3),
                width: 3,
              ),
            ),
            child: ClipOval(
              child: _capturedImage != null
                  ? Image.file(
                      File(_capturedImage!.path),
                      fit: BoxFit.cover,
                      width: 200,
                      height: 200,
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.camera_alt_rounded,
                          size: 48,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No photo',
                          style: AppTextStyles.bodySmall.copyWith(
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
                    height: 52,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: Theme.of(context).textTheme.bodyMedium?.color ?? Colors.grey,
                        width: 1.5,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        _capturedImage == null ? 'Cancel' : 'Retake',
                        style: AppTextStyles.titleMedium.copyWith(
                          color: Theme.of(context).textTheme.bodyMedium?.color ?? Colors.grey,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              
              // Right Button (Take Selfie or Submit)
              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: _capturedImage == null
                      ? _takeSelfie
                      : (_isSubmitting ? null : _submit),
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.primaryGold,
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: Center(
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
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
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Text(
                                  _capturedImage == null ? 'Take Selfie' : 'Submit',
                                  style: AppTextStyles.titleMedium.copyWith(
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
    );
  }
}

