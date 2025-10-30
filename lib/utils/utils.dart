// lib/utils/utils.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/authentication/providers/user_provider.dart';

// Utility function to check if the current screen is mobile
bool isMobile(BuildContext context) {
  return MediaQuery.of(context).size.width <
      650; // Example breakpoint for mobile devices
}

bool isChromebook(BuildContext context) {
  return MediaQuery.of(context).size.width < 1377;
}

bool isTablet(BuildContext context) {
  return MediaQuery.of(context).size.width < 1000;
}

Future<String?> getCurrentUserBusinessId(WidgetRef ref) async {
  final userData = ref.watch(userDataProvider);
  return userData.value?.businessId;
}
