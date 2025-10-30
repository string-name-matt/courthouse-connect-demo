part of '../add_employee_form.dart';

extension PersonalInformationSection on _AddEmployeeFormState {
  Widget buildPersonalInformationSection() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Personal Information',
              style: GoogleFonts.roboto(
                fontSize: 18,
                color: Colors.blueGrey[800],
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: this._buildTextField(
                    _firstNameController,
                    "First Name",
                    tooltip: "Enter the employee's first name",
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: this._buildTextField(
                    _lastNameController,
                    "Last Name",
                    tooltip: "Enter the employee's last name",
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            this._buildDatePickerField(
              _selectedDob,
              "Date of Birth",
              (value) => _selectedDob = value,
            ),
          ],
        ),
      ),
    );
  }
}
