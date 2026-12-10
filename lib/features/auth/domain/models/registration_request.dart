import 'dart:convert';

class RegistrationRequest {
  final String fullName;
  final String firstName;
  final String lastName;
  final String phoneNumber;
  final String email;
  final String driverType; // 'FLEET' or 'SELF_OWNED'
  final List<String> selectedServices;
  final String? supplierCode;
  final String? vehicleType;
  final String? vehicleNumber;
  final String? vehicleMake;
  final String? vehicleModel;
  final String? drivingLicensePath;
  final String? drivingLicenseBackPath;
  final String? aadhaarNumber;
  final String? profileImagePath;

  // Identity / Contact Info
  final String? dateOfBirth;
  final String? nationality;
  final String? countryOfResidence;
  final String? nationalId;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final String? homeAddress;

  // Driver Credentials
  final String? licenseNumber;
  final String? licenseCategory;
  final String? licenseIssueDate;
  final String? licenseExpiryDate;
  final String? licenseIssuingCountry;
  final String? cpcCertificateNumber;
  final String? taxiPhvLicenseNumber;
  final String? cpcDocumentPath;

  // New specific documents
  final String? idCardDocumentPath;
  final String? policeConductDocumentPath;
  final String? proofOfAddressDocumentPath;
  final String? medicalCertificateDocumentPath;
  final String? workPermitDocumentPath;

  // Vehicle & Insurance
  final String? insurancePolicyNumber;
  final String? insuranceDocumentPath;

  // Individual Cab Vehicle Details & Documents (SELF_OWNED + CAB_BOOKING)
  final String? cabVehicleCategory;
  final String? cabVehicleMake;
  final String? cabVehicleModel;
  final String? cabVehicleYear;
  final String? cabVehicleColor;
  final String? cabVehiclePlateNumber;
  final String? cabVehicleVin;
  final String? cabVehicleFuelType;
  final String? cabVehicleSeats;
  final String? vehiclePhotoFrontPath;
  final String? vehiclePhotoBackPath;
  final String? vehiclePhotoSidePath;
  final String? vehiclePhotoRightSidePath;
  final String? vehiclePhotoInteriorPath;
  final String? vehicleRegistrationDocumentPath;
  final String? roadworthinessDocumentPath;
  final String? taxiLicenseDocumentPath;
  final String? complianceDocType;
  final String? operatorLicenceCategory;
  final String? operatorLicenceNumber;
  final String? operatorLicenceIssueDate;
  final String? operatorLicenceExpiryDate;
  final String? operatorLicenceDocumentPath;
  final String? publicLiabilityPolicyNumber;
  final String? publicLiabilityProvider;
  final String? publicLiabilityIssueDate;
  final String? publicLiabilityExpiryDate;
  final String? publicLiabilityCoverageType;

  // Extra dynamic documents
  final List<Map<String, String>> extraDocuments;

  RegistrationRequest({
    required this.fullName,
    this.firstName = '',
    this.lastName = '',
    required this.phoneNumber,
    required this.email,
    required this.driverType,
    this.selectedServices = const <String>[],
    this.supplierCode,
    this.vehicleType,
    this.vehicleNumber,
    this.vehicleMake,
    this.vehicleModel,
    this.drivingLicensePath,
    this.drivingLicenseBackPath,
    this.aadhaarNumber,
    this.profileImagePath,
    this.dateOfBirth,
    this.nationality,
    this.countryOfResidence,
    this.nationalId,
    this.emergencyContactName,
    this.emergencyContactPhone,
    this.homeAddress,
    this.licenseNumber,
    this.licenseCategory,
    this.licenseIssueDate,
    this.licenseExpiryDate,
    this.licenseIssuingCountry,
    this.cpcCertificateNumber,
    this.taxiPhvLicenseNumber,
    this.cpcDocumentPath,
    this.idCardDocumentPath,
    this.policeConductDocumentPath,
    this.proofOfAddressDocumentPath,
    this.medicalCertificateDocumentPath,
    this.workPermitDocumentPath,
    this.insurancePolicyNumber,
    this.insuranceDocumentPath,
    this.cabVehicleCategory,
    this.cabVehicleMake,
    this.cabVehicleModel,
    this.cabVehicleYear,
    this.cabVehicleColor,
    this.cabVehiclePlateNumber,
    this.cabVehicleVin,
    this.cabVehicleFuelType,
    this.cabVehicleSeats,
    this.vehiclePhotoFrontPath,
    this.vehiclePhotoBackPath,
    this.vehiclePhotoSidePath,
    this.vehiclePhotoRightSidePath,
    this.vehiclePhotoInteriorPath,
    this.vehicleRegistrationDocumentPath,
    this.roadworthinessDocumentPath,
    this.taxiLicenseDocumentPath,
    this.complianceDocType,
    this.operatorLicenceCategory,
    this.operatorLicenceNumber,
    this.operatorLicenceIssueDate,
    this.operatorLicenceExpiryDate,
    this.operatorLicenceDocumentPath,
    this.publicLiabilityPolicyNumber,
    this.publicLiabilityProvider,
    this.publicLiabilityIssueDate,
    this.publicLiabilityExpiryDate,
    this.publicLiabilityCoverageType,
    this.extraDocuments = const [],
  });

  static String _capitalizeWords(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return trimmed;
    return trimmed
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  Map<String, dynamic> toJson() {
    return {
      'fullName': fullName,
      if (firstName.trim().isNotEmpty) 'firstName': firstName.trim(),
      if (lastName.trim().isNotEmpty) 'lastName': lastName.trim(),
      'phoneNumber': phoneNumber,
      'email': email,
      'driverType': driverType,
      'selectedServices': selectedServices,
      if (supplierCode != null) 'supplierCode': supplierCode,
      if (vehicleType != null && vehicleType!.trim().isNotEmpty)
        'vehicleType': vehicleType!.trim().toUpperCase(),
      if (vehicleNumber != null && vehicleNumber!.trim().isNotEmpty)
        'vehicleNumber': vehicleNumber!.trim().toUpperCase(),
      if (vehicleMake != null && vehicleMake!.trim().isNotEmpty)
        'vehicleMake': vehicleMake!.trim(),
      if (vehicleModel != null && vehicleModel!.trim().isNotEmpty)
        'vehicleModel': vehicleModel!.trim(),
      'drivingLicense': drivingLicensePath,
      'drivingLicenseBack': drivingLicenseBackPath,
      'aadhaarNumber': (aadhaarNumber ?? nationalId)?.trim().toUpperCase(),
      'profileImage': profileImagePath,
      'dateOfBirth': dateOfBirth,
      'nationality': nationality,
      'countryOfResidence': countryOfResidence,
      'nationalId': nationalId?.trim().toUpperCase(),
      if (emergencyContactName != null && emergencyContactPhone != null)
        'emergencyContacts': jsonEncode([
          {
            'name': emergencyContactName,
            'phone': emergencyContactPhone,
          }
        ]),
      if (cabVehicleCategory != null && cabVehicleCategory!.trim().isNotEmpty)
        'cabVehicleCategory': cabVehicleCategory!.trim().toUpperCase(),
      if (cabVehicleMake != null && cabVehicleMake!.trim().isNotEmpty)
        'cabVehicleMake': _capitalizeWords(cabVehicleMake!),
      if (cabVehicleModel != null && cabVehicleModel!.trim().isNotEmpty)
        'cabVehicleModel': _capitalizeWords(cabVehicleModel!),
      if (cabVehicleYear != null && cabVehicleYear!.trim().isNotEmpty)
        'cabVehicleYear': cabVehicleYear!.trim(),
      if (cabVehicleColor != null && cabVehicleColor!.trim().isNotEmpty)
        'cabVehicleColor': _capitalizeWords(cabVehicleColor!),
      if (cabVehiclePlateNumber != null && cabVehiclePlateNumber!.trim().isNotEmpty)
        'cabVehiclePlateNumber': cabVehiclePlateNumber!.trim().toUpperCase(),
      if (cabVehicleVin != null && cabVehicleVin!.trim().isNotEmpty)
        'cabVehicleVin': cabVehicleVin!.trim().toUpperCase(),
      if (cabVehicleFuelType != null && cabVehicleFuelType!.trim().isNotEmpty)
        'cabVehicleFuelType': cabVehicleFuelType!.trim().toUpperCase(),
      if (cabVehicleSeats != null && cabVehicleSeats!.trim().isNotEmpty)
        'cabVehicleSeats': cabVehicleSeats!.trim(),
      'vehiclePhotoFront': vehiclePhotoFrontPath,
      'vehiclePhotoBack': vehiclePhotoBackPath,
      'vehiclePhotoSide': vehiclePhotoSidePath,
      'vehiclePhotoRightSide': vehiclePhotoRightSidePath,
      'vehiclePhotoInterior': vehiclePhotoInteriorPath,
      'vehicleRegistrationDocument': vehicleRegistrationDocumentPath,
      'roadworthinessDocument': roadworthinessDocumentPath,
      'taxiLicenseDocument': taxiLicenseDocumentPath,
      'operatorLicenceDocument': operatorLicenceDocumentPath,
      if (complianceDocType != null && complianceDocType!.trim().isNotEmpty)
        'complianceDocType': complianceDocType!.trim(),
      if (operatorLicenceCategory != null &&
          operatorLicenceCategory!.trim().isNotEmpty)
        'operatorLicenceCategory': operatorLicenceCategory!.trim(),
      if (operatorLicenceNumber != null &&
          operatorLicenceNumber!.trim().isNotEmpty)
        'operatorLicenceNumber': operatorLicenceNumber!.trim().toUpperCase(),
      if (operatorLicenceIssueDate != null &&
          operatorLicenceIssueDate!.trim().isNotEmpty)
        'operatorLicenceIssueDate': operatorLicenceIssueDate!.trim(),
      if (operatorLicenceExpiryDate != null &&
          operatorLicenceExpiryDate!.trim().isNotEmpty)
        'operatorLicenceExpiryDate': operatorLicenceExpiryDate!.trim(),
      if (publicLiabilityPolicyNumber != null &&
          publicLiabilityPolicyNumber!.trim().isNotEmpty)
        'publicLiabilityPolicyNumber':
            publicLiabilityPolicyNumber!.trim().toUpperCase(),
      if (publicLiabilityProvider != null &&
          publicLiabilityProvider!.trim().isNotEmpty)
        'publicLiabilityProvider': _capitalizeWords(publicLiabilityProvider!),
      if (publicLiabilityIssueDate != null &&
          publicLiabilityIssueDate!.trim().isNotEmpty)
        'publicLiabilityIssueDate': publicLiabilityIssueDate!.trim(),
      if (publicLiabilityExpiryDate != null &&
          publicLiabilityExpiryDate!.trim().isNotEmpty)
        'publicLiabilityExpiryDate': publicLiabilityExpiryDate!.trim(),
      if (publicLiabilityCoverageType != null &&
          publicLiabilityCoverageType!.trim().isNotEmpty)
        'publicLiabilityCoverageType':
            _capitalizeWords(publicLiabilityCoverageType!),
      'homeAddress': homeAddress,
      'licenseNumber': licenseNumber?.trim().toUpperCase(),
      'licenseCategory': licenseCategory?.trim().toUpperCase(),
      'licenseIssueDate': licenseIssueDate,
      'licenseExpiryDate': licenseExpiryDate,
      'licenseIssuingCountry': licenseIssuingCountry != null
          ? _capitalizeWords(licenseIssuingCountry!)
          : null,
      'cpcCertificateNumber': cpcCertificateNumber?.trim().toUpperCase(),
      'taxiPhvLicenseNumber': taxiPhvLicenseNumber?.trim().toUpperCase(),
      'cpcDocument': cpcDocumentPath,
      'idCardDocument': idCardDocumentPath,
      'policeConductDocument': policeConductDocumentPath,
      'proofOfAddressDocument': proofOfAddressDocumentPath,
      'medicalCertificateDocument': medicalCertificateDocumentPath,
      'workPermitDocument': workPermitDocumentPath,
      'insurancePolicyNumber': insurancePolicyNumber,
      'insuranceDocument': insuranceDocumentPath,
      'extraDocuments': extraDocuments,
    };
  }

  RegistrationRequest copyWith({
    String? fullName,
    String? firstName,
    String? lastName,
    String? phoneNumber,
    String? email,
    String? driverType,
    List<String>? selectedServices,
    String? supplierCode,
    String? vehicleType,
    String? vehicleNumber,
    String? vehicleMake,
    String? vehicleModel,
    String? drivingLicensePath,
    String? drivingLicenseBackPath,
    String? aadhaarNumber,
    String? profileImagePath,
    String? dateOfBirth,
    String? nationality,
    String? countryOfResidence,
    String? nationalId,
    String? emergencyContactName,
    String? emergencyContactPhone,
    String? homeAddress,
    String? licenseNumber,
    String? licenseCategory,
    String? licenseIssueDate,
    String? licenseExpiryDate,
    String? licenseIssuingCountry,
    String? cpcCertificateNumber,
    String? taxiPhvLicenseNumber,
    String? cpcDocumentPath,
    String? idCardDocumentPath,
    String? policeConductDocumentPath,
    String? proofOfAddressDocumentPath,
    String? medicalCertificateDocumentPath,
    String? workPermitDocumentPath,
    String? insurancePolicyNumber,
    String? insuranceDocumentPath,
    String? cabVehicleCategory,
    String? cabVehicleMake,
    String? cabVehicleModel,
    String? cabVehicleYear,
    String? cabVehicleColor,
    String? cabVehiclePlateNumber,
    String? cabVehicleVin,
    String? cabVehicleFuelType,
    String? cabVehicleSeats,
    String? vehiclePhotoFrontPath,
    String? vehiclePhotoBackPath,
    String? vehiclePhotoSidePath,
    String? vehiclePhotoRightSidePath,
    String? vehiclePhotoInteriorPath,
    String? vehicleRegistrationDocumentPath,
    String? roadworthinessDocumentPath,
    String? taxiLicenseDocumentPath,
    String? complianceDocType,
    String? operatorLicenceCategory,
    String? operatorLicenceNumber,
    String? operatorLicenceIssueDate,
    String? operatorLicenceExpiryDate,
    String? operatorLicenceDocumentPath,
    String? publicLiabilityPolicyNumber,
    String? publicLiabilityProvider,
    String? publicLiabilityIssueDate,
    String? publicLiabilityExpiryDate,
    String? publicLiabilityCoverageType,
    List<Map<String, String>>? extraDocuments,
  }) {
    return RegistrationRequest(
      fullName: fullName ?? this.fullName,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      driverType: driverType ?? this.driverType,
      selectedServices: selectedServices ?? this.selectedServices,
      supplierCode: supplierCode ?? this.supplierCode,
      vehicleType: vehicleType ?? this.vehicleType,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      vehicleMake: vehicleMake ?? this.vehicleMake,
      vehicleModel: vehicleModel ?? this.vehicleModel,
      drivingLicensePath: drivingLicensePath ?? this.drivingLicensePath,
      drivingLicenseBackPath:
          drivingLicenseBackPath ?? this.drivingLicenseBackPath,
      aadhaarNumber: aadhaarNumber ?? this.aadhaarNumber,
      profileImagePath: profileImagePath ?? this.profileImagePath,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      nationality: nationality ?? this.nationality,
      countryOfResidence: countryOfResidence ?? this.countryOfResidence,
      nationalId: nationalId ?? this.nationalId,
      emergencyContactName: emergencyContactName ?? this.emergencyContactName,
      emergencyContactPhone:
          emergencyContactPhone ?? this.emergencyContactPhone,
      homeAddress: homeAddress ?? this.homeAddress,
      licenseNumber: licenseNumber ?? this.licenseNumber,
      licenseCategory: licenseCategory ?? this.licenseCategory,
      licenseIssueDate: licenseIssueDate ?? this.licenseIssueDate,
      licenseExpiryDate: licenseExpiryDate ?? this.licenseExpiryDate,
      licenseIssuingCountry:
          licenseIssuingCountry ?? this.licenseIssuingCountry,
      cpcCertificateNumber: cpcCertificateNumber ?? this.cpcCertificateNumber,
      taxiPhvLicenseNumber: taxiPhvLicenseNumber ?? this.taxiPhvLicenseNumber,
      cpcDocumentPath: cpcDocumentPath ?? this.cpcDocumentPath,
      idCardDocumentPath: idCardDocumentPath ?? this.idCardDocumentPath,
      policeConductDocumentPath:
          policeConductDocumentPath ?? this.policeConductDocumentPath,
      proofOfAddressDocumentPath:
          proofOfAddressDocumentPath ?? this.proofOfAddressDocumentPath,
      medicalCertificateDocumentPath:
          medicalCertificateDocumentPath ?? this.medicalCertificateDocumentPath,
      workPermitDocumentPath:
          workPermitDocumentPath ?? this.workPermitDocumentPath,
      insurancePolicyNumber:
          insurancePolicyNumber ?? this.insurancePolicyNumber,
      insuranceDocumentPath:
          insuranceDocumentPath ?? this.insuranceDocumentPath,
      cabVehicleCategory: cabVehicleCategory ?? this.cabVehicleCategory,
      cabVehicleMake: cabVehicleMake ?? this.cabVehicleMake,
      cabVehicleModel: cabVehicleModel ?? this.cabVehicleModel,
      cabVehicleYear: cabVehicleYear ?? this.cabVehicleYear,
      cabVehicleColor: cabVehicleColor ?? this.cabVehicleColor,
      cabVehiclePlateNumber:
          cabVehiclePlateNumber ?? this.cabVehiclePlateNumber,
      cabVehicleVin: cabVehicleVin ?? this.cabVehicleVin,
      cabVehicleFuelType: cabVehicleFuelType ?? this.cabVehicleFuelType,
      cabVehicleSeats: cabVehicleSeats ?? this.cabVehicleSeats,
      vehiclePhotoFrontPath:
          vehiclePhotoFrontPath ?? this.vehiclePhotoFrontPath,
      vehiclePhotoBackPath: vehiclePhotoBackPath ?? this.vehiclePhotoBackPath,
      vehiclePhotoSidePath: vehiclePhotoSidePath ?? this.vehiclePhotoSidePath,
      vehiclePhotoRightSidePath:
          vehiclePhotoRightSidePath ?? this.vehiclePhotoRightSidePath,
      vehiclePhotoInteriorPath:
          vehiclePhotoInteriorPath ?? this.vehiclePhotoInteriorPath,
      vehicleRegistrationDocumentPath: vehicleRegistrationDocumentPath ??
          this.vehicleRegistrationDocumentPath,
      roadworthinessDocumentPath:
          roadworthinessDocumentPath ?? this.roadworthinessDocumentPath,
      taxiLicenseDocumentPath:
          taxiLicenseDocumentPath ?? this.taxiLicenseDocumentPath,
      complianceDocType: complianceDocType ?? this.complianceDocType,
      operatorLicenceCategory:
          operatorLicenceCategory ?? this.operatorLicenceCategory,
      operatorLicenceNumber:
          operatorLicenceNumber ?? this.operatorLicenceNumber,
      operatorLicenceIssueDate:
          operatorLicenceIssueDate ?? this.operatorLicenceIssueDate,
      operatorLicenceExpiryDate:
          operatorLicenceExpiryDate ?? this.operatorLicenceExpiryDate,
      operatorLicenceDocumentPath:
          operatorLicenceDocumentPath ?? this.operatorLicenceDocumentPath,
      publicLiabilityPolicyNumber:
          publicLiabilityPolicyNumber ?? this.publicLiabilityPolicyNumber,
      publicLiabilityProvider:
          publicLiabilityProvider ?? this.publicLiabilityProvider,
      publicLiabilityIssueDate:
          publicLiabilityIssueDate ?? this.publicLiabilityIssueDate,
      publicLiabilityExpiryDate:
          publicLiabilityExpiryDate ?? this.publicLiabilityExpiryDate,
      publicLiabilityCoverageType:
          publicLiabilityCoverageType ?? this.publicLiabilityCoverageType,
      extraDocuments: extraDocuments ?? this.extraDocuments,
    );
  }
}
