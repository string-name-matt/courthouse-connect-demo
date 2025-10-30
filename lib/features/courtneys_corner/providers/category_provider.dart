import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Provider to fetch and cache category names
final categoryNamesProvider = StateProvider<Map<String, String>>((ref) => {});

class CategoryProvider {
  static Future<void> fetchCategoryName(
      String categoryId, WidgetRef ref) async {
    if (categoryId.isEmpty) return;

    final currentCategories = ref.read(categoryNamesProvider);
    if (currentCategories.containsKey(categoryId)) return; // Already cached

    try {
      final doc = await FirebaseFirestore.instance
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('help_categories')
          .doc(categoryId)
          .get();

      if (doc.exists) {
        final categoryName = doc.data()?['name'] as String? ?? 'Uncategorized';
        ref.read(categoryNamesProvider.notifier).update((state) {
          return {...state, categoryId: categoryName};
        });
      } else {
        ref.read(categoryNamesProvider.notifier).update((state) {
          return {...state, categoryId: 'Uncategorized'};
        });
      }
    } catch (e) {
      print('Error fetching category name for $categoryId: $e');
      ref.read(categoryNamesProvider.notifier).update((state) {
        return {...state, categoryId: 'Uncategorized'};
      });
    }
  }
}
