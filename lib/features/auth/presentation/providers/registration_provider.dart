import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_provider.dart';
import '../../domain/models/registration_request.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../../../core/network/api_result.dart';

class RegistrationState {
  final int currentStep;
  final RegistrationRequest request;
  final bool isLoading;
  final String? errorMessage;
  final bool isOtpSent;
  final bool isOtpVerified;

  RegistrationState({
    this.currentStep = 0,
    required this.request,
    this.isLoading = false,
    this.errorMessage,
    this.isOtpSent = false,
    this.isOtpVerified = false,
  });

  RegistrationState copyWith({
    int? currentStep,
    RegistrationRequest? request,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    bool? isOtpSent,
    bool? isOtpVerified,
  }) {
    return RegistrationState(
      currentStep: currentStep ?? this.currentStep,
      request: request ?? this.request,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isOtpSent: isOtpSent ?? this.isOtpSent,
      isOtpVerified: isOtpVerified ?? this.isOtpVerified,
    );
  }
}

final registrationProvider =
    StateNotifierProvider.autoDispose<RegistrationNotifier, RegistrationState>(
        (ref) {
  final repository = ref.watch(authRepositoryProvider);
  return RegistrationNotifier(repository);
});

class RegistrationNotifier extends StateNotifier<RegistrationState> {
  final AuthRepository _repository;

  RegistrationNotifier(this._repository)
      : super(RegistrationState(
          request: RegistrationRequest(
            fullName: '',
            phoneNumber: '',
            email: '',
            driverType: 'SELF_OWNED',
          ),
        ));
  void setStep(int step) {
    state = state.copyWith(
      currentStep: step,
      clearError: true,
    );
  }

  void updateRequest(RegistrationRequest request) =>
      state = state.copyWith(request: request);

  void setFullName(String value) =>
      state = state.copyWith(request: state.request.copyWith(fullName: value));

  void setFirstName(String value) {
    final full = '${value.trim()} ${state.request.lastName.trim()}'.trim();
    state = state.copyWith(
      request: state.request.copyWith(firstName: value, fullName: full),
    );
  }

  void setLastName(String value) {
    final full = '${state.request.firstName.trim()} ${value.trim()}'.trim();
    state = state.copyWith(
      request: state.request.copyWith(lastName: value, fullName: full),
    );
  }
  void setPhoneNumber(String value) => state =
      state.copyWith(request: state.request.copyWith(phoneNumber: value));
  void setEmail(String value) =>
      state = state.copyWith(request: state.request.copyWith(email: value));
  void setDriverType(String value) => state =
      state.copyWith(request: state.request.copyWith(driverType: value));
  void toggleSelectedService(String service) {
    final normalizedService = service.trim().toUpperCase();

    if (normalizedService.isEmpty) {
      return;
    }

    // Single-selection: selecting Cab Booking replaces Food & Grocery.
    final selectedServices = <String>[normalizedService];

    final hasCabService = selectedServices.contains(
      'CAB_BOOKING',
    );

    state = state.copyWith(
      request: state.request.copyWith(
        selectedServices: List<String>.unmodifiable(
          selectedServices,
        ),
        driverType: hasCabService ? state.request.driverType : 'SELF_OWNED',
      ),
      clearError: true,
    );
  }

  void toggleFoodAndGroceryService() {
    // Single-selection: selecting Food & Grocery replaces Cab Booking.
    const selectedServices = <String>['FOOD_DELIVERY', 'GROCERY_DELIVERY'];

    state = state.copyWith(
      request: state.request.copyWith(
        selectedServices: List<String>.unmodifiable(selectedServices),
        driverType: 'SELF_OWNED',
      ),
      clearError: true,
    );
  }

  bool isServiceSelected(String service) {
    return state.request.selectedServices.contains(
      service.trim().toUpperCase(),
    );
  }

  void setSupplierCode(String value) => state =
      state.copyWith(request: state.request.copyWith(supplierCode: value));
  void setVehicleType(String value) => state =
      state.copyWith(request: state.request.copyWith(vehicleType: value));
  void setVehicleNumber(String value) => state =
      state.copyWith(request: state.request.copyWith(vehicleNumber: value));
  void setVehicleMake(String value) {
    state = state.copyWith(
      request: state.request.copyWith(
        vehicleMake: value.trim(),
      ),
    );
  }

  void setVehicleModel(String value) {
    state = state.copyWith(
      request: state.request.copyWith(
        vehicleModel: value.trim(),
      ),
    );
  }

  void setCabVehicleCategory(String value) => state = state.copyWith(
      request: state.request.copyWith(cabVehicleCategory: value));
  void setCabVehicleMake(String value) => state =
      state.copyWith(request: state.request.copyWith(cabVehicleMake: value));
  void setCabVehicleModel(String value) => state =
      state.copyWith(request: state.request.copyWith(cabVehicleModel: value));
  void setCabVehicleYear(String value) => state =
      state.copyWith(request: state.request.copyWith(cabVehicleYear: value));
  void setCabVehicleColor(String value) => state =
      state.copyWith(request: state.request.copyWith(cabVehicleColor: value));
  void setCabVehiclePlateNumber(String value) => state = state.copyWith(
      request: state.request.copyWith(cabVehiclePlateNumber: value));
  void setCabVehicleVin(String value) => state =
      state.copyWith(request: state.request.copyWith(cabVehicleVin: value));
  void setCabVehicleFuelType(String value) => state = state.copyWith(
      request: state.request.copyWith(cabVehicleFuelType: value));
  void setCabVehicleSeats(String value) => state =
      state.copyWith(request: state.request.copyWith(cabVehicleSeats: value));
  void setVehiclePhotoFrontPath(String path) => state = state.copyWith(
      request: state.request.copyWith(vehiclePhotoFrontPath: path));
  void setVehiclePhotoBackPath(String path) => state = state.copyWith(
      request: state.request.copyWith(vehiclePhotoBackPath: path));
  void setVehiclePhotoSidePath(String path) => state = state.copyWith(
      request: state.request.copyWith(vehiclePhotoSidePath: path));
  void setVehiclePhotoRightSidePath(String path) => state = state.copyWith(
      request: state.request.copyWith(vehiclePhotoRightSidePath: path));
  void setVehiclePhotoInteriorPath(String path) => state = state.copyWith(
      request: state.request.copyWith(vehiclePhotoInteriorPath: path));
  void setVehicleRegistrationDocumentPath(String path) => state = state.copyWith(
      request: state.request.copyWith(vehicleRegistrationDocumentPath: path));
  void setRoadworthinessDocumentPath(String path) => state = state.copyWith(
      request: state.request.copyWith(roadworthinessDocumentPath: path));
  void setTaxiLicenseDocumentPath(String path) => state = state.copyWith(
      request: state.request.copyWith(taxiLicenseDocumentPath: path));
  void setComplianceDocType(String value) => state = state.copyWith(
      request: state.request.copyWith(complianceDocType: value));
  void setOperatorLicenceCategory(String value) => state = state.copyWith(
      request: state.request.copyWith(operatorLicenceCategory: value));
  void setOperatorLicenceNumber(String value) => state = state.copyWith(
      request: state.request.copyWith(operatorLicenceNumber: value));
  void setOperatorLicenceIssueDate(String value) => state = state.copyWith(
      request: state.request.copyWith(operatorLicenceIssueDate: value));
  void setOperatorLicenceExpiryDate(String value) => state = state.copyWith(
      request: state.request.copyWith(operatorLicenceExpiryDate: value));
  void setOperatorLicenceDocumentPath(String path) => state = state.copyWith(
      request: state.request.copyWith(operatorLicenceDocumentPath: path));
  void setPublicLiabilityPolicyNumber(String value) => state = state.copyWith(
      request: state.request.copyWith(publicLiabilityPolicyNumber: value));
  void setPublicLiabilityProvider(String value) => state = state.copyWith(
      request: state.request.copyWith(publicLiabilityProvider: value));
  void setPublicLiabilityIssueDate(String value) => state = state.copyWith(
      request: state.request.copyWith(publicLiabilityIssueDate: value));
  void setPublicLiabilityExpiryDate(String value) => state = state.copyWith(
      request: state.request.copyWith(publicLiabilityExpiryDate: value));
  void setPublicLiabilityCoverageType(String value) => state = state.copyWith(
      request: state.request.copyWith(publicLiabilityCoverageType: value));

  void setLicensePath(String value) => state = state.copyWith(
      request: state.request.copyWith(drivingLicensePath: value));
  void setLicenseBackPath(String value) => state = state.copyWith(
      request: state.request.copyWith(drivingLicenseBackPath: value));
  void setAadhaar(String value) => state =
      state.copyWith(request: state.request.copyWith(aadhaarNumber: value));
  void setProfileImage(String value) => state =
      state.copyWith(request: state.request.copyWith(profileImagePath: value));

  // Additional Identity Details
  void setDateOfBirth(String value) => state =
      state.copyWith(request: state.request.copyWith(dateOfBirth: value));
  void setNationality(String value) => state =
      state.copyWith(request: state.request.copyWith(nationality: value));
  void setCountryOfResidence(String value) => state = state.copyWith(
      request: state.request.copyWith(countryOfResidence: value));
  void setNationalId(String value) => state =
      state.copyWith(request: state.request.copyWith(nationalId: value));
  void setEmergencyContactName(String value) => state = state.copyWith(
      request: state.request.copyWith(emergencyContactName: value));
  void setEmergencyContactPhone(String value) => state = state.copyWith(
      request: state.request.copyWith(emergencyContactPhone: value));
  void setHomeAddress(String value) => state =
      state.copyWith(request: state.request.copyWith(homeAddress: value));

  // Driver Credentials
  void setLicenseNumber(String value) => state =
      state.copyWith(request: state.request.copyWith(licenseNumber: value));
  void setLicenseCategory(String value) => state =
      state.copyWith(request: state.request.copyWith(licenseCategory: value));
  void setLicenseIssueDate(String value) => state =
      state.copyWith(request: state.request.copyWith(licenseIssueDate: value));
  void setLicenseExpiryDate(String value) => state =
      state.copyWith(request: state.request.copyWith(licenseExpiryDate: value));
  void setLicenseIssuingCountry(String value) => state = state.copyWith(
      request: state.request.copyWith(licenseIssuingCountry: value));
  void setCpcCertificateNumber(String value) => state = state.copyWith(
      request: state.request.copyWith(cpcCertificateNumber: value));
  void setTaxiPhvLicenseNumber(String value) => state = state.copyWith(
      request: state.request.copyWith(taxiPhvLicenseNumber: value));
  void setCpcDocumentPath(String value) => state =
      state.copyWith(request: state.request.copyWith(cpcDocumentPath: value));
  void setIdCardDocumentPath(String value) => state = state.copyWith(
      request: state.request.copyWith(idCardDocumentPath: value));
  void setPoliceConductDocumentPath(String value) => state = state.copyWith(
      request: state.request.copyWith(policeConductDocumentPath: value));
  void setProofOfAddressDocumentPath(String value) => state = state.copyWith(
      request: state.request.copyWith(proofOfAddressDocumentPath: value));
  void setMedicalCertificateDocumentPath(String value) =>
      state = state.copyWith(
          request:
              state.request.copyWith(medicalCertificateDocumentPath: value));
  void setWorkPermitDocumentPath(String value) => state = state.copyWith(
      request: state.request.copyWith(workPermitDocumentPath: value));

  // Vehicle & Insurance Setters
  void setInsurancePolicyNumber(String value) => state = state.copyWith(
      request: state.request.copyWith(insurancePolicyNumber: value));
  void setInsuranceDocumentPath(String value) => state = state.copyWith(
      request: state.request.copyWith(insuranceDocumentPath: value));

  // Extra Documents Setters
  void addExtraDocument() {
    final docs = List<Map<String, String>>.from(state.request.extraDocuments);
    docs.add({'name': '', 'path': ''});
    state =
        state.copyWith(request: state.request.copyWith(extraDocuments: docs));
  }

  void updateExtraDocumentName(int index, String name) {
    final docs = List<Map<String, String>>.from(state.request.extraDocuments);
    docs[index] = {'name': name, 'path': docs[index]['path']!};
    state =
        state.copyWith(request: state.request.copyWith(extraDocuments: docs));
  }

  void updateExtraDocumentPath(int index, String path) {
    final docs = List<Map<String, String>>.from(state.request.extraDocuments);
    docs[index] = {'name': docs[index]['name']!, 'path': path};
    state =
        state.copyWith(request: state.request.copyWith(extraDocuments: docs));
  }

  void removeExtraDocument(int index) {
    final docs = List<Map<String, String>>.from(state.request.extraDocuments);
    docs.removeAt(index);
    state =
        state.copyWith(request: state.request.copyWith(extraDocuments: docs));
  }

  void clearError() => state = state.copyWith(clearError: true);

  void resetOtp() {
    state = state.copyWith(
        isOtpSent: false,
        isOtpVerified: false,
        errorMessage: null,
        clearError: true);
  }

  Future<bool> sendRegisterOtp(String phoneNumber) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.sendRegisterOtp(phoneNumber);
    switch (result) {
      case ApiSuccess():
        state = state.copyWith(isLoading: false, isOtpSent: true);
        setPhoneNumber(phoneNumber);
        return true;
      case ApiFailure(:final exception):
        state =
            state.copyWith(isLoading: false, errorMessage: exception.message);
        return false;
    }
  }

  Future<bool> verifyRegisterOtp(String phoneNumber, String otp) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.verifyRegisterOtp(phoneNumber, otp);
    switch (result) {
      case ApiSuccess():
        state = state.copyWith(isLoading: false, isOtpVerified: true);
        return true;
      case ApiFailure(:final exception):
        state =
            state.copyWith(isLoading: false, errorMessage: exception.message);
        return false;
    }
  }

  Future<bool> register() async {
    state = state.copyWith(isLoading: true, clearError: true);

    final result = await _repository.register(state.request.toJson());

    switch (result) {
      case ApiSuccess():
        state = state.copyWith(isLoading: false);
        return true;
      case ApiFailure(:final exception):
        state =
            state.copyWith(isLoading: false, errorMessage: exception.message);
        return false;
    }
  }
}
