import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../providers/job_titles_provider.dart';
import '../../../../utils/utils.dart';
import '../../authentication/providers/all_users_provider.dart' as all_users;
import '../../authentication/providers/user_provider.dart';
import '../models/employee_filter.dart';
import 'employee_list.dart';
import 'header_section.dart';

class EmployeeDirectory extends ConsumerStatefulWidget {
  final ValueNotifier<int> selectedIndexNotifier;

  const EmployeeDirectory({Key? key, required this.selectedIndexNotifier})
      : super(key: key);

  @override
  _EmployeeDirectoryState createState() => _EmployeeDirectoryState();
}

class _EmployeeDirectoryState extends ConsumerState<EmployeeDirectory>
    with AutomaticKeepAliveClientMixin {
  String searchQuery = '';
  EmployeeFilter currentFilter = const EmployeeFilter();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final FocusScopeNode _focusScopeNode = FocusScopeNode();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    widget.selectedIndexNotifier.addListener(_onSelectedIndexChanged);
  }

  @override
  void dispose() {
    widget.selectedIndexNotifier.removeListener(_onSelectedIndexChanged);
    _searchFocusNode.dispose();
    _focusScopeNode.dispose();
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      setState(() {
        searchQuery = value.toLowerCase();
      });
    });
  }

  void _onSelectedIndexChanged() {
    if (widget.selectedIndexNotifier.value != 1) {
      _searchFocusNode.unfocus();
    }
  }

  void _updateFilter(EmployeeFilter newFilter) {
    setState(() {
      currentFilter = newFilter;
    });
  }

  void _clearFilters() {
    setState(() {
      currentFilter = const EmployeeFilter();
    });
  }

  void _showFilterBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => FilterBottomSheet(
        currentFilter: currentFilter,
        onFilterChanged: _updateFilter,
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final userDataAsync = ref.watch(userDataProvider);

    return Scaffold(
      body: userDataAsync.when(
        data: (userData) {
          final businessId = userData?.businessId;
          if (businessId!.isEmpty) {
            return const Center(child: Text('Business ID not found.'));
          }

          return SafeArea(
            child: Column(
              children: [
                if (!isMobile(context)) const HeaderSection(),
                const SizedBox(height: 20.0),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 800),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              focusNode: _searchFocusNode,
                              onChanged: _onSearchChanged,
                              decoration: InputDecoration(
                                hintText: 'Search employees...',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: searchQuery.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.clear),
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() {
                                            searchQuery = '';
                                          });
                                        },
                                      )
                                    : null,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8.0),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Stack(
                            children: [
                              IconButton.outlined(
                                onPressed: () =>
                                    _showFilterBottomSheet(context),
                                icon: const Icon(Icons.filter_list),
                                tooltip: 'Filter employees',
                              ),
                              if (currentFilter.hasActiveFilters)
                                Positioned(
                                  right: 6,
                                  top: 6,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      '${currentFilter.activeFilterCount}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20.0),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200),
                      child: EmployeeList(
                        // businessId: businessId,
                        searchQuery: searchQuery,
                        filter: currentFilter,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: isMobile(context) ? 0.0 : 20),
              ],
            ),
          );
        },
        loading: () => const SkeletonEmployeeList(),
        error: (error, stack) => Center(child: Text('Error: $error')),
      ),
    );
  }
}

class SkeletonEmployeeList extends StatelessWidget {
  const SkeletonEmployeeList({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    int itemCount = isMobile(context) ? 4 : 8;

    return SafeArea(
      child: Column(
        children: [
          if (!isMobile(context)) const HeaderSection(),
          const SizedBox(height: 10.0),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10.0),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: Shimmer.fromColors(
                  baseColor: Colors.grey.shade300,
                  highlightColor: Colors.grey.shade100,
                  child: Container(
                    height: 50.0,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 40.0),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isMobile(context) ? 10.0 : 0.0,
                  ),
                  child: MasonryGridView.builder(
                    padding: EdgeInsets.zero,
                    gridDelegate:
                        const SliverSimpleGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 1,
                    ),
                    mainAxisSpacing: 16.0,
                    crossAxisSpacing: 16.0,
                    itemCount: itemCount,
                    itemBuilder: (context, index) {
                      return const ShimmerEmployeeCard();
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ShimmerEmployeeCard extends StatelessWidget {
  const ShimmerEmployeeCard({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    double verticalPadding = isMobile(context) ? 12.0 : 16.0;
    double horizontalPadding = isMobile(context) ? 8.0 : 12.0;

    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Card(
        elevation: 3,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.grey.shade200),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: verticalPadding,
            horizontal: horizontalPadding,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: Colors.grey.shade300,
              ),
              const SizedBox(height: 8.0),
              Container(
                height: 16.0,
                width: 100.0,
                color: Colors.grey.shade300,
              ),
              const SizedBox(height: 4.0),
              Container(
                height: 14.0,
                width: 80.0,
                color: Colors.grey.shade300,
              ),
              const SizedBox(height: 8.0),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.circle, size: 24.0, color: Colors.grey.shade300),
                  const SizedBox(width: 16.0),
                  Icon(Icons.circle, size: 24.0, color: Colors.grey.shade300),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FilterBottomSheet extends ConsumerStatefulWidget {
  final EmployeeFilter currentFilter;
  final Function(EmployeeFilter) onFilterChanged;

  const FilterBottomSheet({
    Key? key,
    required this.currentFilter,
    required this.onFilterChanged,
  }) : super(key: key);

  @override
  _FilterBottomSheetState createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends ConsumerState<FilterBottomSheet> {
  late EmployeeFilter tempFilter;

  @override
  void initState() {
    super.initState();
    tempFilter = widget.currentFilter;
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.9,
      minChildSize: 0.5,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Header
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Filter Employees',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          tempFilter = const EmployeeFilter();
                        });
                      },
                      child: const Text('Clear All'),
                    ),
                  ],
                ),
              ),
              // Filter content
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildStatusFilters(),
                      const SizedBox(height: 24),
                      _buildJobTitleFilter(),
                      const SizedBox(height: 24),
                      _buildClubFilter(),
                      const SizedBox(height: 24),
                      _buildBenefitTierFilter(),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
              // Apply button
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      widget.onFilterChanged(tempFilter);
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueGrey[800],
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'Apply Filters${tempFilter.hasActiveFilters ? ' (${tempFilter.activeFilterCount})' : ''}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusFilters() {
    final userDataAsync = ref.watch(userDataProvider);

    return userDataAsync.when(
      data: (userData) {
        final isAdmin = userData?.isAdmin ?? false;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Employee Status',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (isAdmin) ...[
              _buildFilterSection(
                'Active Status',
                FilterStatus.values,
                tempFilter.activeStatus,
                (value) => setState(() {
                  tempFilter = tempFilter.copyWith(activeStatus: value);
                }),
                labels: ['All', 'Active', 'Inactive'],
              ),
              const SizedBox(height: 16),
            ],
            _buildFilterSection(
              'Admin Status',
              FilterType.values,
              tempFilter.adminStatus,
              (value) => setState(() {
                tempFilter = tempFilter.copyWith(adminStatus: value);
              }),
              labels: ['All', 'Admin', 'Non-Admin'],
            ),
            const SizedBox(height: 16),
            _buildFilterSection(
              'Floater Status',
              FilterFloater.values,
              tempFilter.floaterStatus,
              (value) => setState(() {
                tempFilter = tempFilter.copyWith(floaterStatus: value);
              }),
              labels: ['All', 'Floater', 'Non-Floater'],
            ),
            const SizedBox(height: 16),
            _buildFilterSection(
              'Elevate Phone',
              FilterElevate.values,
              tempFilter.elevateStatus,
              (value) => setState(() {
                tempFilter = tempFilter.copyWith(elevateStatus: value);
              }),
              labels: ['All', 'Has Elevate', 'No Elevate'],
            ),
          ],
        );
      },
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Employee Status',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ],
      ),
      error: (error, stack) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Employee Status',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Failed to load user data',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterSection<T>(
      String title, List<T> values, T currentValue, Function(T) onChanged,
      {required List<String> labels}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: values.asMap().entries.map((entry) {
            final index = entry.key;
            final value = entry.value;
            final isSelected = currentValue == value;

            return FilterChip(
              label: Text(labels[index]),
              selected: isSelected,
              onSelected: (_) => onChanged(value),
              selectedColor: Colors.blueGrey[100],
              checkmarkColor: Colors.blueGrey[800],
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildJobTitleFilter() {
    final jobTitlesAsync = ref.watch(jobTitlesProvider);

    return jobTitlesAsync.when(
      data: (jobTitles) {
        if (jobTitles.isEmpty) {
          return const SizedBox.shrink();
        }

        return _buildMultiSelectFilter(
          'Position',
          jobTitles,
          tempFilter.selectedJobTitles,
          (selected) => setState(() {
            tempFilter = tempFilter.copyWith(selectedJobTitles: selected);
          }),
        );
      },
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Job Title',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ],
      ),
      error: (error, stack) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Job Title',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Failed to load job titles',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClubFilter() {
    final allUsersAsync = ref.watch(all_users.allUsersProvider);

    return allUsersAsync.when(
      data: (employees) {
        // Extract unique club values from employees
        final clubs = employees
            .where((employee) =>
                employee.club != null && employee.club!.isNotEmpty)
            .map((employee) => employee.club!)
            .toSet()
            .toList();

        clubs.sort(); // Sort alphabetically

        if (clubs.isEmpty) {
          return const SizedBox.shrink();
        }

        return _buildMultiSelectFilter(
          'Club',
          clubs,
          tempFilter.selectedClubs,
          (selected) => setState(() {
            tempFilter = tempFilter.copyWith(selectedClubs: selected);
          }),
        );
      },
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Club',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ],
      ),
      error: (error, stack) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Club',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Failed to load clubs',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBenefitTierFilter() {
    final tiers = ['Tier 1', 'Tier 2', 'Tier 3'];

    return _buildMultiSelectFilter(
      'Benefit Tier',
      tiers,
      tempFilter.selectedBenefitTiers,
      (selected) => setState(() {
        tempFilter = tempFilter.copyWith(selectedBenefitTiers: selected);
      }),
    );
  }

  Widget _buildMultiSelectFilter(
    String title,
    List<String> options,
    List<String> selectedOptions,
    Function(List<String>) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: options.map((option) {
            final isSelected = selectedOptions.contains(option);
            return FilterChip(
              label: Text(option),
              selected: isSelected,
              onSelected: (selected) {
                final newSelection = List<String>.from(selectedOptions);
                if (selected) {
                  newSelection.add(option);
                } else {
                  newSelection.remove(option);
                }
                onChanged(newSelection);
              },
              selectedColor: Colors.blueGrey[100],
              checkmarkColor: Colors.blueGrey[800],
            );
          }).toList(),
        ),
      ],
    );
  }
}
