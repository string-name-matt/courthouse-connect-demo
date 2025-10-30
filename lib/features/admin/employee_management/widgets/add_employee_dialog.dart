import 'package:flutter/material.dart';

import 'add_employee_form/add_employee_form.dart';

void showAddEmployeeDialog(BuildContext context) {
  showDialog(
    context: context,
    barrierDismissible: false, // Prevents dismissal by tapping outside
    barrierColor: Colors.black54, // Default dialog overlay color
    builder: (context) {
      return const AddEmployeeForm(); // Directly use AddEmployeeForm
    },
  );
}
