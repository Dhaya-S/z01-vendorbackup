import 'dart:convert';

/// Dart model for the Vendor object returned from GET /api/vendors/me
class VendorModel {
  final String? id;
  final String? companyName;
  final String? contactPerson;
  final String? phone;
  final String? email;
  final String? businessType;
  final String? gstNumber;
  final String? onboardingStatus;
  final int? currentStep;
  final String? verificationStatus;
  final List<String>? serviceTypes;
  // Bank
  final String? bankName;
  final String? accountNumber;
  final String? ifscCode;
  final String? accountHolderName;
  final String? upiId;
  final String? profilePhoto;
  final String? averageRating;
  final int? totalReviews;

  const VendorModel({
    this.id,
    this.companyName,
    this.contactPerson,
    this.phone,
    this.email,
    this.businessType,
    this.gstNumber,
    this.onboardingStatus,
    this.currentStep,
    this.verificationStatus,
    this.serviceTypes,
    this.bankName,
    this.accountNumber,
    this.ifscCode,
    this.accountHolderName,
    this.upiId,
    this.profilePhoto,
    this.averageRating,
    this.totalReviews,
  });

  factory VendorModel.fromJson(Map<String, dynamic> json) {
    final bankJson = json['bank_details'] ?? json['bankDetails'];
    final Map<String, dynamic> bankMap = bankJson is Map<String, dynamic> ? bankJson : {};

    return VendorModel(
      id: json['id']?.toString(),
      companyName: json['company_name'] as String?,
      contactPerson: json['contact_person'] as String?,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      businessType: json['business_type'] as String?,
      gstNumber: json['gst_number'] as String?,
      onboardingStatus: json['onboarding_status'] as String?,
      currentStep: json['current_step'] as int?,
      verificationStatus: json['verification_status'] as String?,
      serviceTypes: _parseServiceTypes(json['service_types']),
      bankName: (json['bank_name'] ?? bankMap['bank_name']) as String?,
      accountNumber: (json['account_number'] ?? bankMap['account_number']) as String?,
      ifscCode: (json['ifsc_code'] ?? bankMap['ifsc_code']) as String?,
      accountHolderName: (json['account_holder_name'] ?? bankMap['account_holder_name']) as String?,
      upiId: (json['upi_id'] ?? bankMap['upi_id']) as String?,
      profilePhoto: json['profile_photo'] as String? ?? json['profilePhoto'] as String?,
      averageRating: json['average_rating']?.toString(),
      totalReviews: json['total_reviews'] != null ? int.tryParse(json['total_reviews'].toString()) : null,
    );
  }

  static List<String>? _parseServiceTypes(dynamic value) {
    if (value == null) return null;
    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }
    if (value is String) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is List) {
          return decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {
        // Handle postgres array syntax like "{Studios,Equipment}"
        if (value.startsWith('{') && value.endsWith('}')) {
          final inner = value.substring(1, value.length - 1);
          if (inner.isEmpty) return [];
          return inner.split(',').map((e) => e.trim().replaceAll('"', '')).toList();
        }
        return [value];
      }
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'company_name': companyName,
        'contact_person': contactPerson,
        'phone': phone,
        'email': email,
        'business_type': businessType,
        'gst_number': gstNumber,
        'onboarding_status': onboardingStatus,
        'current_step': currentStep,
        'verification_status': verificationStatus,
        'service_types': serviceTypes,
        'bank_name': bankName,
        'account_number': accountNumber,
        'ifsc_code': ifscCode,
        'account_holder_name': accountHolderName,
        'upi_id': upiId,
        'profile_photo': profilePhoto,
        'average_rating': averageRating,
        'total_reviews': totalReviews,
      };

  String get displayName =>
      contactPerson?.split(' ').first ?? companyName ?? 'Vendor';
}
