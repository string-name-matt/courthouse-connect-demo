// Top-level function for isolate computation
import '../../../../models/user_model.dart';


Future<List<UserModel>> filterUsersIsolate(Map<String, dynamic> args) async {
  final userList = args['userList'] as List<UserModel>;
  final searchQuery = args['searchQuery'] as String;
  final selectedDepartment = args['selectedDepartment'] as String;
  // final selectedBenefitTier = args['selectedBenefitTier'] as String;
  final isActiveOnly = args['isActiveOnly'] as bool?;
  final employeeNumberFilter = args['employeeNumberFilter'] as String;

  // Lowercase the search query for case-insensitive checks
  final lowerSearch = searchQuery.trim().toLowerCase();

  return userList.where((user) {
    // 1. Matches Search
    //    (first/last name, email, job title, etc.)
    final matchesSearch = lowerSearch.isEmpty ||
        user.firstName.toLowerCase().contains(lowerSearch) ||
        user.lastName.toLowerCase().contains(lowerSearch) ||
        user.email.toLowerCase().contains(lowerSearch) ||
        user.jobTitle.toLowerCase().contains(lowerSearch);

    // 2. Matches Department
    final departmentLC = user.jobTitle.toLowerCase();
    // Or if you actually store user.department (not jobTitle),
    // use that: final departmentLC = user.department.toLowerCase();
    final matchesDepartment =
        selectedDepartment == 'All Employees' ||
            departmentLC == selectedDepartment.toLowerCase();

    // 3. Matches Benefit Tier
    // final benefitTier = (user.benefitTier ?? '').toLowerCase();
    // final matchesBenefitTier = selectedBenefitTier == 'All Tiers' ||
    //     benefitTier == selectedBenefitTier.toLowerCase();

    // 4. Matches Active Status
    //    null => show all, true => only active, false => only inactive
    final matchesIsActive = (isActiveOnly == null) ||
        (user.isActive == isActiveOnly);

    // 5. Matches Employee Number Filter
    //    If empty => no filter, else we check partial or exact match
    //    (depending on your preference).
    final empNumString = user.employeeNumber.toString();
    final matchesEmployeeNumber = employeeNumberFilter.isEmpty ||
        empNumString.contains(employeeNumberFilter);

    return matchesSearch &&
        matchesDepartment &&
        // matchesBenefitTier &&
        matchesIsActive &&
        matchesEmployeeNumber;
  }).toList();
}
