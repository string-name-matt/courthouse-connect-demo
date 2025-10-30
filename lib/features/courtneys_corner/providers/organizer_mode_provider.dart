import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tracks whether the user is in "Organizer / Edit" mode or not.
final organizerModeProvider = StateProvider<bool>((ref) => false);
