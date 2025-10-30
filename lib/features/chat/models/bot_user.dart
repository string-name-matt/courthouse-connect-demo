// lib/features/chat/models/bot_user.dart

import '../../../models/base_user.dart';

class BotUser implements BaseUser {
  @override
  final String id;

  @override
  final String firstName;

  @override
  final String lastName;

  @override
  final String profilePictureUrl;

  BotUser({
    required this.id,
    required this.firstName,
    required this.profilePictureUrl,
    this.lastName = '',
  });
}
