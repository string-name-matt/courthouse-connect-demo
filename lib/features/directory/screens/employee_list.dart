import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:scroll_to_index/scroll_to_index.dart';

import '../../../models/user_model.dart';
import '../../../utils/utils.dart';
import '../../authentication/providers/all_users_provider.dart';
import '../../home/main/main_screen.dart';
import '../models/employee_filter.dart';
import 'employee_card.dart';

class EmployeeList extends ConsumerWidget {
  final String searchQuery;
  final EmployeeFilter filter;

  const EmployeeList({
    Key? key,
    required this.searchQuery,
    required this.filter,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDirectoryTabActive = ref.watch(isDirectoryTabActiveProvider);
    final allUsersAsync = isDirectoryTabActive
        ? ref.watch(allUsersProvider)
        : const AsyncValue.loading();

    return allUsersAsync.when(
      data: (employees) {
        // Filter employees based on searchQuery and filters
        final filteredEmployees = employees.where((employee) {
          // Search query filter
          if (searchQuery.isNotEmpty) {
            final fullName =
                '${employee.firstName} ${employee.lastName}'.toLowerCase();
            final jobTitle = employee.jobTitle.toLowerCase();
            final searchLower = searchQuery.toLowerCase();
            
            if (!fullName.contains(searchLower) && !jobTitle.contains(searchLower)) {
              return false;
            }
          }

          // Apply all filters
          return _passesFilter(employee, filter);
        }).toList();

        if (filteredEmployees.isEmpty) {
          return const Center(
            child: Text('No employees match your search.'),
          );
        }

        // Determine layout based on screen size
        if (isMobile(context)) {
          // Use existing one-column layout for mobile:
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: MasonryGridView.builder(
              key: const PageStorageKey('employeeDirectoryGridView'),
              padding: EdgeInsets.zero,
              gridDelegate:
                  const SliverSimpleGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 1,
              ),
              mainAxisSpacing: 20.0,
              crossAxisSpacing: 16.0,
              itemCount: filteredEmployees.length,
              itemBuilder: (context, index) {
                final employee = filteredEmployees[index];
                return AutoScrollTag(
                  key: ValueKey(index),
                  controller: AutoScrollController(),
                  // local controller for now
                  index: index,
                  child: EmployeeCard(employee: employee)
                      .animate()
                      .fadeIn(duration: 900.ms)
                      .slide(begin: const Offset(-0.1, 0), duration: 200.ms),
                );
              },
              physics: const ClampingScrollPhysics(),
            ),
          );
        } else {
          // Desktop: use a uniform grid layout
          int crossAxisCount;
          final screenWidth = MediaQuery.of(context).size.width;

          // You can determine crossAxisCount dynamically based on screenWidth.
          // For example, here each card is roughly 250-300px wide.
          if (screenWidth < 1000) {
            crossAxisCount = 3;
          } else if (screenWidth < 1400) {
            crossAxisCount = 4;
          } else {
            crossAxisCount = 5;
          }

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GridView.builder(
              key: const PageStorageKey('employeeDirectoryGridView'),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 20.0,
                mainAxisSpacing: 20.0,
                childAspectRatio: 0.8, // Adjust to control the height of cards
              ),
              itemCount: filteredEmployees.length,
              itemBuilder: (context, index) {
                final employee = filteredEmployees[index];
                return EmployeeCard(employee: employee)
                    .animate()
                    .fadeIn(duration: 900.ms)
                    .slide(begin: const Offset(-0.1, 0), duration: 200.ms);
              },
            ),
          );
        }
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Error: $error')),
    );
  }

  bool _passesFilter(UserModel employee, EmployeeFilter filter) {
    // Active Status Filter
    if (filter.activeStatus != FilterStatus.all) {
      if (filter.activeStatus == FilterStatus.active && !employee.isActive) {
        return false;
      }
      if (filter.activeStatus == FilterStatus.inactive && employee.isActive) {
        return false;
      }
    }

    // Admin Status Filter
    if (filter.adminStatus != FilterType.all) {
      if (filter.adminStatus == FilterType.admin && !employee.isAdmin) {
        return false;
      }
      if (filter.adminStatus == FilterType.nonAdmin && employee.isAdmin) {
        return false;
      }
    }

    // Floater Status Filter
    if (filter.floaterStatus != FilterFloater.all) {
      if (filter.floaterStatus == FilterFloater.floater && !employee.isFloater) {
        return false;
      }
      if (filter.floaterStatus == FilterFloater.nonFloater && employee.isFloater) {
        return false;
      }
    }

    // Elevate Phone Filter
    if (filter.elevateStatus != FilterElevate.all) {
      final hasElevatePhone = employee.elevatePhone != null && employee.elevatePhone!.isNotEmpty;
      if (filter.elevateStatus == FilterElevate.hasElevate && !hasElevatePhone) {
        return false;
      }
      if (filter.elevateStatus == FilterElevate.noElevate && hasElevatePhone) {
        return false;
      }
    }

    // Job Title Filter
    if (filter.selectedJobTitles.isNotEmpty) {
      if (!filter.selectedJobTitles.contains(employee.jobTitle)) {
        return false;
      }
    }

    // Club Filter
    if (filter.selectedClubs.isNotEmpty) {
      if (employee.club == null || !filter.selectedClubs.contains(employee.club)) {
        return false;
      }
    }

    // Benefit Tier Filter
    if (filter.selectedBenefitTiers.isNotEmpty) {
      if (!filter.selectedBenefitTiers.contains(employee.benefitTier)) {
        return false;
      }
    }

    return true;
  }
}
