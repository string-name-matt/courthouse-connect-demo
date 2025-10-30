enum FilterStatus { all, active, inactive }

enum FilterType { all, admin, nonAdmin }

enum FilterFloater { all, floater, nonFloater }

enum FilterElevate { all, hasElevate, noElevate }

class EmployeeFilter {
  final List<String> selectedJobTitles;
  final List<String> selectedClubs;
  final List<String> selectedBenefitTiers;
  final FilterStatus activeStatus;
  final FilterType adminStatus;
  final FilterFloater floaterStatus;
  final FilterElevate elevateStatus;

  const EmployeeFilter({
    this.selectedJobTitles = const [],
    this.selectedClubs = const [],
    this.selectedBenefitTiers = const [],
    this.activeStatus = FilterStatus.active,
    this.adminStatus = FilterType.all,
    this.floaterStatus = FilterFloater.all,
    this.elevateStatus = FilterElevate.all,
  });

  EmployeeFilter copyWith({
    List<String>? selectedJobTitles,
    List<String>? selectedClubs,
    List<String>? selectedBenefitTiers,
    FilterStatus? activeStatus,
    FilterType? adminStatus,
    FilterFloater? floaterStatus,
    FilterElevate? elevateStatus,
  }) {
    return EmployeeFilter(
      selectedJobTitles: selectedJobTitles ?? this.selectedJobTitles,
      selectedClubs: selectedClubs ?? this.selectedClubs,
      selectedBenefitTiers: selectedBenefitTiers ?? this.selectedBenefitTiers,
      activeStatus: activeStatus ?? this.activeStatus,
      adminStatus: adminStatus ?? this.adminStatus,
      floaterStatus: floaterStatus ?? this.floaterStatus,
      elevateStatus: elevateStatus ?? this.elevateStatus,
    );
  }

  bool get hasActiveFilters {
    return selectedJobTitles.isNotEmpty ||
        selectedClubs.isNotEmpty ||
        selectedBenefitTiers.isNotEmpty ||
        activeStatus != FilterStatus.active ||
        adminStatus != FilterType.all ||
        floaterStatus != FilterFloater.all ||
        elevateStatus != FilterElevate.all;
  }

  int get activeFilterCount {
    int count = 0;
    if (selectedJobTitles.isNotEmpty) count++;
    if (selectedClubs.isNotEmpty) count++;
    if (selectedBenefitTiers.isNotEmpty) count++;
    if (activeStatus != FilterStatus.active) count++;
    if (adminStatus != FilterType.all) count++;
    if (floaterStatus != FilterFloater.all) count++;
    if (elevateStatus != FilterElevate.all) count++;
    return count;
  }

  EmployeeFilter clear() {
    return const EmployeeFilter();
  }
}