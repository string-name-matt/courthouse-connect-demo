// lib/providers/help_category_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/help_category_model.dart';
import '../services/help_category_service.dart';

/// ---
/// Real-time stream of help categories
/// ---

final helpCategoriesStreamProvider = StreamProvider<List<HelpCategory>>((ref) {
  // 🔄 businessId is hardcoded here for now, you can later make this dynamic if you add multi-business support
  return HelpCategoryService.streamCategories("courthouse_club_fitness");
});

/// ---
/// Selected category (for UI selection)
/// ---

final selectedCategoryProvider = StateProvider<HelpCategory?>((ref) => null);

/// ---
/// Currently editing category (optional)
/// ---

final editingCategoryProvider = StateProvider<HelpCategory?>((ref) => null);

/// ---
/// Dragging category ID (for drag-and-drop visual cues)
/// ---

final draggingCategoryIdProvider = StateProvider<String?>((ref) => null);
