import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import 'providers/registration_provider.dart';
import 'widgets/country_code_picker.dart';
import 'widgets/otp_input_field.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/utils/snackbar_utils.dart';
import '../domain/models/country_code.dart';
import '../../partner_services/domain/models/partner_service_type.dart';

class _CapitalizeWordsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;
    final buffer = StringBuffer();
    var capitalizeNext = true;
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      if (capitalizeNext && RegExp(r'[a-zA-Z]').hasMatch(ch)) {
        buffer.write(ch.toUpperCase());
        capitalizeNext = false;
      } else {
        buffer.write(ch);
        capitalizeNext = ch == ' ';
      }
    }
    return newValue.copyWith(text: buffer.toString(), selection: newValue.selection);
  }
}

class _UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}

class RegistrationScreen extends ConsumerStatefulWidget {
  const RegistrationScreen({super.key});

  @override
  ConsumerState<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends ConsumerState<RegistrationScreen> {
  final _picker = ImagePicker();

  // Step 0: OTP Verification
  late final TextEditingController _otpController;
  final _otpKey = GlobalKey<OtpInputFieldState>();

  // Step 2: Identity & Contact Info
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _dobController;
  late final TextEditingController _nationalityController;
  late final TextEditingController _nationalIdController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _homeAddressController;
  late final TextEditingController _emergencyContactNameController;
  late final TextEditingController _emergencyContactPhoneController;
  late final TextEditingController _vehicleNumberController;
  late final TextEditingController _vehicleMakeController;
  late final TextEditingController _vehicleModelController;

  // Individual Cab Vehicle Controllers
  late final TextEditingController _cabMakeController;
  late final TextEditingController _cabModelController;
  late final TextEditingController _cabYearController;
  late final TextEditingController _cabColorController;
  late final TextEditingController _cabPlateController;
  late final TextEditingController _cabSeatsController;
  late final TextEditingController _cabInsurancePolicyController;
  late final TextEditingController _operatorLicenceNumberController;
  late final TextEditingController _operatorLicenceIssueDateController;
  late final TextEditingController _operatorLicenceExpiryDateController;
  late final TextEditingController _publicLiabilityPolicyController;
  late final TextEditingController _publicLiabilityProviderController;
  late final TextEditingController _publicLiabilityIssueDateController;
  late final TextEditingController _publicLiabilityExpiryDateController;
  late final TextEditingController _publicLiabilityCoverageController;

  // Step 3: Credentials
  late final TextEditingController _licenseNumberController;
  late final TextEditingController _licenseCategoryController;
  late final TextEditingController _licenseIssueDateController;
  late final TextEditingController _licenseExpiryDateController;
  late final TextEditingController _licenseIssuingCountryController;
  late final TextEditingController _cpcNumberController;
  late final TextEditingController _taxiPhvLicenseController;

  CountryCode _selectedCountry = supportedCountryCodes.first;
  CountryCode _selectedEmergencyCountry = supportedCountryCodes.first;

  @override
  void initState() {
    super.initState();
    _otpController = TextEditingController();

    _firstNameController = TextEditingController();
    _lastNameController = TextEditingController();
    _dobController = TextEditingController();
    _nationalityController = TextEditingController();
    _nationalIdController = TextEditingController();
    _emailController = TextEditingController();
    _phoneController = TextEditingController();
    _homeAddressController = TextEditingController();
    _emergencyContactNameController = TextEditingController();
    _emergencyContactPhoneController = TextEditingController();

    _licenseNumberController = TextEditingController();
    _licenseCategoryController = TextEditingController();
    _licenseIssueDateController = TextEditingController();
    _licenseExpiryDateController = TextEditingController();
    _licenseIssuingCountryController = TextEditingController();
    _cpcNumberController = TextEditingController();
    _taxiPhvLicenseController = TextEditingController();

    _vehicleNumberController = TextEditingController();
    _vehicleMakeController = TextEditingController();
    _vehicleModelController = TextEditingController();
    _cabMakeController = TextEditingController();
    _cabModelController = TextEditingController();
    _cabYearController = TextEditingController();
    _cabColorController = TextEditingController();
    _cabPlateController = TextEditingController();
    _cabSeatsController = TextEditingController(text: '4');
    _cabInsurancePolicyController = TextEditingController();
    _operatorLicenceNumberController = TextEditingController();
    _operatorLicenceIssueDateController = TextEditingController();
    _operatorLicenceExpiryDateController = TextEditingController();
    _publicLiabilityPolicyController = TextEditingController();
    _publicLiabilityProviderController = TextEditingController();
    _publicLiabilityIssueDateController = TextEditingController();
    _publicLiabilityExpiryDateController = TextEditingController();
    _publicLiabilityCoverageController = TextEditingController();
  }

  @override
  void dispose() {
    _otpController.dispose();

    _firstNameController.dispose();
    _lastNameController.dispose();
    _dobController.dispose();
    _nationalityController.dispose();
    _nationalIdController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _homeAddressController.dispose();
    _emergencyContactNameController.dispose();
    _emergencyContactPhoneController.dispose();

    _licenseNumberController.dispose();
    _licenseCategoryController.dispose();
    _licenseIssueDateController.dispose();
    _licenseExpiryDateController.dispose();
    _licenseIssuingCountryController.dispose();
    _cpcNumberController.dispose();
    _taxiPhvLicenseController.dispose();

    _vehicleNumberController.dispose();
    _vehicleMakeController.dispose();
    _vehicleModelController.dispose();
    _cabMakeController.dispose();
    _cabModelController.dispose();
    _cabYearController.dispose();
    _cabColorController.dispose();
    _cabPlateController.dispose();
    _cabSeatsController.dispose();
    _cabInsurancePolicyController.dispose();
    _operatorLicenceNumberController.dispose();
    _operatorLicenceIssueDateController.dispose();
    _operatorLicenceExpiryDateController.dispose();
    _publicLiabilityPolicyController.dispose();
    _publicLiabilityProviderController.dispose();
    _publicLiabilityIssueDateController.dispose();
    _publicLiabilityExpiryDateController.dispose();
    _publicLiabilityCoverageController.dispose();
    super.dispose();
  }

  bool _hasCabService(RegistrationState state) {
    return state.request.selectedServices.contains(
      PartnerServiceType.cabBooking.apiValue,
    );
  }

  int _totalStepsFor(RegistrationState state) {
    return _hasCabService(state) ? 6 : 5;
  }

  int _validationStepFor(
    int visibleStep,
    RegistrationState state,
  ) {
    if (_hasCabService(state)) {
      switch (visibleStep) {
        case 0:
          return 0;
        case 1:
          return 1;
        case 2:
          return 2;
        case 3:
          return 3;
        case 4:
          return 5;
        default:
          return -1;
      }
    }

    switch (visibleStep) {
      case 0:
        return 0;
      case 1:
        return 1;
      case 2:
        return 3;
      case 3:
        return 5;
      default:
        return -1;
    }
  }

  void _showCountryPicker() {
    CountryCodePicker.show(
      context,
      selected: _selectedCountry,
      onSelected: (country) {
        setState(() {
          _selectedCountry = country;
        });
        ref
            .read(registrationProvider.notifier)
            .setPhoneNumber(country.dialCode + _phoneController.text);
      },
    );
  }

  void _showEmergencyCountryPicker() {
    CountryCodePicker.show(
      context,
      selected: _selectedEmergencyCountry,
      onSelected: (country) {
        setState(() {
          _selectedEmergencyCountry = country;
        });
        ref.read(registrationProvider.notifier).setEmergencyContactPhone(
            country.dialCode + _emergencyContactPhoneController.text);
      },
    );
  }

  void _showUploadSourceSheet({
    required String title,
    required Function(String path) onPicked,
    bool allowFiles = true,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Material(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(title,
                      style: AppTextStyles.titleMedium
                          .copyWith(fontWeight: FontWeight.bold)),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGold.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.camera_alt_rounded,
                      color: AppColors.primaryGold),
                ),
                title:
                    const Text('Take a Photo', style: AppTextStyles.titleSmall),
                subtitle: const Text(
                    'Capture document scan using device camera',
                    style: TextStyle(fontSize: 12)),
                onTap: () async {
                  Navigator.pop(context);
                  final XFile? photo = await _picker.pickImage(
                      source: ImageSource.camera,
                      maxWidth: 400,
                      maxHeight: 400,
                      imageQuality: 50);
                  if (photo != null) {
                    final file = File(photo.path);
                    final size = await file.length();
                    if (size > 5 * 1024 * 1024) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content:
                                    Text('File size must be less than 5MB'),
                                backgroundColor: AppColors.error));
                      }
                      return;
                    }
                    onPicked(photo.path);
                  }
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGold.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.photo_library_rounded,
                      color: AppColors.primaryGold),
                ),
                title: const Text('Choose from Gallery',
                    style: AppTextStyles.titleSmall),
                subtitle: const Text('Select a pre-existing photo or scan',
                    style: TextStyle(fontSize: 12)),
                onTap: () async {
                  Navigator.pop(context);
                  final XFile? photo = await _picker.pickImage(
                      source: ImageSource.gallery,
                      maxWidth: 400,
                      maxHeight: 400,
                      imageQuality: 50);
                  if (photo != null) {
                    final file = File(photo.path);
                    final size = await file.length();
                    if (size > 5 * 1024 * 1024) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content:
                                    Text('File size must be less than 5MB'),
                                backgroundColor: AppColors.error));
                      }
                      return;
                    }
                    onPicked(photo.path);
                  }
                },
              ),
              if (allowFiles) ...[
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGold.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.picture_as_pdf_rounded,
                        color: AppColors.primaryGold),
                  ),
                  title: const Text('Upload PDF / Document File',
                      style: AppTextStyles.titleSmall),
                  subtitle: const Text(
                      'Select a PDF, DOCX, or text file from device storage',
                      style: TextStyle(fontSize: 12)),
                  onTap: () async {
                    Navigator.pop(context);
                    try {
                      FilePickerResult? result =
                          await FilePicker.platform.pickFiles(
                        type: FileType.custom,
                        allowedExtensions: [
                          'pdf',
                          'doc',
                          'docx',
                          'jpg',
                          'jpeg',
                          'png'
                        ],
                      );
                      if (result != null && result.files.single.path != null) {
                        final file = File(result.files.single.path!);
                        final size = await file.length();
                        if (size > 5 * 1024 * 1024) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content:
                                        Text('File size must be less than 5MB'),
                                    backgroundColor: AppColors.error));
                          }
                          return;
                        }
                        onPicked(result.files.single.path!);
                      }
                    } catch (e) {
                      debugPrint('Error picking file: $e');
                    }
                  },
                ),
              ],
              const SizedBox(height: 20),
            ],
          ),
          ),
        );
      },
    );
  }

  Future<void> _selectDate(BuildContext context, String fieldType) async {
    String currentValue = '';
    if (fieldType == 'dob')
      currentValue = _dobController.text;
    else if (fieldType == 'licenseIssue')
      currentValue = _licenseIssueDateController.text;
    else if (fieldType == 'licenseExpiry')
      currentValue = _licenseExpiryDateController.text;
    else if (fieldType == 'operatorLicenceIssue')
      currentValue = _operatorLicenceIssueDateController.text;
    else if (fieldType == 'operatorLicenceExpiry')
      currentValue = _operatorLicenceExpiryDateController.text;
    else if (fieldType == 'publicLiabilityIssue')
      currentValue = _publicLiabilityIssueDateController.text;
    else if (fieldType == 'publicLiabilityExpiry')
      currentValue = _publicLiabilityExpiryDateController.text;

    DateTime initialDate = DateTime.now();
    if (currentValue.isNotEmpty) {
      final dmyParts = currentValue.contains('/')
          ? currentValue.split('/')
          : currentValue.split('-');
      if (dmyParts.length == 3 && dmyParts[0].length == 2 && dmyParts[2].length == 4) {
        final day = int.tryParse(dmyParts[0]);
        final month = int.tryParse(dmyParts[1]);
        final year = int.tryParse(dmyParts[2]);
        if (day != null && month != null && year != null) {
          initialDate = DateTime(year, month, day);
        }
      } else {
        final parsed = DateTime.tryParse(currentValue);
        if (parsed != null) {
          initialDate = parsed;
        }
      }
    }

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1940),
      lastDate: DateTime(2040),
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDark
                ? const ColorScheme.dark(
                    primary: AppColors.primaryGold,
                    onPrimary: Colors.black,
                    surface: Color(0xFF1E2124),
                    onSurface: Colors.white,
                  )
                : const ColorScheme.light(
                    primary: AppColors.primaryGold,
                    onPrimary: Colors.white,
                    surface: Colors.white,
                    onSurface: Colors.black87,
                  ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      final day = picked.day.toString().padLeft(2, '0');
      final month = picked.month.toString().padLeft(2, '0');
      final year = picked.year.toString();
      final displayFormatted = '$day-$month-$year';
      final slashFormatted = '$day/$month/$year';
      final apiFormatted = '$year-$month-$day';
      final notifier = ref.read(registrationProvider.notifier);
      setState(() {
        if (fieldType == 'dob') {
          _dobController.text = displayFormatted;
          notifier.setDateOfBirth(apiFormatted);
        } else if (fieldType == 'licenseIssue') {
          _licenseIssueDateController.text = displayFormatted;
          notifier.setLicenseIssueDate(apiFormatted);
        } else if (fieldType == 'licenseExpiry') {
          _licenseExpiryDateController.text = displayFormatted;
          notifier.setLicenseExpiryDate(apiFormatted);
        } else if (fieldType == 'operatorLicenceIssue') {
          _operatorLicenceIssueDateController.text = slashFormatted;
          notifier.setOperatorLicenceIssueDate(slashFormatted);
        } else if (fieldType == 'operatorLicenceExpiry') {
          _operatorLicenceExpiryDateController.text = slashFormatted;
          notifier.setOperatorLicenceExpiryDate(slashFormatted);
        } else if (fieldType == 'publicLiabilityIssue') {
          _publicLiabilityIssueDateController.text = slashFormatted;
          notifier.setPublicLiabilityIssueDate(slashFormatted);
        } else if (fieldType == 'publicLiabilityExpiry') {
          _publicLiabilityExpiryDateController.text = slashFormatted;
          notifier.setPublicLiabilityExpiryDate(slashFormatted);
        }
      });
    }
  }

  String _getStepTitle(
    int step,
    RegistrationState state,
  ) {
    if (_hasCabService(state)) {
      switch (step) {
        case 0:
          return 'OTP Verification';
        case 1:
          return 'Services Selection';
        case 2:
          return 'Vehicle Arrangement';
        case 3:
          return 'Personal Details';
        case 4:
          return 'Documents';
        case 5:
          return 'Confirmation';
        default:
          return '';
      }
    }

    switch (step) {
      case 0:
        return 'OTP Verification';
      case 1:
        return 'Services Selection';
      case 2:
        return 'Personal Details';
      case 3:
        return 'Documents';
      case 4:
        return 'Confirmation';
      default:
        return '';
    }
  }

  Future<void> _handleBack(
      RegistrationState state, RegistrationNotifier notifier) async {
    if (state.currentStep > 0) {
      notifier.setStep(state.currentStep - 1);
    } else {
      if (state.isOtpSent) {
        final shouldExit = await _showExitConfirmationDialog();
        if (shouldExit == true) {
          notifier.resetOtp();
          if (mounted) {
            context.go(RouteNames.welcome);
          }
        }
      } else {
        if (mounted) {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(RouteNames.welcome);
          }
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(registrationProvider);
    final notifier = ref.read(registrationProvider.notifier);
    final totalSteps = _totalStepsFor(state);

    final isButtonEnabled = () {
      if (state.isLoading) return false;
      if (state.currentStep == 0) {
        if (!state.isOtpSent) {
          return _phoneController.text.trim().length >= 8;
        } else if (!state.isOtpVerified) {
          return _otpController.text.trim().length == 6;
        }
      }

      if (state.currentStep == 1) {
        return state.request.selectedServices.isNotEmpty;
      }

      return true;
    }();

    ref.listen<RegistrationState>(registrationProvider, (previous, next) {
      if (next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage) {
        if (next.currentStep == 0 && next.isOtpSent && !next.isOtpVerified) {
          _otpKey.currentState?.shake();
        }
      }
    });

    return PopScope(
        canPop: false,
        onPopInvoked: (didPop) async {
          if (didPop) return;
          await _handleBack(state, notifier);
        },
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text(
              _getStepTitle(state.currentStep, state),
              style: AppTextStyles.titleMedium,
            ),
            centerTitle: true,
            elevation: 0,
            backgroundColor: Colors.transparent,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
              onPressed: () => _handleBack(state, notifier),
            ),
          ),
          body: Column(
            children: [
              // Step progress indicator bar
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Step ${state.currentStep + 1} of $totalSteps',
                            style: AppTextStyles.titleSmall
                                .copyWith(color: AppColors.primaryGold)),
                        Text(
                          _getStepTitle(state.currentStep, state),
                          style: AppTextStyles.bodyMedium
                              .copyWith(color: AppColors.textMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: List.generate(totalSteps, (index) {
                        return Expanded(
                          child: Container(
                            height: 6,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color: index <= state.currentStep
                                  ? AppColors.primaryGold
                                  : AppColors.textMuted.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: _buildStep(state.currentStep, state, notifier),
                  ),
                ),
              ),

              // Bottom Navigation Buttons
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    if (state.errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline_rounded,
                                  color: Colors.redAccent),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  state.errorMessage!,
                                  style: AppTextStyles.bodyMedium
                                      .copyWith(color: Colors.redAccent),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                          backgroundColor: isButtonEnabled
                              ? AppColors.primaryGold
                              : AppColors.primaryGold.withOpacity(0.3),
                          foregroundColor: Colors.black,
                        ),
                        onPressed: isButtonEnabled
                            ? () => _handleContinue(state, notifier)
                            : null,
                        child: state.isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.black)
                            : Text(
                                _getButtonText(state, totalSteps),
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ));
  }

  String _getButtonText(RegistrationState state, int totalSteps) {
    if (state.currentStep == 0) {
      if (!state.isOtpSent) return 'Send Verification Code';
      if (!state.isOtpVerified) return 'Verify Code';
      return 'Continue';
    }
    return state.currentStep < totalSteps - 1
        ? 'Continue'
        : 'Submit Registration';
  }

  Future<void> _handleContinue(
      RegistrationState state, RegistrationNotifier notifier) async {
    // 1. Validation and action for Step 0 (OTP)
    if (state.currentStep == 0) {
      if (_phoneController.text.trim().isEmpty) {
        _showError('Please enter your phone number');
        return;
      }
      if (!state.isOtpSent) {
        final phone = _selectedCountry.dialCode + _phoneController.text.trim();
        final success = await notifier.sendRegisterOtp(phone);
        if (success && mounted) {
          SnackbarUtils.showSuccess(context, 'OTP sent successfully!');
        } else if (!success && mounted) {
          final errorMsg = ref.read(registrationProvider).errorMessage ??
              'Failed to send OTP';
          final isAlreadyRegistered =
              errorMsg.toLowerCase().contains('already registered') ||
                  errorMsg.toLowerCase().contains('pending approval');
          if (isAlreadyRegistered) {
            _showAlreadyRegisteredDialog();
          }
        }
        return;
      } else if (!state.isOtpVerified) {
        if (_otpController.text.trim().length < 6) {
          _showError('Please enter a valid 6-digit code');
          return;
        }
        final phone = _selectedCountry.dialCode + _phoneController.text.trim();
        final success =
            await notifier.verifyRegisterOtp(phone, _otpController.text.trim());
        if (success && mounted) {
          SnackbarUtils.showSuccess(context, 'Phone number verified!');
          notifier.setStep(1);
        }
        return;
      } else {
        notifier.setStep(1);
        return;
      }
    }

    // 2. Common step validation
    final validationStep = _validationStepFor(
      state.currentStep,
      state,
    );

    final error = validationStep < 0
        ? null
        : _validateStep(
            validationStep,
            state,
          );

    if (error != null) {
      _showError(error);
      return;
    }

    // 3. Move forward or submit
    final totalSteps = _totalStepsFor(state);
    if (state.currentStep < totalSteps - 1) {
      notifier.setStep(state.currentStep + 1);
    } else {
      final success = await notifier.register();
      if (success && mounted) {
        context.go(
          RouteNames.registrationStatus,
          extra: {
            'isFleet': state.request.driverType == 'FLEET',
            'phone': _selectedCountry.dialCode + _phoneController.text.trim(),
          },
        );
      } else if (!success && mounted) {
        final errorMsg = ref.read(registrationProvider).errorMessage ??
            'Registration failed';
        final lower = errorMsg.toLowerCase();
        final isAlreadyRegistered =
            (lower.contains('phone') && lower.contains('already registered')) ||
                lower.contains('pending approval');
        if (isAlreadyRegistered) {
          _showAlreadyRegisteredDialog();
        }
      }
    }
  }

  void _showAlreadyRegisteredDialog() {
    ref.read(registrationProvider.notifier).clearError();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.info_outline_rounded,
                color: AppColors.primaryGold, size: 28),
            const SizedBox(width: 10),
            Text('Already Registered',
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                )),
          ],
        ),
        content: Text(
          'You have already registered as a driver.\n\nPlease wait for your supplier to approve your account. You will receive a notification once approved.',
          style: TextStyle(
            color: isDark ? Colors.white70 : Colors.black87,
            height: 1.5,
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.go(RouteNames.welcome);
            },
            child: const Text('OK',
                style: TextStyle(
                    color: AppColors.primaryGold, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<bool?> _showExitConfirmationDialog() {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Exit Registration?'),
        content: const Text(
          'Are you sure you want to go back? Your OTP verification code will expire and you will need to request a new one.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Exit',
                style: TextStyle(
                    color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    SnackbarUtils.showError(context, message);
  }

  String? _validateStep(
    int step,
    RegistrationState state,
  ) {
    final isFleet = state.request.driverType == 'FLEET';
    final hasCabService = state.request.selectedServices.contains(
      PartnerServiceType.cabBooking.apiValue,
    );

    final hasDeliveryService = state.request.selectedServices.any(
      (service) =>
          service == PartnerServiceType.foodDelivery.apiValue ||
          service == PartnerServiceType.groceryDelivery.apiValue,
    );

    final deliveryVehicleType = state.request.vehicleType?.trim().toUpperCase();

    final requiresDrivingLicence = hasCabService ||
        (hasDeliveryService &&
            deliveryVehicleType != null &&
            deliveryVehicleType != 'BICYCLE');

    switch (step) {
      case 0: // OTP Verification
        if (!state.isOtpVerified) {
          return 'Please verify your phone number via OTP first';
        }
        break;

      case 1: // Service Selection
        if (state.request.selectedServices.isEmpty) {
          return 'Please select at least one service';
        }
        break;

      case 2: // Vehicle Arrangement
        if (state.request.driverType != 'FLEET' &&
            state.request.driverType != 'SELF_OWNED') {
          return 'Please choose your vehicle arrangement';
        }
        break;

      case 3: // Identity & Contact Details
        if (state.request.firstName.trim().isEmpty) {
          return 'Please enter your first name';
        }
        if (state.request.lastName.trim().isEmpty) {
          return 'Please enter your last name';
        }

        if (state.request.dateOfBirth == null ||
            state.request.dateOfBirth!.trim().isEmpty) {
          return 'Please select your Date of Birth';
        }

        if (state.request.nationality == null ||
            state.request.nationality!.trim().isEmpty) {
          return 'Please enter your Nationality';
        }

        if (state.request.nationalId == null ||
            state.request.nationalId!.trim().isEmpty) {
          return 'Please enter your Passport/National ID';
        }
        if (hasDeliveryService) {
          final vehicleType = state.request.vehicleType?.trim().toUpperCase();

          if (vehicleType == null || vehicleType.isEmpty) {
            return 'Please select your delivery vehicle type';
          }

          const allowedVehicleTypes = <String>{
            'MOTORCYCLE',
            'SCOOTER',
            'BICYCLE',
            'CAR',
          };

          if (!allowedVehicleTypes.contains(vehicleType)) {
            return 'Please select a valid delivery vehicle type';
          }

          if (state.request.vehicleMake == null ||
              state.request.vehicleMake!.trim().isEmpty) {
            return 'Please enter your delivery vehicle make';
          }

          if (state.request.vehicleModel == null ||
              state.request.vehicleModel!.trim().isEmpty) {
            return 'Please enter your delivery vehicle model';
          }

          if (vehicleType != 'BICYCLE') {
            final vehicleNumber =
                state.request.vehicleNumber?.trim().toUpperCase() ?? '';

            if (vehicleNumber.isEmpty) {
              return 'Please enter your delivery vehicle plate number';
            }

            if (!RegExp(r'^[A-Z0-9 -]{2,20}$').hasMatch(vehicleNumber)) {
              return 'Please enter a valid delivery vehicle plate number';
            }
          }
        }

        if (state.request.profileImagePath?.trim().isEmpty ?? true) {
          return 'Please upload your verification Profile Photo (Selfie)';
        }

        final email = state.request.email.trim().toLowerCase();

        if (email.isEmpty) {
          return 'Please enter your email address';
        }

        if (!RegExp(
          r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
        ).hasMatch(email)) {
          return 'Please enter a valid email address';
        }

        if (state.request.homeAddress == null ||
            state.request.homeAddress!.trim().isEmpty) {
          return 'Please enter your home address';
        }

        if (state.request.emergencyContactName == null ||
            state.request.emergencyContactName!.trim().isEmpty) {
          return 'Emergency contact name is required';
        }

        if (state.request.emergencyContactPhone == null ||
            state.request.emergencyContactPhone!.trim().isEmpty) {
          return 'Emergency contact phone number is required';
        }

        if (hasCabService && state.request.driverType == 'SELF_OWNED') {
          if (state.request.cabVehicleCategory == null ||
              state.request.cabVehicleCategory!.trim().isEmpty) {
            return 'Please select your cab vehicle category';
          }
          if (state.request.cabVehicleMake == null ||
              state.request.cabVehicleMake!.trim().isEmpty) {
            return 'Please enter your cab vehicle make';
          }
          if (state.request.cabVehicleModel == null ||
              state.request.cabVehicleModel!.trim().isEmpty) {
            return 'Please enter your cab vehicle model';
          }
          final yearStr = state.request.cabVehicleYear?.trim() ?? '';
          final yearInt = int.tryParse(yearStr);
          final maxYear = DateTime.now().year + 1;
          if (yearStr.isEmpty) {
            return 'Please enter your cab vehicle year';
          }
          if (yearInt == null || yearInt < 1990 || yearInt > maxYear) {
            return 'Please enter a valid vehicle year (1990-$maxYear)';
          }
          final seatsStr = state.request.cabVehicleSeats?.trim() ?? '';
          if (seatsStr.isNotEmpty) {
            final seatsInt = int.tryParse(seatsStr);
            if (seatsInt == null || seatsInt < 1 || seatsInt > 20) {
              return 'Please enter valid seat count (1-20)';
            }
          }
          if (state.request.cabVehicleColor == null ||
              state.request.cabVehicleColor!.trim().isEmpty) {
            return 'Please enter your cab vehicle color';
          }
          final cabPlate =
              state.request.cabVehiclePlateNumber?.trim().toUpperCase() ?? '';
          if (cabPlate.isEmpty) {
            return 'Please enter your cab license plate number';
          }
          if (!RegExp(r'^[A-Z0-9 -]{2,20}$').hasMatch(cabPlate)) {
            return 'Please enter a valid cab license plate number';
          }
          final complianceType = state.request.complianceDocType?.trim() ?? '';
          if (complianceType.isEmpty) {
            return 'Please select Operator Licence or Public Liability Insurance';
          }
          if (complianceType == 'OPERATOR_LICENSE') {
            if (state.request.operatorLicenceCategory == null ||
                state.request.operatorLicenceCategory!.trim().isEmpty) {
              return 'Please select your operator licence category';
            }
            if (state.request.operatorLicenceNumber == null ||
                state.request.operatorLicenceNumber!.trim().isEmpty) {
              return 'Please enter your operator licence number';
            }
            if (state.request.operatorLicenceIssueDate == null ||
                state.request.operatorLicenceIssueDate!.trim().isEmpty) {
              return 'Please select operator licence issue date';
            }
            if (state.request.operatorLicenceExpiryDate == null ||
                state.request.operatorLicenceExpiryDate!.trim().isEmpty) {
              return 'Please select operator licence expiry date';
            }
            if (state.request.operatorLicenceDocumentPath?.trim().isEmpty ??
                true) {
              return 'Please upload your Electronic Licence Copy';
            }
          } else if (complianceType == 'PUBLIC_LIABILITY_INSURANCE') {
            if (state.request.publicLiabilityPolicyNumber == null ||
                state.request.publicLiabilityPolicyNumber!.trim().isEmpty) {
              return 'Please enter your insurance policy number';
            }
            if (state.request.publicLiabilityProvider == null ||
                state.request.publicLiabilityProvider!.trim().isEmpty) {
              return 'Please enter your insurance provider';
            }
            if (state.request.publicLiabilityIssueDate == null ||
                state.request.publicLiabilityIssueDate!.trim().isEmpty) {
              return 'Please select insurance issue date';
            }
            if (state.request.publicLiabilityExpiryDate == null ||
                state.request.publicLiabilityExpiryDate!.trim().isEmpty) {
              return 'Please select insurance expiry date';
            }
            if (state.request.publicLiabilityCoverageType == null ||
                state.request.publicLiabilityCoverageType!.trim().isEmpty) {
              return 'Please enter your coverage type';
            }
          }
        }
        break;

      case 4: // Credentials & Documents
        if (requiresDrivingLicence) {
          if (state.request.licenseNumber == null ||
              state.request.licenseNumber!.trim().isEmpty) {
            return 'Please enter your driver licence number';
          }

          if (state.request.licenseCategory == null ||
              state.request.licenseCategory!.trim().isEmpty) {
            return 'Please select licence category';
          }

          if (state.request.licenseIssueDate == null ||
              state.request.licenseIssueDate!.trim().isEmpty) {
            return 'Please select licence issue date';
          }

          if (state.request.licenseExpiryDate == null ||
              state.request.licenseExpiryDate!.trim().isEmpty) {
            return 'Please select licence expiry date';
          }

          if (state.request.licenseIssuingCountry == null ||
              state.request.licenseIssuingCountry!.trim().isEmpty) {
            return 'Please enter licence issuing country';
          }

          if (state.request.drivingLicensePath?.trim().isEmpty ?? true) {
            return 'Please upload your primary Driving Licence scan';
          }

          if (state.request.drivingLicenseBackPath?.trim().isEmpty ?? true) {
            return 'Please upload your Driving Licence back scan';
          }
        }

        if (state.request.idCardDocumentPath?.trim().isEmpty ?? true) {
          return 'Please upload your Passport or National ID document';
        }

        if (state.request.proofOfAddressDocumentPath?.trim().isEmpty ?? true) {
          return 'Please upload your proof of address';
        }

        if (hasCabService) {
          if (state.request.cpcCertificateNumber == null ||
              state.request.cpcCertificateNumber!.trim().isEmpty) {
            return 'Please enter your CPC certificate number';
          }

          if (state.request.cpcDocumentPath?.trim().isEmpty ?? true) {
            return 'Please upload your Passenger Transport or Taxi Driver Permit';
          }

          if (state.request.policeConductDocumentPath?.trim().isEmpty ?? true) {
            return 'Please upload your Police Conduct Certificate';
          }

          if (state.request.medicalCertificateDocumentPath?.trim().isEmpty ??
              true) {
            return 'Please upload your Medical Fitness Certificate';
          }

          if (state.request.driverType == 'SELF_OWNED') {
            if (state.request.vehiclePhotoFrontPath?.trim().isEmpty ?? true) {
              return 'Please upload your vehicle front photo';
            }
            if (state.request.vehicleRegistrationDocumentPath?.trim().isEmpty ??
                true) {
              return 'Please upload your Vehicle Registration Certificate';
            }
            if (state.request.insuranceDocumentPath?.trim().isEmpty ?? true) {
              return 'Please upload your Vehicle Insurance Certificate';
            }
          }
        } else if (state.request.vehicleType?.toUpperCase() != 'BICYCLE') {
          if (state.request.vehiclePhotoFrontPath?.trim().isEmpty ?? true) {
            return 'Please upload your delivery vehicle front photo';
          }
          if (state.request.vehiclePhotoBackPath?.trim().isEmpty ?? true) {
            return 'Please upload your delivery vehicle back photo';
          }
        }

        break;
    }

    return null;
  }

  Widget _buildStep(
    int step,
    RegistrationState state,
    RegistrationNotifier notifier,
  ) {
    if (_hasCabService(state)) {
      switch (step) {
        case 0:
          return _buildOtpStep(state, notifier);
        case 1:
          return _buildServiceSelectionStep(state, notifier);
        case 2:
          return _buildVehicleArrangementStep(state, notifier);
        case 3:
          return _buildIdentityContactStep(state, notifier);
        case 4:
          return _buildCredentialsStep(state, notifier);
        case 5:
          return _buildConfirmationStep(state);
        default:
          return const SizedBox();
      }
    }

    switch (step) {
      case 0:
        return _buildOtpStep(state, notifier);
      case 1:
        return _buildServiceSelectionStep(state, notifier);
      case 2:
        return _buildIdentityContactStep(state, notifier);
      case 3:
        return _buildCredentialsStep(state, notifier);
      case 4:
        return _buildConfirmationStep(state);
      default:
        return const SizedBox();
    }
  }

  Widget _buildServiceSelectionStep(
    RegistrationState state,
    RegistrationNotifier notifier,
  ) {
    return Column(
      key: const ValueKey<String>('service-selection-step'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Choose your services',
          style: AppTextStyles.titleLarge.copyWith(
            color: AppColors.primaryGold,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 16),
        ...<({
          String title,
          String description,
          String imagePath,
          bool selected,
          VoidCallback onTap,
        })>[
          (
            title: 'Cab Booking',
            description: 'Accept and complete passenger trips',
            imagePath: 'assets/images/cab_booking.png',
            selected: state.request.selectedServices.contains(
              PartnerServiceType.cabBooking.apiValue,
            ),
            onTap: () => notifier.toggleSelectedService(
              PartnerServiceType.cabBooking.apiValue,
            ),
          ),
          (
            title: 'Food & Grocery',
            description: 'Deliver orders from restaurants and grocery stores',
            imagePath: 'assets/images/food_groceries.png',
            selected: state.request.selectedServices.contains(
                  PartnerServiceType.foodDelivery.apiValue,
                ) ||
                state.request.selectedServices.contains(
                  PartnerServiceType.groceryDelivery.apiValue,
                ),
            onTap: notifier.toggleFoodAndGroceryService,
          ),
        ].map((item) {
          final selected = item.selected;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: selected
                  ? AppColors.primaryGold.withOpacity(0.14)
                  : Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: item.onTap,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected
                          ? AppColors.primaryGold
                          : AppColors.textMuted.withOpacity(0.25),
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGold.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Image.asset(
                          item.imagePath,
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: AppTextStyles.titleSmall.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item.description,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        selected
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: selected
                            ? AppColors.primaryGold
                            : AppColors.textMuted,
                        size: 24,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
        Center(
          child: Text(
            'Select one service',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVehicleArrangementStep(
    RegistrationState state,
    RegistrationNotifier notifier,
  ) {
    Widget buildArrangementOption({
      required String value,
      required IconData icon,
      required String title,
    }) {
      final selected = state.request.driverType == value;

      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: selected
              ? AppColors.primaryGold.withOpacity(0.14)
              : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              notifier.setDriverType(value);
            },
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected
                      ? AppColors.primaryGold
                      : AppColors.textMuted.withOpacity(0.25),
                  width: selected ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primaryGold.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      icon,
                      size: 22,
                      color: AppColors.primaryGold,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: AppTextStyles.titleSmall.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color:
                        selected ? AppColors.primaryGold : AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      key: const ValueKey<String>('vehicle-arrangement-step'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Vehicle arrangement',
          style: AppTextStyles.titleLarge.copyWith(
            color: AppColors.primaryGold,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 16),
        buildArrangementOption(
          value: 'SELF_OWNED',
          icon: Icons.directions_car_filled_rounded,
          title: 'I use my own vehicle',
        ),
        buildArrangementOption(
          value: 'FLEET',
          icon: Icons.business_rounded,
          title: 'Fleet or operator vehicle',
        ),
      ],
    );
  }

  Widget _buildConfirmationStep(
    RegistrationState state,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget buildReviewRow({
      required String label,
      required String value,
    }) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 7,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: Text(
                label,
                style: AppTextStyles.bodySmall.copyWith(
                  fontSize: 12.5,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: AppTextStyles.bodySmall.copyWith(
                  fontSize: 13,
                  color: isDark
                      ? AppColors.textPrimary
                      : AppColors.textPrimaryLight,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    Widget buildLightDivider() => Divider(
          height: 1,
          thickness: 1,
          color: isDark ? Colors.white12 : Colors.grey.shade200,
        );

    Widget buildSectionCard({
      required String title,
      required IconData icon,
      required List<Widget> rows,
    }) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? Colors.white12 : Colors.grey.shade200,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: AppColors.primaryGold.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Icon(icon, size: 15, color: AppColors.primaryGold),
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: AppTextStyles.titleSmall.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppColors.textPrimary
                        : AppColors.textPrimaryLight,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            buildLightDivider(),
            ...rows,
          ],
        ),
      );
    }

    String formatCategoryLabel(String? raw) {
      switch ((raw ?? '').trim().toUpperCase()) {
        case 'GO':
          return 'Go';
        case 'STANDARD':
          return 'Standard';
        case 'COMFORT':
          return 'Comfort';
        case 'GREEN':
          return 'Green';
        case 'PRIME':
          return 'Prime';
        case 'PREMIUM_XL':
          return 'Premium XL';
        case 'VAN':
          return 'Van';
        case 'CHAUFFEUR':
          return 'Chauffeur';
        default:
          return (raw ?? '').trim().isEmpty ? 'Not selected' : raw!.trim();
      }
    }

    String formatFuelLabel(String? raw) {
      final clean = (raw ?? '').trim();
      if (clean.isEmpty) return 'Not selected';
      return '${clean[0].toUpperCase()}${clean.substring(1).toLowerCase()}';
    }

    final hasCabService = state.request.selectedServices.contains(
      PartnerServiceType.cabBooking.apiValue,
    );

    final hasDeliveryService = state.request.selectedServices.any(
      (service) =>
          service == PartnerServiceType.foodDelivery.apiValue ||
          service == PartnerServiceType.groceryDelivery.apiValue,
    );

    final selectedServiceNames = [
      if (hasCabService) 'Cab Booking',
      if (hasDeliveryService) 'Food & Grocery',
    ].join(', ');

    final cabVehicleArrangement = state.request.driverType == 'FLEET'
        ? 'Fleet or operator vehicle'
        : 'Own vehicle';

    final deliveryVehicleType = state.request.vehicleType?.trim().toUpperCase();

    String deliveryVehicleLabel;

    switch (deliveryVehicleType) {
      case 'MOTORCYCLE':
        deliveryVehicleLabel = 'Motorcycle';
        break;
      case 'SCOOTER':
        deliveryVehicleLabel = 'Scooter';
        break;
      case 'BICYCLE':
        deliveryVehicleLabel = 'Bicycle';
        break;
      default:
        deliveryVehicleLabel = 'Not selected';
    }

    final driverDocsCount = [
          state.request.profileImagePath,
          state.request.drivingLicensePath,
          state.request.drivingLicenseBackPath,
          state.request.idCardDocumentPath,
          state.request.cpcDocumentPath,
          state.request.policeConductDocumentPath,
          state.request.proofOfAddressDocumentPath,
          state.request.medicalCertificateDocumentPath,
          state.request.workPermitDocumentPath,
        ].where((p) => p != null && p.isNotEmpty).length +
        state.request.extraDocuments.length;

    final vehiclePhotosCount = [
      state.request.vehiclePhotoFrontPath,
      state.request.vehiclePhotoBackPath,
      state.request.vehiclePhotoSidePath,
      state.request.vehiclePhotoRightSidePath,
      state.request.vehiclePhotoInteriorPath,
    ].where((p) => p != null && p.isNotEmpty).length;

    final vehicleDocsCount = [
      state.request.vehicleRegistrationDocumentPath,
      state.request.insuranceDocumentPath,
      state.request.roadworthinessDocumentPath,
      state.request.taxiLicenseDocumentPath,
      if (state.request.complianceDocType == 'OPERATOR_LICENSE')
        state.request.operatorLicenceDocumentPath,
    ].where((p) => p != null && p.isNotEmpty).length;

    return Column(
      key: const ValueKey<String>('registration-confirmation-step'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Review your application',
          style: AppTextStyles.titleMedium.copyWith(
            fontSize: 18,
            color: AppColors.primaryGold,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Please verify your details before submitting.',
          style: AppTextStyles.bodySmall.copyWith(
            fontSize: 12.5,
            color: AppColors.textMuted,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 12),
        buildSectionCard(
          title: 'Personal & Licence',
          icon: Icons.person_outline_rounded,
          rows: [
            buildReviewRow(
              label: 'Full Name',
              value: state.request.fullName.trim().isEmpty
                  ? 'Not provided'
                  : state.request.fullName.trim(),
            ),
            buildLightDivider(),
            buildReviewRow(
              label: 'Phone',
              value: state.request.phoneNumber.trim().isEmpty
                  ? 'Not provided'
                  : state.request.phoneNumber.trim(),
            ),
            buildLightDivider(),
            buildReviewRow(
              label: 'Email',
              value: state.request.email.trim().isEmpty
                  ? 'Not provided'
                  : state.request.email.trim(),
            ),
            if ((state.request.licenseNumber ?? '').trim().isNotEmpty) ...[
              buildLightDivider(),
              buildReviewRow(
                label: 'Licence Number',
                value: state.request.licenseNumber!.trim(),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        buildSectionCard(
          title: 'Service & Vehicle',
          icon: Icons.directions_car_outlined,
          rows: [
            buildReviewRow(
              label: 'Service',
              value: selectedServiceNames.isEmpty
                  ? 'No service selected'
                  : selectedServiceNames,
            ),
            if (hasCabService) ...[
              buildLightDivider(),
              buildReviewRow(
                label: 'Arrangement',
                value: cabVehicleArrangement,
              ),
              if (state.request.driverType == 'SELF_OWNED') ...[
                buildLightDivider(),
                buildReviewRow(
                  label: 'Category',
                  value: formatCategoryLabel(state.request.cabVehicleCategory),
                ),
                buildLightDivider(),
                buildReviewRow(
                  label: 'Vehicle',
                  value:
                      '${state.request.cabVehicleMake ?? ''} ${state.request.cabVehicleModel ?? ''} (${state.request.cabVehicleYear ?? ''})'
                          .trim(),
                ),
                buildLightDivider(),
                buildReviewRow(
                  label: 'Color & Fuel',
                  value:
                      '${state.request.cabVehicleColor ?? 'Not provided'} · ${formatFuelLabel(state.request.cabVehicleFuelType)} (${(state.request.cabVehicleSeats ?? '').trim().isEmpty ? '4' : state.request.cabVehicleSeats!.trim()} seats)',
                ),
                buildLightDivider(),
                buildReviewRow(
                  label: 'Plate Number',
                  value: state.request.cabVehiclePlateNumber ?? 'Not provided',
                ),
                if (state.request.complianceDocType == 'OPERATOR_LICENSE') ...[
                  buildLightDivider(),
                  buildReviewRow(
                    label: 'Document Type',
                    value: 'Transport Malta Operator Licence',
                  ),
                  if ((state.request.operatorLicenceCategory ?? '')
                      .trim()
                      .isNotEmpty) ...[
                    buildLightDivider(),
                    buildReviewRow(
                      label: 'Licence Category',
                      value: state.request.operatorLicenceCategory!.trim(),
                    ),
                  ],
                  if ((state.request.operatorLicenceNumber ?? '')
                      .trim()
                      .isNotEmpty) ...[
                    buildLightDivider(),
                    buildReviewRow(
                      label: 'Licence Number',
                      value:
                          state.request.operatorLicenceNumber!.trim().toUpperCase(),
                    ),
                  ],
                  if ((state.request.operatorLicenceIssueDate ?? '')
                      .trim()
                      .isNotEmpty) ...[
                    buildLightDivider(),
                    buildReviewRow(
                      label: 'Issue Date',
                      value: state.request.operatorLicenceIssueDate!.trim(),
                    ),
                  ],
                  if ((state.request.operatorLicenceExpiryDate ?? '')
                      .trim()
                      .isNotEmpty) ...[
                    buildLightDivider(),
                    buildReviewRow(
                      label: 'Expiry Date',
                      value: state.request.operatorLicenceExpiryDate!.trim(),
                    ),
                  ],
                ] else if (state.request.complianceDocType ==
                    'PUBLIC_LIABILITY_INSURANCE') ...[
                  buildLightDivider(),
                  buildReviewRow(
                    label: 'Document Type',
                    value: 'Public Liability Insurance',
                  ),
                  if ((state.request.publicLiabilityPolicyNumber ?? '')
                      .trim()
                      .isNotEmpty) ...[
                    buildLightDivider(),
                    buildReviewRow(
                      label: 'Policy Number',
                      value: state.request.publicLiabilityPolicyNumber!
                          .trim()
                          .toUpperCase(),
                    ),
                  ],
                  if ((state.request.publicLiabilityProvider ?? '')
                      .trim()
                      .isNotEmpty) ...[
                    buildLightDivider(),
                    buildReviewRow(
                      label: 'Provider',
                      value: state.request.publicLiabilityProvider!.trim(),
                    ),
                  ],
                  if ((state.request.publicLiabilityIssueDate ?? '')
                      .trim()
                      .isNotEmpty) ...[
                    buildLightDivider(),
                    buildReviewRow(
                      label: 'Issue Date',
                      value: state.request.publicLiabilityIssueDate!.trim(),
                    ),
                  ],
                  if ((state.request.publicLiabilityExpiryDate ?? '')
                      .trim()
                      .isNotEmpty) ...[
                    buildLightDivider(),
                    buildReviewRow(
                      label: 'Expiry Date',
                      value: state.request.publicLiabilityExpiryDate!.trim(),
                    ),
                  ],
                  if ((state.request.publicLiabilityCoverageType ?? '')
                      .trim()
                      .isNotEmpty) ...[
                    buildLightDivider(),
                    buildReviewRow(
                      label: 'Coverage Type',
                      value: state.request.publicLiabilityCoverageType!.trim(),
                    ),
                  ],
                ],
              ],
            ],
            if (hasDeliveryService) ...[
              buildLightDivider(),
              buildReviewRow(
                label: 'Delivery Vehicle',
                value: deliveryVehicleLabel,
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        buildSectionCard(
          title: 'Documents & Photos',
          icon: Icons.folder_copy_outlined,
          rows: [
            buildReviewRow(
              label: 'Driver Documents',
              value: '$driverDocsCount uploaded',
            ),
            if (hasCabService && state.request.driverType == 'SELF_OWNED') ...[
              buildLightDivider(),
              buildReviewRow(
                label: 'Vehicle Photos',
                value: '$vehiclePhotosCount / 5 uploaded',
              ),
              buildLightDivider(),
              buildReviewRow(
                label: 'Vehicle Documents',
                value: '$vehicleDocsCount uploaded',
              ),
            ] else if (!hasCabService &&
                state.request.vehicleType?.toUpperCase() != 'BICYCLE') ...[
              buildLightDivider(),
              buildReviewRow(
                label: 'Vehicle Photos',
                value: '$vehiclePhotosCount / 3 uploaded',
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primaryGold.withOpacity(0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.primaryGold.withOpacity(0.35),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 20,
                color: AppColors.primaryGold,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Your selected services and documents will be reviewed before approval. Login details will be provided after approval.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark ? Colors.white70 : Colors.black87,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOtpStep(RegistrationState state, RegistrationNotifier notifier) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Driver Application',
            style: AppTextStyles.headlineMedium.copyWith(
                fontWeight: FontWeight.bold, color: AppColors.primaryGold)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primaryGold.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primaryGold.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.drive_eta_rounded,
                  color: AppColors.primaryGold, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Join Gozolt as a driver! Verify your phone number to start your application process.',
                  style: AppTextStyles.bodyMedium
                      .copyWith(color: isDark ? Colors.white : Colors.black87),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Phone number input
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Mobile number', style: AppTextStyles.titleSmall),
            const SizedBox(height: 8),
            TextField(
              controller: _phoneController,
              enabled: !state.isOtpSent,
              onChanged: (v) {
                notifier.setPhoneNumber(_selectedCountry.dialCode + v);
              },
              keyboardType: TextInputType.phone,
              maxLength: 10,
              buildCounter: (context,
                      {required currentLength,
                      required isFocused,
                      maxLength}) =>
                  null,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                hintText: 'Enter Mobile Number',
                filled: true,
                fillColor: isDark ? Colors.white10 : Colors.grey.shade100,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none),
                prefixIcon: GestureDetector(
                  onTap: state.isOtpSent ? null : _showCountryPicker,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      border: Border(
                        right: BorderSide(
                          color:
                              Theme.of(context).dividerColor.withOpacity(0.1),
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_selectedCountry.flag,
                            style: const TextStyle(fontSize: 20)),
                        const SizedBox(width: 4),
                        Text(_selectedCountry.dialCode,
                            style: TextStyle(
                                color: Theme.of(context)
                                    .textTheme
                                    .bodyLarge
                                    ?.color,
                                fontWeight: FontWeight.bold)),
                        if (!state.isOtpSent)
                          const Icon(Icons.arrow_drop_down, color: Colors.grey),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),

        if (state.isOtpSent) ...[
          const SizedBox(height: 24),
          const SizedBox(height: 16),
          const Text('Enter 6-Digit Verification Code',
              style: AppTextStyles.titleSmall),
          const SizedBox(height: 8),
          OtpInputField(
            key: _otpKey,
            length: 6,
            enabled: !state.isOtpVerified,
            hasError: state.errorMessage != null,
            initialValue: _otpController.text,
            onChanged: (otp) {
              _otpController.text = otp;
              setState(() {});
            },
            onCompleted: (otp) {
              _otpController.text = otp;
              setState(() {});
            },
          ),
        ],

        if (state.isOtpVerified) ...[
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle_rounded,
                    color: Colors.green, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Phone number verified successfully!',
                    style: AppTextStyles.bodyMedium.copyWith(
                        color: Colors.green, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildIdentityContactStep(
      RegistrationState state, RegistrationNotifier notifier) {
    final hasDeliveryService = state.request.selectedServices.any(
      (service) =>
          service == PartnerServiceType.foodDelivery.apiValue ||
          service == PartnerServiceType.groceryDelivery.apiValue,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Profile photo card
        _buildSelfieUploadCard('Profile Photo', state.request.profileImagePath,
            () {
          _showUploadSourceSheet(
            title: 'Upload Selfie Photo',
            allowFiles: false,
            onPicked: (path) => notifier.setProfileImage(path),
          );
        }),
        const SizedBox(height: 24),

        _buildTextField('First Name', _firstNameController,
            (v) => notifier.setFirstName(v),
            hintText: 'Enter first name as on passport'),
        const SizedBox(height: 16),

        _buildTextField('Last Name', _lastNameController,
            (v) => notifier.setLastName(v),
            hintText: 'Enter last name as on passport'),
        const SizedBox(height: 16),

        // Date of birth
        _buildDatePickerField(
            'Date of Birth', _dobController, () => _selectDate(context, 'dob')),
        const SizedBox(height: 16),

        _buildTextField(
            'Nationality / Country of Residence', _nationalityController, (v) {
          notifier.setNationality(v);
          notifier.setCountryOfResidence(v);
        }, hintText: 'e.g. Malta'),
        const SizedBox(height: 16),

        _buildTextField('National ID or Passport number', _nationalIdController,
            (v) {
          final upper = v.toUpperCase();
          notifier.setNationalId(upper);
          notifier.setAadhaar(upper);
        },
            hintText: 'e.g. MT984210A',
            maxLength: 20,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [_UpperCaseTextFormatter()]),
        const SizedBox(height: 16),

        if (hasDeliveryService) ...[
          RichText(
            text: TextSpan(
              text: 'Delivery vehicle',
              style: AppTextStyles.titleSmall.copyWith(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black87,
                fontWeight: FontWeight.w600,
              ),
              children: const [
                TextSpan(
                  text: ' *',
                  style: TextStyle(
                    color: Colors.red,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (fieldContext, constraints) {
              final currentValue =
                  state.request.vehicleType?.trim().isEmpty ?? true
                      ? ''
                      : state.request.vehicleType!;
              const options = <MapEntry<String, String>>[
                MapEntry('', 'Select Delivery Vehicle'),
                MapEntry('MOTORCYCLE', 'Motorcycle'),
                MapEntry('SCOOTER', 'Scooter'),
                MapEntry('BICYCLE', 'Bicycle'),
              ];
              final currentLabel = options
                  .firstWhere(
                    (o) => o.key == currentValue,
                    orElse: () => options.first,
                  )
                  .value;
              final isDark = Theme.of(context).brightness == Brightness.dark;
              final itemStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 14.5,
                    color: isDark ? Colors.white : Colors.black87,
                  );

              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () async {
                  final box = fieldContext.findRenderObject() as RenderBox?;
                  final overlay = Overlay.of(fieldContext)
                      .context
                      .findRenderObject() as RenderBox?;
                  if (box == null || overlay == null) return;
                  final position = RelativeRect.fromRect(
                    Rect.fromPoints(
                      box.localToGlobal(Offset.zero, ancestor: overlay),
                      box.localToGlobal(
                        box.size.bottomRight(Offset.zero),
                        ancestor: overlay,
                      ),
                    ),
                    Offset.zero & overlay.size,
                  );
                  final selected = await showMenu<String>(
                    context: fieldContext,
                    position: position,
                    color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                    constraints: BoxConstraints(
                      minWidth: constraints.maxWidth,
                      maxWidth: constraints.maxWidth,
                    ),
                    items: options
                        .map(
                          (option) => PopupMenuItem<String>(
                            value: option.key,
                            height: 38,
                            child: Text(option.value, style: itemStyle),
                          ),
                        )
                        .toList(),
                  );
                  if (selected != null) {
                    notifier.setVehicleType(selected);
                  }
                },
                child: InputDecorator(
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: isDark ? Colors.white10 : Colors.grey.shade100,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(currentLabel, style: itemStyle),
                      ),
                      Icon(
                        Icons.arrow_drop_down,
                        color: isDark ? Colors.white70 : Colors.black54,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          _buildTextField(
            'Vehicle make',
            _vehicleMakeController,
            notifier.setVehicleMake,
            hintText: 'e.g. Honda',
          ),
          const SizedBox(height: 12),
          _buildTextField(
            'Vehicle model',
            _vehicleModelController,
            notifier.setVehicleModel,
            hintText: 'e.g. PCX',
          ),
          const SizedBox(height: 12),
          if (state.request.vehicleType?.toUpperCase() != 'BICYCLE') ...[
            _buildTextField(
              'Vehicle plate number',
              _vehicleNumberController,
              (value) {
                notifier.setVehicleNumber(
                  value.trim().toUpperCase(),
                );
              },
              hintText: 'e.g. ABC 123',
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                  RegExp(r'[A-Za-z0-9 -]'),
                ),
                _UpperCaseTextFormatter(),
                LengthLimitingTextInputFormatter(20),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ],

        _buildTextField(
          'Email Address',
          _emailController,
          (v) => notifier.setEmail(v),
          keyboardType: TextInputType.emailAddress,
          hintText: 'name@example.com',
          maxLength: 30,
        ),
        const SizedBox(height: 16),

        _buildTextField('Home address', _homeAddressController,
            (v) => notifier.setHomeAddress(v),
            maxLines: 2, hintText: 'Complete residential address'),
        const SizedBox(height: 24),

        _buildTextField(
            'Emergency contact name',
            _emergencyContactNameController,
            (v) => notifier.setEmergencyContactName(v),
            hintText: 'e.g. Spouse/Parent Name'),
        const SizedBox(height: 16),

        _buildTextField(
          'Emergency contact phone number',
          _emergencyContactPhoneController,
          (v) => notifier
              .setEmergencyContactPhone(_selectedEmergencyCountry.dialCode + v),
          keyboardType: TextInputType.phone,
          hintText: 'Enter Mobile Number',
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          prefixIcon: GestureDetector(
            onTap: _showEmergencyCountryPicker,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                border: Border(
                  right: BorderSide(
                    color: Theme.of(context).dividerColor.withOpacity(0.1),
                  ),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_selectedEmergencyCountry.flag,
                      style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 4),
                  Text(_selectedEmergencyCountry.dialCode,
                      style: TextStyle(
                          color: Theme.of(context).textTheme.bodyLarge?.color,
                          fontWeight: FontWeight.bold)),
                  const Icon(Icons.arrow_drop_down, color: Colors.grey),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (state.request.selectedServices.contains(
              PartnerServiceType.cabBooking.apiValue,
            ) &&
            state.request.driverType == 'SELF_OWNED') ...[
          ..._buildCabVehicleDetailsSection(state, notifier),
          ..._buildCabComplianceSection(state, notifier),
        ],
      ],
    );
  }

  Widget _buildCredentialsStep(
    RegistrationState state,
    RegistrationNotifier notifier,
  ) {
    final hasCabService = state.request.selectedServices.contains(
      PartnerServiceType.cabBooking.apiValue,
    );
    final hasDeliveryService = state.request.selectedServices.any(
      (service) =>
          service == PartnerServiceType.foodDelivery.apiValue ||
          service == PartnerServiceType.groceryDelivery.apiValue,
    );

    final deliveryVehicleType = state.request.vehicleType?.trim().toUpperCase();

    final requiresDrivingLicence = hasCabService ||
        (hasDeliveryService &&
            deliveryVehicleType != null &&
            deliveryVehicleType != 'BICYCLE');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (requiresDrivingLicence) ...[
          _buildTextField(
            "Driver's licence number",
            _licenseNumberController,
            (value) => notifier.setLicenseNumber(value.toUpperCase()),
            hintText: 'e.g. DL-123456-MT',
            maxLength: 25,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [_UpperCaseTextFormatter()],
          ),
          const SizedBox(height: 16),
          _buildTextField(
            'Licence category (B/B+E/D etc.)',
            _licenseCategoryController,
            (value) => notifier.setLicenseCategory(value.toUpperCase()),
            hintText: 'e.g. B (Manual/Automatic)',
            maxLength: 20,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [_UpperCaseTextFormatter()],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildDatePickerField(
                  'Licence Issue Date',
                  _licenseIssueDateController,
                  () => _selectDate(
                    context,
                    'licenseIssue',
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildDatePickerField(
                  'Licence Expiry Date',
                  _licenseExpiryDateController,
                  () => _selectDate(
                    context,
                    'licenseExpiry',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildTextField(
            'Licence issuing country',
            _licenseIssuingCountryController,
            (value) => notifier.setLicenseIssuingCountry(value),
            hintText: 'e.g. Malta',
            maxLength: 20,
          ),
          const SizedBox(height: 24),
        ],

        if (hasCabService) ...[
          const SizedBox(height: 12),
          _buildTextField(
            'Professional Competence Certificate (CPC)',
            _cpcNumberController,
            (value) => notifier.setCpcCertificateNumber(value.toUpperCase()),
            hintText: 'CPC cardholder number',
            maxLength: 20,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [_UpperCaseTextFormatter()],
          ),
          const SizedBox(height: 16),
          _buildTextField(
            'Taxi/PHV licence number (if applicable)',
            _taxiPhvLicenseController,
            (value) => notifier.setTaxiPhvLicenseNumber(value.toUpperCase()),
            hintText: 'e.g. PHV-MT-9042',
            maxLength: 20,
            isRequired: false,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [_UpperCaseTextFormatter()],
          ),
          const SizedBox(height: 24),
        ],

        _buildUploadCard(
            'Passport / National ID Card', state.request.idCardDocumentPath,
            () {
          _showUploadSourceSheet(
            title: 'Upload Passport / ID Card',
            onPicked: (path) => notifier.setIdCardDocumentPath(path),
          );
        }, onRemove: () => notifier.setIdCardDocumentPath("")),
        const SizedBox(height: 16),

        if (requiresDrivingLicence) ...[
          _buildUploadCard(
            'Driving Licence (Front)',
            state.request.drivingLicensePath,
            () {
              _showUploadSourceSheet(
                title: 'Upload Driving Licence (Front)',
                onPicked: (path) => notifier.setLicensePath(path),
              );
            },
            onRemove: () => notifier.setLicensePath(''),
          ),
          const SizedBox(height: 16),
          _buildUploadCard(
            'Driving Licence (Back)',
            state.request.drivingLicenseBackPath,
            () {
              _showUploadSourceSheet(
                title: 'Upload Driving Licence (Back)',
                onPicked: (path) => notifier.setLicenseBackPath(path),
              );
            },
            onRemove: () => notifier.setLicenseBackPath(''),
          ),
          const SizedBox(height: 16),
        ],

        if (hasCabService) ...[
          _buildUploadCard(
            'Passenger Transport Driver Permit / Taxi Driver Permit',
            state.request.cpcDocumentPath,
            () {
              _showUploadSourceSheet(
                title: 'Upload Transport/Taxi Permit',
                onPicked: (path) => notifier.setCpcDocumentPath(path),
              );
            },
            onRemove: () => notifier.setCpcDocumentPath(''),
          ),
          const SizedBox(height: 16),
          _buildUploadCard(
            'Police Conduct Certificate',
            state.request.policeConductDocumentPath,
            () {
              _showUploadSourceSheet(
                title: 'Upload Police Conduct',
                onPicked: (path) => notifier.setPoliceConductDocumentPath(path),
              );
            },
            onRemove: () => notifier.setPoliceConductDocumentPath(''),
          ),
          const SizedBox(height: 16),
        ],

        _buildUploadCard('Proof of Address (Utility Bill / Bank Statement)',
            state.request.proofOfAddressDocumentPath, () {
          _showUploadSourceSheet(
            title: 'Upload Proof of Address',
            onPicked: (path) => notifier.setProofOfAddressDocumentPath(path),
          );
        }, onRemove: () => notifier.setProofOfAddressDocumentPath("")),
        const SizedBox(height: 16),

        if (hasCabService) ...[
          _buildUploadCard(
            'Medical Fitness Certificate',
            state.request.medicalCertificateDocumentPath,
            () {
              _showUploadSourceSheet(
                title: 'Upload Medical Certificate',
                onPicked: (path) =>
                    notifier.setMedicalCertificateDocumentPath(path),
              );
            },
            onRemove: () => notifier.setMedicalCertificateDocumentPath(''),
          ),
          const SizedBox(height: 16),
        ],

        if (hasCabService && state.request.driverType == 'SELF_OWNED') ...[
          const SizedBox(height: 8),
          Divider(
            height: 32,
            thickness: 1,
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white12
                : Colors.grey.shade200,
          ),
          const SizedBox(height: 4),
          Text(
            'Cab Vehicle Photos & Documents',
            style: AppTextStyles.titleMedium.copyWith(
              color: AppColors.primaryGold,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          _buildUploadCard(
            'Front photograph',
            state.request.vehiclePhotoFrontPath,
            () {
              _showUploadSourceSheet(
                title: 'Upload Front photograph',
                allowFiles: false,
                onPicked: (path) => notifier.setVehiclePhotoFrontPath(path),
              );
            },
            onRemove: () => notifier.setVehiclePhotoFrontPath(''),
          ),
          const SizedBox(height: 12),
          _buildUploadCard(
            'Rear photograph',
            state.request.vehiclePhotoBackPath,
            () {
              _showUploadSourceSheet(
                title: 'Upload Rear photograph',
                allowFiles: false,
                onPicked: (path) => notifier.setVehiclePhotoBackPath(path),
              );
            },
            onRemove: () => notifier.setVehiclePhotoBackPath(''),
          ),
          const SizedBox(height: 12),
          _buildUploadCard(
            'Left-side photograph',
            state.request.vehiclePhotoSidePath,
            () {
              _showUploadSourceSheet(
                title: 'Upload Left-side photograph',
                allowFiles: false,
                onPicked: (path) => notifier.setVehiclePhotoSidePath(path),
              );
            },
            onRemove: () => notifier.setVehiclePhotoSidePath(''),
          ),
          const SizedBox(height: 12),
          _buildUploadCard(
            'Right-side photograph',
            state.request.vehiclePhotoRightSidePath,
            () {
              _showUploadSourceSheet(
                title: 'Upload Right-side photograph',
                allowFiles: false,
                onPicked: (path) => notifier.setVehiclePhotoRightSidePath(path),
              );
            },
            onRemove: () => notifier.setVehiclePhotoRightSidePath(''),
          ),
          const SizedBox(height: 12),
          _buildUploadCard(
            'Interior photograph',
            state.request.vehiclePhotoInteriorPath,
            () {
              _showUploadSourceSheet(
                title: 'Upload Interior photograph',
                allowFiles: false,
                onPicked: (path) => notifier.setVehiclePhotoInteriorPath(path),
              );
            },
            onRemove: () => notifier.setVehiclePhotoInteriorPath(''),
          ),
          const SizedBox(height: 16),
          _buildUploadCard(
            'Vehicle Registration Certificate (Logbook) *',
            state.request.vehicleRegistrationDocumentPath,
            () {
              _showUploadSourceSheet(
                title: 'Upload Vehicle Registration',
                onPicked: (path) =>
                    notifier.setVehicleRegistrationDocumentPath(path),
              );
            },
            onRemove: () => notifier.setVehicleRegistrationDocumentPath(''),
          ),
          const SizedBox(height: 12),
          _buildUploadCard(
            'Commercial Vehicle Insurance Certificate *',
            state.request.insuranceDocumentPath,
            () {
              _showUploadSourceSheet(
                title: 'Upload Vehicle Insurance',
                onPicked: (path) => notifier.setInsuranceDocumentPath(path),
              );
            },
            onRemove: () => notifier.setInsuranceDocumentPath(''),
          ),
          const SizedBox(height: 12),
          _buildUploadCard(
            'Roadworthiness / VRT Certificate',
            state.request.roadworthinessDocumentPath,
            () {
              _showUploadSourceSheet(
                title: 'Upload Roadworthiness Certificate',
                onPicked: (path) =>
                    notifier.setRoadworthinessDocumentPath(path),
              );
            },
            onRemove: () => notifier.setRoadworthinessDocumentPath(''),
          ),
          const SizedBox(height: 12),
          _buildUploadCard(
            'Taxi / PHV Vehicle Permit',
            state.request.taxiLicenseDocumentPath,
            () {
              _showUploadSourceSheet(
                title: 'Upload Taxi/PHV Permit',
                onPicked: (path) => notifier.setTaxiLicenseDocumentPath(path),
              );
            },
            onRemove: () => notifier.setTaxiLicenseDocumentPath(''),
          ),
          const SizedBox(height: 16),
        ],

        if (!hasCabService &&
            state.request.vehicleType?.toUpperCase() != 'BICYCLE') ...[
          const SizedBox(height: 8),
          Divider(
            height: 32,
            thickness: 1,
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white12
                : Colors.grey.shade200,
          ),
          const SizedBox(height: 4),
          Text(
            'Delivery Vehicle Photos',
            style: AppTextStyles.titleMedium.copyWith(
              color: AppColors.primaryGold,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          _buildUploadCard(
            'Front photograph',
            state.request.vehiclePhotoFrontPath,
            () {
              _showUploadSourceSheet(
                title: 'Upload Front photograph',
                allowFiles: false,
                onPicked: (path) => notifier.setVehiclePhotoFrontPath(path),
              );
            },
            onRemove: () => notifier.setVehiclePhotoFrontPath(''),
          ),
          const SizedBox(height: 12),
          _buildUploadCard(
            'Rear photograph',
            state.request.vehiclePhotoBackPath,
            () {
              _showUploadSourceSheet(
                title: 'Upload Rear photograph',
                allowFiles: false,
                onPicked: (path) => notifier.setVehiclePhotoBackPath(path),
              );
            },
            onRemove: () => notifier.setVehiclePhotoBackPath(''),
          ),
          const SizedBox(height: 12),
          _buildUploadCard(
            'Left-side photograph',
            state.request.vehiclePhotoSidePath,
            () {
              _showUploadSourceSheet(
                title: 'Upload Left-side photograph',
                allowFiles: false,
                onPicked: (path) => notifier.setVehiclePhotoSidePath(path),
              );
            },
            isRequired: false,
            onRemove: () => notifier.setVehiclePhotoSidePath(''),
          ),
          const SizedBox(height: 16),
        ],

        _buildUploadCard(
            'Work Permit / Residence Permit (Only for Non-EU Drivers)',
            state.request.workPermitDocumentPath, () {
          _showUploadSourceSheet(
            title: 'Upload Work/Residence Permit',
            onPicked: (path) => notifier.setWorkPermitDocumentPath(path),
          );
        },
            isRequired: false,
            onRemove: () => notifier.setWorkPermitDocumentPath("")),
        const SizedBox(height: 16),
        // --- Extra Documents ---
        const Text('Additional Documents (Optional)',
            style: AppTextStyles.titleSmall),
        const SizedBox(height: 8),
        ...state.request.extraDocuments.asMap().entries.map((entry) {
          final int idx = entry.key;
          final Map<String, String> doc = entry.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        initialValue: doc['name'],
                        onChanged: (v) =>
                            notifier.updateExtraDocumentName(idx, v),
                        decoration: InputDecoration(
                          hintText: 'Document Name',
                          filled: true,
                          fillColor:
                              Theme.of(context).brightness == Brightness.dark
                                  ? Colors.white10
                                  : Colors.grey.shade100,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline,
                          color: Colors.red),
                      onPressed: () => notifier.removeExtraDocument(idx),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _buildUploadCard('Upload scan',
                    doc['path']?.isEmpty == true ? null : doc['path'], () {
                  _showUploadSourceSheet(
                    title:
                        'Upload ${doc['name']?.isEmpty == true ? "Document" : doc['name']}',
                    onPicked: (path) =>
                        notifier.updateExtraDocumentPath(idx, path),
                  );
                },
                    isRequired: false,
                    onRemove: () => notifier.updateExtraDocumentPath(idx, "")),
              ],
            ),
          );
        }),
        TextButton.icon(
          onPressed: () => notifier.addExtraDocument(),
          icon: const Icon(Icons.add_circle_outline,
              color: AppColors.primaryGold),
          label: const Text('Add Document',
              style: TextStyle(color: AppColors.primaryGold)),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  List<Widget> _buildCabVehicleDetailsSection(
    RegistrationState state,
    RegistrationNotifier notifier,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fieldFillColor = isDark ? Colors.white10 : Colors.grey.shade100;
    final labelStyle = AppTextStyles.titleSmall.copyWith(
      color: isDark ? Colors.white : Colors.black87,
    );

    return [
      Text(
        'Your Cab Vehicle Details',
        style: AppTextStyles.titleMedium.copyWith(
          color: AppColors.primaryGold,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 12),
      RichText(
        text: TextSpan(
          text: 'Cab Vehicle Category',
          style: labelStyle,
          children: const [
            TextSpan(text: ' *', style: TextStyle(color: Colors.red)),
          ],
        ),
      ),
      const SizedBox(height: 8),
      _buildCompactDropdown(
        value: state.request.cabVehicleCategory ?? '',
        options: const [
          MapEntry('', 'Select Category'),
          MapEntry('GO', 'Go'),
          MapEntry('STANDARD', 'Standard'),
          MapEntry('COMFORT', 'Comfort'),
          MapEntry('GREEN', 'Green'),
          MapEntry('PRIME', 'Prime'),
          MapEntry('PREMIUM_XL', 'Premium XL'),
          MapEntry('VAN', 'Van'),
          MapEntry('CHAUFFEUR', 'Chauffeur'),
        ],
        fillColor: fieldFillColor,
        onChanged: notifier.setCabVehicleCategory,
      ),
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(
            child: _buildTextField(
              'Vehicle Make',
              _cabMakeController,
              (v) => notifier.setCabVehicleMake(v),
              hintText: 'e.g. Toyota',
              maxLength: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildTextField(
              'Vehicle Model',
              _cabModelController,
              (v) => notifier.setCabVehicleModel(v),
              hintText: 'e.g. Corolla',
              maxLength: 20,
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(
            child: _buildTextField(
              'Year',
              _cabYearController,
              (v) => notifier.setCabVehicleYear(v),
              keyboardType: TextInputType.number,
              hintText: 'e.g. 2022',
              maxLength: 4,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildTextField(
              'Color',
              _cabColorController,
              (v) => notifier.setCabVehicleColor(v),
              hintText: 'e.g. White',
              maxLength: 25,
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      _buildTextField(
        'License Plate Number',
        _cabPlateController,
        (v) => notifier.setCabVehiclePlateNumber(v.toUpperCase()),
        hintText: 'e.g. ABC-123',
        maxLength: 15,
        textCapitalization: TextCapitalization.characters,
        inputFormatters: [_UpperCaseTextFormatter()],
      ),
      const SizedBox(height: 16),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Fuel Type', style: labelStyle),
                const SizedBox(height: 8),
                _buildCompactDropdown(
                  value: state.request.cabVehicleFuelType ?? '',
                  options: const [
                    MapEntry('', 'Select Fuel Type'),
                    MapEntry('PETROL', 'Petrol'),
                    MapEntry('DIESEL', 'Diesel'),
                    MapEntry('HYBRID', 'Hybrid'),
                    MapEntry('ELECTRIC', 'Electric'),
                  ],
                  fillColor: fieldFillColor,
                  onChanged: notifier.setCabVehicleFuelType,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildTextField(
              'Seats',
              _cabSeatsController,
              (v) => notifier.setCabVehicleSeats(v),
              keyboardType: TextInputType.number,
              hintText: '4',
              maxLength: 2,
              isRequired: false,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
    ];
  }

  List<Widget> _buildCabComplianceSection(
    RegistrationState state,
    RegistrationNotifier notifier,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fieldFillColor = isDark ? Colors.white10 : Colors.grey.shade100;
    final labelStyle = AppTextStyles.titleSmall.copyWith(
      color: isDark ? Colors.white : Colors.black87,
    );
    return [
      const SizedBox(height: 16),
      Text(
        'Operator Licence / Public Liability Insurance',
        style: AppTextStyles.titleMedium.copyWith(
          color: AppColors.primaryGold,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 12),
      RichText(
        text: TextSpan(
          text: 'Select Document Type',
          style: labelStyle,
          children: const [
            TextSpan(text: ' *', style: TextStyle(color: Colors.red)),
          ],
        ),
      ),
      const SizedBox(height: 8),
      _buildCompactDropdown(
        value: state.request.complianceDocType ?? '',
        options: const [
          MapEntry('', 'Select Document Type'),
          MapEntry(
            'OPERATOR_LICENSE',
            'Transport Malta LPTV1/LPTV2 Operator Licence',
          ),
          MapEntry(
            'PUBLIC_LIABILITY_INSURANCE',
            'Public Liability Insurance',
          ),
        ],
        fillColor: fieldFillColor,
        onChanged: notifier.setComplianceDocType,
      ),
      if (state.request.complianceDocType == 'OPERATOR_LICENSE') ...[
        const SizedBox(height: 16),
        RichText(
          text: TextSpan(
            text: 'Licence Category: LPTV1/LPTV2',
            style: labelStyle,
            children: const [
              TextSpan(text: ' *', style: TextStyle(color: Colors.red)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _buildCompactDropdown(
          value: state.request.operatorLicenceCategory ?? '',
          options: const [
            MapEntry('', 'Select Category'),
            MapEntry('LPTV1', 'LPTV1'),
            MapEntry('LPTV2', 'LPTV2'),
          ],
          fillColor: fieldFillColor,
          onChanged: notifier.setOperatorLicenceCategory,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          'Operator Licence Number',
          _operatorLicenceNumberController,
          (v) => notifier.setOperatorLicenceNumber(v.toUpperCase()),
          hintText: 'Enter Operator Licence Number',
          maxLength: 25,
          textCapitalization: TextCapitalization.characters,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9\-/]')),
            _UpperCaseTextFormatter(),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildDatePickerField(
                'Issue Date',
                _operatorLicenceIssueDateController,
                () => _selectDate(context, 'operatorLicenceIssue'),
                hintText: 'DD/MM/YYYY',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildDatePickerField(
                'Expiry Date',
                _operatorLicenceExpiryDateController,
                () => _selectDate(context, 'operatorLicenceExpiry'),
                hintText: 'DD/MM/YYYY',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildUploadCard(
          'Electronic Licence Copy',
          state.request.operatorLicenceDocumentPath,
          () {
            _showUploadSourceSheet(
              title: 'Upload Electronic Licence Copy',
              onPicked: (path) => notifier.setOperatorLicenceDocumentPath(path),
            );
          },
          onRemove: () => notifier.setOperatorLicenceDocumentPath(''),
        ),
      ] else if (state.request.complianceDocType ==
          'PUBLIC_LIABILITY_INSURANCE') ...[
        const SizedBox(height: 16),
        _buildTextField(
          'Insurance Policy #',
          _publicLiabilityPolicyController,
          (v) => notifier.setPublicLiabilityPolicyNumber(v),
          hintText: 'Enter Policy #',
          maxLength: 30,
          textCapitalization: TextCapitalization.characters,
          inputFormatters: [_UpperCaseTextFormatter()],
        ),
        const SizedBox(height: 16),
        _buildTextField(
          'Insurance Provider',
          _publicLiabilityProviderController,
          (v) => notifier.setPublicLiabilityProvider(v),
          hintText: 'Enter Insurance Provider',
          maxLength: 60,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildDatePickerField(
                'Issue Date',
                _publicLiabilityIssueDateController,
                () => _selectDate(context, 'publicLiabilityIssue'),
                hintText: 'DD/MM/YYYY',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildDatePickerField(
                'Insurance Expiry',
                _publicLiabilityExpiryDateController,
                () => _selectDate(context, 'publicLiabilityExpiry'),
                hintText: 'DD/MM/YYYY',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildTextField(
          'Coverage Type',
          _publicLiabilityCoverageController,
          (v) => notifier.setPublicLiabilityCoverageType(v),
          hintText: 'e.g. Public Liability / Passenger Liability',
          maxLength: 60,
        ),
      ],
      const SizedBox(height: 16),
    ];
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller,
    Function(String) onChanged, {
    TextInputType? keyboardType,
    bool obscureText = false,
    String? hintText,
    int maxLines = 1,
    int? maxLength = 20,
    bool isRequired = true,
    TextCapitalization? textCapitalization,
    List<TextInputFormatter>? inputFormatters,
    Widget? prefixIcon,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isNumeric = keyboardType == TextInputType.number ||
        keyboardType == TextInputType.phone;
    final isEmail = keyboardType == TextInputType.emailAddress;
    final effectiveFormatters = inputFormatters ??
        (keyboardType == TextInputType.number
            ? <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly]
            : (!obscureText && !isNumeric && !isEmail
                ? <TextInputFormatter>[_CapitalizeWordsFormatter()]
                : null));
    final effectiveCap = textCapitalization ??
        (!obscureText && !isNumeric && !isEmail
            ? TextCapitalization.words
            : TextCapitalization.none);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: label,
            style: AppTextStyles.titleSmall
                .copyWith(color: isDark ? Colors.white : Colors.black87),
            children: [
              if (isRequired)
                const TextSpan(text: ' *', style: TextStyle(color: Colors.red)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          key: ValueKey(label),
          controller: controller,
          onChanged: onChanged,
          keyboardType: keyboardType,
          obscureText: obscureText,
          maxLines: maxLines,
          maxLength: maxLength,
          textCapitalization: effectiveCap,
          buildCounter: maxLength != null
              ? (_, {required currentLength, required isFocused, maxLength}) =>
                  null
              : null,
          inputFormatters: effectiveFormatters,
          decoration: InputDecoration(
            hintText: hintText,
            filled: true,
            fillColor: isDark ? Colors.white10 : Colors.grey.shade100,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none),
            prefixIcon: prefixIcon,
          ),
        ),
      ],
    );
  }

  Widget _buildCompactDropdown({
    required String value,
    required List<MapEntry<String, String>> options,
    required Color fillColor,
    required ValueChanged<String> onChanged,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cleanValue = value.trim();
    final selectedOption = options.firstWhere(
      (o) => o.key == cleanValue,
      orElse: () => options.first,
    );
    final isPlaceholder = selectedOption.key.isEmpty;

    return LayoutBuilder(
      builder: (context, constraints) {
        return PopupMenuButton<String>(
          initialValue: selectedOption.key,
          onSelected: onChanged,
          offset: const Offset(0, 46),
          padding: EdgeInsets.zero,
          constraints: BoxConstraints(
            minWidth: constraints.maxWidth,
            maxWidth: constraints.maxWidth,
          ),
          color: isDark ? const Color(0xFF1E2124) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          itemBuilder: (context) {
            return options.map((option) {
              final isSelected = option.key == selectedOption.key;
              return PopupMenuItem<String>(
                value: option.key,
                height: 34,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 2,
                ),
                child: Text(
                  option.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight:
                        isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected
                        ? AppColors.primaryGold
                        : (isDark ? Colors.white : Colors.black87),
                  ),
                ),
              );
            }).toList();
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: fillColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    selectedOption.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: isPlaceholder
                          ? (isDark ? Colors.white54 : Colors.black54)
                          : (isDark ? Colors.white : Colors.black87),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: isDark ? Colors.white70 : Colors.black54,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDatePickerField(
      String label, TextEditingController controller, VoidCallback onTap,
      {bool isRequired = true, String hintText = 'DD-MM-YYYY'}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: label,
            style: AppTextStyles.titleSmall
                .copyWith(color: isDark ? Colors.white : Colors.black87),
            children: [
              if (isRequired)
                const TextSpan(text: ' *', style: TextStyle(color: Colors.red)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          readOnly: true,
          onTap: onTap,
          style: AppTextStyles.bodyMedium.copyWith(
            color: isDark ? Colors.white : Colors.black87,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: AppTextStyles.bodyMedium.copyWith(
              color: isDark ? Colors.white38 : Colors.black38,
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            fillColor: isDark ? Colors.white10 : Colors.grey.shade100,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none),
            suffixIcon: const Icon(Icons.calendar_today_rounded,
                color: AppColors.primaryGold, size: 20),
            suffixIconConstraints:
                const BoxConstraints(minWidth: 36, minHeight: 36),
          ),
        ),
      ],
    );
  }

  bool _isImageFile(String path) {
    final ext = path.toLowerCase();
    return ext.endsWith('.png') ||
        ext.endsWith('.jpg') ||
        ext.endsWith('.jpeg') ||
        ext.endsWith('.webp') ||
        ext.endsWith('.gif');
  }

  Widget _buildSelfieUploadCard(String label, String? path, VoidCallback onTap,
      {bool isRequired = true}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: label,
            style: AppTextStyles.titleSmall
                .copyWith(color: isDark ? Colors.white : Colors.black87),
            children: [
              if (isRequired)
                const TextSpan(text: ' *', style: TextStyle(color: Colors.red)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(55),
            child: Container(
              height: 110,
              width: 110,
              decoration: BoxDecoration(
                color: isDark ? Colors.white10 : Colors.grey.shade100,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primaryGold, width: 2),
              ),
              child: path == null
                  ? const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.face_retouching_natural_rounded,
                            color: AppColors.primaryGold, size: 32),
                        SizedBox(height: 4),
                        Text('Selfie',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
                    )
                  : ClipOval(
                      child: Image.file(File(path),
                          width: 110, height: 110, fit: BoxFit.cover),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUploadCard(String label, String? path, VoidCallback onTap,
      {VoidCallback? onRemove, bool isRequired = true}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isEmpty = path == null || path.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: label,
            style: AppTextStyles.titleSmall
                .copyWith(color: isDark ? Colors.white : Colors.black87),
            children: [
              if (isRequired)
                const TextSpan(text: ' *', style: TextStyle(color: Colors.red)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: isEmpty ? onTap : null,
          child: Container(
            height: 110,
            width: double.infinity,
            decoration: BoxDecoration(
              color: isDark ? Colors.white10 : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: AppColors.primaryGold.withOpacity(0.3),
                  style: BorderStyle.solid),
            ),
            child: isEmpty
                ? InkWell(
                    onTap: onTap,
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.cloud_upload_outlined,
                            color: AppColors.primaryGold, size: 28),
                        SizedBox(height: 8),
                        Text('Tap to upload document scan'),
                      ],
                    ),
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      _isImageFile(path)
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(File(path),
                                  width: double.infinity,
                                  height: 110,
                                  fit: BoxFit.cover),
                            )
                          : Container(
                              width: double.infinity,
                              height: 110,
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  Container(
                                    width: 60,
                                    height: 60,
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryGold
                                          .withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      path.toLowerCase().endsWith('.pdf')
                                          ? Icons.picture_as_pdf_rounded
                                          : Icons.description_rounded,
                                      color: AppColors.primaryGold,
                                      size: 28,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          path.split('/').last,
                                          style: AppTextStyles.titleSmall
                                              .copyWith(
                                                  fontWeight: FontWeight.bold),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Document uploaded',
                                          style: AppTextStyles.bodyMedium
                                              .copyWith(
                                                  color: AppColors.textMuted,
                                                  fontSize: 12),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 32),
                                ],
                              ),
                            ),
                      Positioned(
                        right: 8,
                        top: 8,
                        child: CircleAvatar(
                          backgroundColor: Colors.black54,
                          radius: 14,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            icon: const Icon(Icons.close,
                                size: 16, color: Colors.white),
                            onPressed: onRemove ?? onTap,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}
