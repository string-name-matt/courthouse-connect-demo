import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/class_instance_model.dart';
import 'class_instance_provider.dart';

class AnimatedClassInstanceNotifier
    extends StateNotifier<List<ClassInstanceModel>> {
  AnimatedClassInstanceNotifier() : super([]);

  void updateInstances(List<ClassInstanceModel> newInstances) {
    final currentIds = state.map((instance) => instance.id).toSet();
    final newIds = newInstances.map((instance) => instance.id).toSet();

    // Find items to remove
    final itemsToRemove =
        state.where((instance) => !newIds.contains(instance.id)).toList();
    for (var item in itemsToRemove) {
      final index = state.indexOf(item);
      state = [...state..removeAt(index)];
    }

    // Find items to add
    final itemsToAdd = newInstances
        .where((instance) => !currentIds.contains(instance.id))
        .toList();
    state = [...state, ...itemsToAdd];
  }
}

final animatedClassInstancesProvider = StateNotifierProvider<
    AnimatedClassInstanceNotifier, List<ClassInstanceModel>>((ref) {
  final notifier = AnimatedClassInstanceNotifier();

  // Subscribe to the original stream provider
  ref.listen<AsyncValue<List<ClassInstanceModel>>>(classInstancesProvider,
      (previous, next) {
    next.whenData((newInstances) {
      notifier.updateInstances(newInstances);
    });
  });

  return notifier;
});
