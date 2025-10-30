// lib/models/article_model.dart (assuming file path)

import 'package:cloud_firestore/cloud_firestore.dart';

class ArticleAttachment {
  final String name;
  final String url;
  final String type;
  final int sizeBytes;

  ArticleAttachment({
    required this.name,
    required this.url,
    required this.type,
    required this.sizeBytes,
  });

  factory ArticleAttachment.fromJson(Map<String, dynamic> json) {
    return ArticleAttachment(
      name: json['name'] ?? '',
      url: json['url'] ?? '',
      type: json['type'] ?? '',
      sizeBytes: json['sizeBytes'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'url': url,
      'type': type,
      'sizeBytes': sizeBytes,
    };
  }
}

class Article {
  final String id;
  final String title;
  final String description;
  final String? club;
  final String imageUrl;
  final String? videoUrl;
  final String? authorName;
  final String? thumbnailUrl;
  final DateTime date;
  final DateTime? startDateTime;
  final DateTime? endDateTime;
  final List<String> targetJobTitles;
  final bool targetInstructors;
  final bool isPinned;
  final bool notificationSent;
  final String? sourceLink;
  final List<String> likes;
  final int commentCount;
  final List<String> viewedBy;
  final List<ArticleAttachment> attachments;
  
  // Recurring article fields
  final bool isRecurring;
  final String? recurringType; // 'weekly', 'monthly', 'yearly'
  final int? recurringInterval; // every X weeks/months/years
  final String? recurringDayOfWeek; // 'monday', 'tuesday', etc. for weekly
  final int? recurringDayOfMonth; // day of month (1-31) for monthly
  final String? recurringWeekOfMonth; // 'first', 'second', 'third', 'fourth', 'last' for monthly
  final DateTime? recurringEndDate; // when to stop recurring
  final String? parentRecurringId; // reference to original recurring article
  
  // Duration fields for recurring articles
  final bool hasActiveDuration; // whether this recurring article has a duration
  final String? durationType; // 'same_day', 'until_weekday', 'days_duration'
  final int? durationDays; // number of days the article stays active
  final String? durationEndWeekday; // weekday to end on ('monday', 'friday', etc.)

  Article({
    required this.id,
    required this.title,
    required this.description,
    required this.club,
    required this.imageUrl,
    required this.date,
    this.startDateTime,
    this.endDateTime,
    this.videoUrl,
    required this.authorName,
    this.thumbnailUrl,
    this.targetJobTitles = const [],
    this.targetInstructors = false,
    this.isPinned = false,
    this.notificationSent = false,
    this.sourceLink,
    this.likes = const [],
    this.commentCount = 0,
    this.viewedBy = const [],
    this.attachments = const [],
    this.isRecurring = false,
    this.recurringType,
    this.recurringInterval,
    this.recurringDayOfWeek,
    this.recurringDayOfMonth,
    this.recurringWeekOfMonth,
    this.recurringEndDate,
    this.parentRecurringId,
    this.hasActiveDuration = false,
    this.durationType,
    this.durationDays,
    this.durationEndWeekday,
  });

  factory Article.fromJson(Map<String, dynamic> json, String id) {
    return Article(
      id: id,
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
      videoUrl: json['videoUrl'],
      authorName: json['authorName'],
      thumbnailUrl: json['thumbnailUrl'],
      date: (json['date'] as Timestamp).toDate(),
      startDateTime: json['startDateTime'] != null
          ? (json['startDateTime'] as Timestamp).toDate()
          : null,
      endDateTime: json['endDateTime'] != null
          ? (json['endDateTime'] as Timestamp).toDate()
          : null,
      targetJobTitles: List<String>.from(json['targetJobTitles'] ?? []),
      targetInstructors: json['targetInstructors'] ?? false,
      isPinned: json['isPinned'] ?? false,
      club: json['club'],
      notificationSent: json['notificationSent'] ?? false,
      sourceLink: json['sourceLink'],
      likes: List<String>.from(json['likes'] ?? []),
      commentCount: json['commentCount'] ?? 0,
      viewedBy: List<String>.from(json['viewedBy'] ?? []),
      attachments: (json['attachments'] as List<dynamic>? ?? [])
          .map((e) => ArticleAttachment.fromJson(e as Map<String, dynamic>))
          .toList(),
      isRecurring: json['isRecurring'] ?? false,
      recurringType: json['recurringType'],
      recurringInterval: json['recurringInterval'],
      recurringDayOfWeek: json['recurringDayOfWeek'],
      recurringDayOfMonth: json['recurringDayOfMonth'],
      recurringWeekOfMonth: json['recurringWeekOfMonth'],
      recurringEndDate: json['recurringEndDate'] != null
          ? (json['recurringEndDate'] as Timestamp).toDate()
          : null,
      parentRecurringId: json['parentRecurringId'],
      hasActiveDuration: json['hasActiveDuration'] ?? false,
      durationType: json['durationType'],
      durationDays: json['durationDays'],
      durationEndWeekday: json['durationEndWeekday'],
    );
  }

  factory Article.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Article(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      videoUrl: data['videoUrl'],
      authorName: data['authorName'],
      thumbnailUrl: data['thumbnailUrl'],
      date: (data['date'] as Timestamp).toDate(),
      startDateTime: data['startDateTime'] != null
          ? (data['startDateTime'] as Timestamp).toDate()
          : null,
      endDateTime: data['endDateTime'] != null
          ? (data['endDateTime'] as Timestamp).toDate()
          : null,
      targetJobTitles: List<String>.from(data['targetJobTitles'] ?? []),
      targetInstructors: data['targetInstructors'] ?? false,
      isPinned: data['isPinned'] ?? false,
      club: data['club'],
      notificationSent: data['notificationSent'] ?? false,
      sourceLink: data['sourceLink'],
      likes: List<String>.from(data['likes'] ?? []),
      commentCount: data['commentCount'] ?? 0,
      viewedBy: List<String>.from(data['viewedBy'] ?? []),
      attachments: (data['attachments'] as List<dynamic>? ?? [])
          .map((e) => ArticleAttachment.fromJson(e as Map<String, dynamic>))
          .toList(),
      isRecurring: data['isRecurring'] ?? false,
      recurringType: data['recurringType'],
      recurringInterval: data['recurringInterval'],
      recurringDayOfWeek: data['recurringDayOfWeek'],
      recurringDayOfMonth: data['recurringDayOfMonth'],
      recurringWeekOfMonth: data['recurringWeekOfMonth'],
      recurringEndDate: data['recurringEndDate'] != null
          ? (data['recurringEndDate'] as Timestamp).toDate()
          : null,
      parentRecurringId: data['parentRecurringId'],
      hasActiveDuration: data['hasActiveDuration'] ?? false,
      durationType: data['durationType'],
      durationDays: data['durationDays'],
      durationEndWeekday: data['durationEndWeekday'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'imageUrl': imageUrl,
      'videoUrl': videoUrl,
      'authorName': authorName,
      'thumbnailUrl': thumbnailUrl,
      'date': Timestamp.fromDate(date),
      'startDateTime':
          startDateTime != null ? Timestamp.fromDate(startDateTime!) : null,
      'endDateTime':
          endDateTime != null ? Timestamp.fromDate(endDateTime!) : null,
      'targetJobTitles': targetJobTitles,
      'targetInstructors': targetInstructors,
      'isPinned': isPinned,
      'club': club,
      'notificationSent': notificationSent,
      'sourceLink': sourceLink,
      'likes': likes,
      'commentCount': commentCount,
      'viewedBy': viewedBy,
      'attachments': attachments.map((e) => e.toJson()).toList(),
      'isRecurring': isRecurring,
      'recurringType': recurringType,
      'recurringInterval': recurringInterval,
      'recurringDayOfWeek': recurringDayOfWeek,
      'recurringDayOfMonth': recurringDayOfMonth,
      'recurringWeekOfMonth': recurringWeekOfMonth,
      'recurringEndDate':
          recurringEndDate != null ? Timestamp.fromDate(recurringEndDate!) : null,
      'parentRecurringId': parentRecurringId,
      'hasActiveDuration': hasActiveDuration,
      'durationType': durationType,
      'durationDays': durationDays,
      'durationEndWeekday': durationEndWeekday,
    };
  }
}
