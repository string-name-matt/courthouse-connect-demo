import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a CPR class offering
class CPRClass {
  final String id;
  final String courseType; // 'in-person' or 'online-renewal'
  final DateTime classDate;
  final String? timeSlot; // For in-person classes
  final int maxCapacity;
  final int currentEnrollment;
  final double price;
  final bool isActive;
  final DateTime createdAt;

  CPRClass({
    required this.id,
    required this.courseType,
    required this.classDate,
    this.timeSlot,
    required this.maxCapacity,
    this.currentEnrollment = 0,
    required this.price,
    this.isActive = true,
    required this.createdAt,
  });

  factory CPRClass.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CPRClass(
      id: doc.id,
      courseType: data['courseType'] as String,
      classDate: (data['classDate'] as Timestamp).toDate(),
      timeSlot: data['timeSlot'] as String?,
      maxCapacity: data['maxCapacity'] as int,
      currentEnrollment: data['currentEnrollment'] as int? ?? 0,
      price: (data['price'] as num).toDouble(),
      isActive: data['isActive'] as bool? ?? true,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'courseType': courseType,
      'classDate': Timestamp.fromDate(classDate),
      'timeSlot': timeSlot,
      'maxCapacity': maxCapacity,
      'currentEnrollment': currentEnrollment,
      'price': price,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  bool get isFull => currentEnrollment >= maxCapacity;

  String get displayName {
    if (courseType == 'in-person') {
      return 'In-Person Class - ${_formatDate(classDate)}${timeSlot != null ? " ($timeSlot)" : ""}';
    } else {
      return 'Online (Renewal Only) - ${_formatDate(classDate)}';
    }
  }

  String _formatDate(DateTime date) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}

/// Represents a CPR registration
class CPRRegistration {
  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String classId;
  final String courseType;
  final DateTime classDate;
  final String? timeSlot;
  final double amountPaid;
  final String paymentStatus; // 'pending', 'completed', 'failed'
  final String? transactionId;
  final DateTime registeredAt;
  final String? userId; // If user is logged in

  CPRRegistration({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.classId,
    required this.courseType,
    required this.classDate,
    this.timeSlot,
    required this.amountPaid,
    this.paymentStatus = 'pending',
    this.transactionId,
    required this.registeredAt,
    this.userId,
  });

  factory CPRRegistration.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CPRRegistration(
      id: doc.id,
      firstName: data['firstName'] as String,
      lastName: data['lastName'] as String,
      email: data['email'] as String,
      phone: data['phone'] as String,
      classId: data['classId'] as String,
      courseType: data['courseType'] as String,
      classDate: (data['classDate'] as Timestamp).toDate(),
      timeSlot: data['timeSlot'] as String?,
      amountPaid: (data['amountPaid'] as num).toDouble(),
      paymentStatus: data['paymentStatus'] as String? ?? 'pending',
      transactionId: data['transactionId'] as String?,
      registeredAt: (data['registeredAt'] as Timestamp).toDate(),
      userId: data['userId'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'phone': phone,
      'classId': classId,
      'courseType': courseType,
      'classDate': Timestamp.fromDate(classDate),
      'timeSlot': timeSlot,
      'amountPaid': amountPaid,
      'paymentStatus': paymentStatus,
      'transactionId': transactionId,
      'registeredAt': Timestamp.fromDate(registeredAt),
      'userId': userId,
    };
  }

  String get fullName => '$firstName $lastName';
}