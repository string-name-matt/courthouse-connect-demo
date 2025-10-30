class MaintenanceRequest {
  final String id;
  final String status;
  final String summary;
  final String room;
  final String club;
  final String? imageUrl;
  final List<String> tags;
  final List<String> attachments;
  final List<Map<String, dynamic>> comments;

  final DateTime? createdAt;
  final Map<String, dynamic>? submittedBy;
  final Map<String, dynamic>? reportedBy;

  final String? boardType;

  MaintenanceRequest({
    required this.id,
    required this.status,
    required this.summary,
    required this.room,
    required this.club,
    this.imageUrl,
    this.tags = const [],
    this.attachments = const [],
    this.comments = const [],
    this.createdAt,
    this.submittedBy,
    this.reportedBy,
    this.boardType,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'club': club,
      'room': room,
      'summary': summary,
      'status': status,
      'tags': tags,
      'attachments': attachments,
      'comments': comments,
      'imageUrl': imageUrl,
      'createdAt': createdAt,
      'submittedBy': submittedBy,
      'reportedBy': reportedBy,
      'boardType': boardType,
    };
  }

  factory MaintenanceRequest.fromMap(String id, Map<String, dynamic> data) {
    return MaintenanceRequest(
      id: id,
      status: data['status'] ?? 'new',
      summary: data['summary'] ?? '',
      room: data['room'] ?? '',
      club: data['club'] ?? '',
      imageUrl: data['imageUrl'],
      tags: List<String>.from(data['tags'] ?? []),
      attachments: List<String>.from(data['attachments'] ?? []),
      comments: List<Map<String, dynamic>>.from(
        (data['comments'] ?? []).map((c) => Map<String, dynamic>.from(c)),
      ),
      createdAt: data['createdAt']?.toDate(),
      submittedBy: data['submittedBy'],
      reportedBy: data['reportedBy'],
      boardType: data['boardType'],
    );
  }
}
