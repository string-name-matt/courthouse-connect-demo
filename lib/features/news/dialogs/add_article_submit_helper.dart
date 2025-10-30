import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../notification_system/services/notification_service.dart';
import '../../../providers/app_user_provider.dart';
import '../models/article_model.dart';
import '../utils/article_utils.dart';

Future<void> handleSubmit({
  required BuildContext context,
  required WidgetRef ref,
  required GlobalKey<FormState> formKey,
  required Uint8List? mediaData,
  required bool isVideo,
  required bool notificationSent,
  required Uint8List? thumbnailData,
  required String postType,
  required DateTime? startDateTime,
  required DateTime? endDateTime,
  required String title,
  required String? selectedClub,
  required List<String> selectedTargets,
  required List<String> specialTargets,
  required bool isPinned,
  required quill.QuillController quillController,
  required bool sendNotification,
  required bool sendPushNotification,
  required bool sendTestNotification,
  required Function(bool) setLoading,
  required String? prefillImageUrl,
  required List<Map<String, dynamic>> attachments,
  // Recurring fields
  bool isRecurring = false,
  String? recurringType,
  int? recurringInterval,
  String? recurringDayOfWeek,
  int? recurringDayOfMonth,
  String? recurringWeekOfMonth,
  DateTime? recurringEndDate,
  // Duration fields
  bool hasActiveDuration = false,
  String? durationType,
  int? durationDays,
  String? durationEndWeekday,
}) async {
  if (!formKey.currentState!.validate()) return;

  if (mediaData == null && prefillImageUrl == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Please upload an image or video.')),
    );
    return;
  }

  String? uploadedUrl;

  if (prefillImageUrl != null) {
    uploadedUrl = prefillImageUrl;
  } else {
    final fileName =
        'article_media/${DateTime.now().millisecondsSinceEpoch}.png';
    final ref = FirebaseStorage.instance.ref().child(fileName);
    await ref.putData(mediaData!, SettableMetadata(contentType: 'image/png'));
    uploadedUrl = await ref.getDownloadURL();
  }

  if (isVideo && thumbnailData == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('A cover image is required for video uploads.')),
    );
    return;
  }

  if (postType == 'Schedule Post' &&
      (startDateTime == null || endDateTime == null)) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Start and end date/time are required.')),
    );
    return;
  }

  setLoading(true);

  try {
    String? mediaUrl = uploadedUrl;

    if (mediaUrl == null && mediaData != null) {
      mediaUrl = await uploadMediaToFirebase(mediaData);
    }

    String? thumbnailUrl;

    if (isVideo) {
      if (thumbnailData == null) return;
      thumbnailUrl = await uploadThumbnailToFirebase(thumbnailData);
    }

    final delta = quillController.document.toDelta();
    final quillJson = delta.toJson();
    final encodedDescription = jsonEncode(quillJson);

    // Upload attachments to Firebase Storage
    final uploadedAttachments = <ArticleAttachment>[];
    for (final attachment in attachments) {
      final fileName = 'article_attachments/${DateTime.now().millisecondsSinceEpoch}_${attachment['name']}';
      final storageRef = FirebaseStorage.instance.ref().child(fileName);
      
      await storageRef.putData(
        attachment['data'] as Uint8List,
        SettableMetadata(contentType: _getContentType(attachment['type'])),
      );
      
      final downloadUrl = await storageRef.getDownloadURL();
      
      uploadedAttachments.add(ArticleAttachment(
        name: attachment['name'],
        url: downloadUrl,
        type: attachment['type'],
        sizeBytes: attachment['size'],
      ));
    }

    final appUser = ref.watch(appUserProvider);
    final docRef = FirebaseFirestore.instance
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('articles')
        .doc(); // generate doc ref with ID

    final articleId = docRef.id;

    final article = Article(
      id: articleId,
      title: title,
      club: selectedClub,
      description: encodedDescription,
      date: postType == 'Schedule Post' ? startDateTime! : DateTime.now(),
      imageUrl: isVideo ? '' : (mediaUrl ?? ''),
      videoUrl: isVideo ? (mediaUrl ?? '') : '',
      thumbnailUrl: isVideo ? (thumbnailUrl ?? '') : '',
      startDateTime: startDateTime,
      endDateTime: endDateTime,
      targetJobTitles: selectedTargets.contains("All")
          ? []
          : selectedTargets.where((t) => !specialTargets.contains(t)).toList(),
      targetInstructors: selectedTargets.contains("Instructors"),
      isPinned: isPinned,
      authorName: appUser.isLoaded ? appUser.fullName : null,
      notificationSent: false,
      attachments: uploadedAttachments,
      // Recurring fields
      isRecurring: isRecurring,
      recurringType: recurringType,
      recurringInterval: recurringInterval,
      recurringDayOfWeek: recurringDayOfWeek,
      recurringDayOfMonth: recurringDayOfMonth,
      recurringWeekOfMonth: recurringWeekOfMonth,
      recurringEndDate: recurringEndDate,
      hasActiveDuration: hasActiveDuration,
      durationType: durationType,
      durationDays: durationDays,
      durationEndWeekday: durationEndWeekday,
    );

    await docRef.set(article.toJson());

    final isScheduled = postType == 'Schedule Post';

    if (sendNotification && !isScheduled) {
      await NotificationService.sendArticleNotification(
        title: title,
        articleId: articleId,
        targetInstructors: article.targetInstructors,
        targetJobTitles: article.targetJobTitles,
        sendToAll: selectedTargets.contains("All"),
        sendPush: sendPushNotification,
      );
    }

    if (sendTestNotification && appUser.isLoaded) {
      await NotificationService.sendTest(
        testerId: appUser.email,
        message: "Test - A news article has been posted: $title",
      );
    }

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Article added successfully!')),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error adding article: $e')),
    );
  } finally {
    setLoading(false);
  }
}

String _getContentType(String fileType) {
  switch (fileType.toLowerCase()) {
    case 'pdf':
      return 'application/pdf';
    case 'xlsx':
    case 'xls':
      return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    case 'csv':
      return 'text/csv';
    case 'docx':
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    case 'doc':
      return 'application/msword';
    case 'txt':
      return 'text/plain';
    default:
      return 'application/octet-stream';
  }
}
