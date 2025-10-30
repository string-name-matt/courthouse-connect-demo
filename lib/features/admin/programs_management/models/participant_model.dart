// lib/features/admin/programs_management/models/participant_model.dart

class ParticipantModel {
  final String id;
  final String name;
  final String email;
  final String team; // Optional: Assign to a specific team/group
  final String phoneNumber;
  final String businessId;

  ParticipantModel({
    required this.id,
    required this.name,
    required this.email,
    required this.team,
    required this.phoneNumber,
    required this.businessId,
  });

  factory ParticipantModel.fromMap(Map<String, dynamic> data, String documentId) {
    return ParticipantModel(
      id: documentId,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      team: data['team'] ?? '',
      phoneNumber: data['phoneNumber'] ?? '',
      businessId: data['businessId'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'team': team,
      'phoneNumber': phoneNumber,
      'businessId' : businessId
    };
  }
}
