import 'package:cloud_firestore/cloud_firestore.dart';

import 'base_user.dart';

class UserModel implements BaseUser {
  final String id;
  final String firstName;
  final String lastName;
  final String? dob;
  final String phone;
  final String email;
  final String jobTitle;
  @override
  final String profilePictureUrl;
  final String? club;
  final String businessId;
  final String benefitTier;
  final bool isActive;
  final bool needsUpdate;
  final bool isInstructor;
  final int employeeNumber;
  final bool isAdmin;
  final bool requiresPasswordChange;
  final bool managerForms;
  final bool developer;
  final bool isClubDirector;
  final String? hireDate;
  final DateTime? lastActiveTime; // Already present, explicitly nullable
  final List<String> classesTaught;
  final String? fcmToken; // Add fcmToken field
  final bool isMarketing;
  final bool betaTester;
  final String? elevatePhone;
  final String? elevateExtension;
  final bool isFloater;
  final bool isHrUser;
  final String? primaryEmail;

  UserModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.dob,
    required this.phone,
    required this.email,
    required this.jobTitle,
    required this.profilePictureUrl,
    this.club,
    required this.businessId,
    required this.benefitTier,
    required this.isActive,
    required this.needsUpdate,
    required this.isInstructor,
    required this.employeeNumber,
    required this.isAdmin,
    required this.requiresPasswordChange,
    required this.managerForms,
    required this.developer,
    required this.isClubDirector,
    this.hireDate,
    this.lastActiveTime, // Optional, defaults to null if not provided
    this.classesTaught = const [], // Default empty list
    this.fcmToken, // Optional, defaults to null if not provided
    required this.isMarketing,
    this.betaTester = false,
    this.elevatePhone,
    this.elevateExtension,
    this.isFloater = false,
    this.isHrUser = false,
    this.primaryEmail,
  });

  String get profilePicture {
    return profilePictureUrl.isNotEmpty
        ? profilePictureUrl
        : 'assets/images/default_profile.png';
  }

  // ----- Factory Constructors ----- //

  factory UserModel.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return UserModel(
      id: doc.id,
      firstName: data['firstName'] ?? '',
      lastName: data['lastName'] ?? '',
      phone: _parsePhoneNumber(data['phone']),
      email: data['email'] ?? '',
      jobTitle: data['jobTitle'] ?? '',
      dob: data['dob'],
      businessId: data['businessId'] ?? '',
      benefitTier: data['benefitTier'] ?? '',
      isActive: data['isActive'] ?? false,
      needsUpdate: data['needsUpdate'] ?? false,
      isInstructor: data['isInstructor'] ?? false,
      employeeNumber: _parseEmployeeNumber(data['employeeNumber']),
      profilePictureUrl: data['profilePictureUrl'] ?? '',
      club: data['club'],
      isAdmin: data['isAdmin'] ?? false,
      requiresPasswordChange: data['requiresPasswordChange'] ?? false,
      developer: data['isDeveloper'] ?? false,
      isClubDirector: data['isClubDirector'] ?? false,
      managerForms: data['managerForms'] ?? false,
      hireDate: data['hireDate'],
      lastActiveTime: _parseLastActiveTime(data['lastActiveTime']),
      classesTaught: (data['classesTaught'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      fcmToken: data['fcmToken'] as String?,
      // Parse fcmToken
      isMarketing: data['isMarketing'] ?? false,
      betaTester: data['betaTester'] ?? false,
      elevatePhone: data['elevatePhone'] as String?,
      elevateExtension: data['elevateExtension'] as String?,
      isFloater: data['isFloater'] ?? false,
      isHrUser: data['isHrUser'] ?? false,
      primaryEmail: data['primaryEmail'] as String?,
    );
  }

  factory UserModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;

    return UserModel(
      id: doc.id,
      firstName: data['firstName'] ?? '',
      lastName: data['lastName'] ?? '',
      phone: _parsePhoneNumber(data['phone']),
      email: data['email'] ?? '',
      jobTitle: data['jobTitle'] ?? '',
      dob: data['dob'],
      businessId: data['businessId'] ?? '',
      benefitTier: data['benefitTier'] ?? '',
      employeeNumber: _parseEmployeeNumber(data['employeeNumber']),
      isActive: data['isActive'] ?? false,
      needsUpdate: data['needsUpdate'] ?? false,
      isInstructor: data['isInstructor'] ?? false,
      profilePictureUrl: data['profilePictureUrl'] ?? '',
      club: data['club'],
      isAdmin: data['isAdmin'] ?? false,
      requiresPasswordChange: data['requiresPasswordChange'] ?? false,
      developer: data['isDeveloper'] ?? false,
      isClubDirector: data['isClubDirector'] ?? false,
      managerForms: data['managerForms'] ?? false,
      hireDate: data['hireDate'],
      lastActiveTime: _parseLastActiveTime(data['lastActiveTime']),
      classesTaught: (data['classesTaught'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      fcmToken: data['fcmToken'] as String?,
      // Parse fcmToken
      isMarketing: data['isMarketing'] ?? false,
      betaTester: data['betaTester'] ?? false,
      elevatePhone: data['elevatePhone'] as String?,
      elevateExtension: data['elevateExtension'] as String?,
      isFloater: data['isFloater'] ?? false,
      isHrUser: data['isHrUser'] ?? false,
      primaryEmail: data['primaryEmail'] as String?,
    );
  }

  // ----- Helpers ----- //

  static int _parseEmployeeNumber(dynamic value) {
    if (value is int) {
      return value;
    } else if (value is String) {
      return int.tryParse(value) ?? 0;
    } else {
      return 0;
    }
  }

  static String _parsePhoneNumber(dynamic value) {
    if (value == null) return '';
    if (value is String) {
      return value;
    } else if (value is int) {
      return value.toString();
    } else {
      return value.toString();
    }
  }

  static DateTime? _parseLastActiveTime(dynamic raw) {
    if (raw == null) return null;
    if (raw is Timestamp) {
      return raw.toDate(); // Convert Firestore Timestamp to DateTime
    }
    if (raw is String) {
      try {
        return DateTime.parse(raw); // Parse ISO 8601 string to DateTime
      } catch (_) {
        return null; // Return null if parsing fails
      }
    }
    return null; // Default to null for unsupported types
  }

  // ----- toMap ----- //

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'firstName': firstName,
      'lastName': lastName,
      'phone': phone,
      'email': email,
      'jobTitle': jobTitle,
      'businessId': businessId,
      'benefitTier': benefitTier,
      'employeeNumber': employeeNumber,
      'isActive': isActive,
      'needsUpdate': needsUpdate,
      'isInstructor': isInstructor,
      'profilePictureUrl': profilePictureUrl,
      'club': club,
      'isAdmin': isAdmin,
      'requiresPasswordChange': requiresPasswordChange,
      'isDeveloper': developer,
      'isClubDirector': isClubDirector,
      'managerForms': managerForms,
      'hireDate': hireDate,
      'lastActiveTime':
          lastActiveTime != null ? Timestamp.fromDate(lastActiveTime!) : null,
      'classesTaught': classesTaught,
      'fcmToken': fcmToken, // Include fcmToken in the map
      'isMarketing': isMarketing,
      'betaTester': betaTester,
      'elevatePhone': elevatePhone,
      'elevateExtension': elevateExtension,
      'isFloater': isFloater,
      'isHrUser': isHrUser,
      'primaryEmail': primaryEmail,
    };
  }

  String get fullName => '$firstName $lastName'.trim();
}
