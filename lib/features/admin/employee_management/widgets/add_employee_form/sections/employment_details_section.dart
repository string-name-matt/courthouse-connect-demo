part of '../add_employee_form.dart';

extension EmploymentDetailsSection on _AddEmployeeFormState {
  Widget buildEmploymentDetailsSection() {
    final jobTitles = ref.watch(jobTitlesProvider);

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Employment Details',
              style: GoogleFonts.roboto(
                fontSize: 18,
                color: Colors.blueGrey[800],
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),

            // Hire date
            this._buildDatePickerField(
              _selectedHireDate,
              "Hire Date",
              (value) => _selectedHireDate = value,
            ),

            const SizedBox(height: 16),

            // Position title (from provider)
            jobTitles.when(
              data: (titles) => this._buildDropdownField(
                _selectedJobTitle,
                titles,
                "Position Title",
                (value) => setState(() => _selectedJobTitle = value),
                tooltip: "Select the employee's job title",
              ),
              loading: () => const SizedBox(
                height: 40,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, __) => const Text(
                "Failed to load position titles",
                style: TextStyle(color: Colors.redAccent),
              ),
            ),

            const SizedBox(height: 16),

            // Benefit tier
            this._buildDropdownField(
              _selectedBenefitTier,
              const ["Tier 1", "Tier 2", "Tier 3"],
              "Benefit Tier",
              (value) => setState(() => _selectedBenefitTier = value),
              tooltip: "Select the employee's benefit tier",
            ),

            const SizedBox(height: 16),

            // Employee number
            this._buildTextField(
              _employeeNumberController,
              "Employee Number",
              tooltip: "Enter the pre-generated employee number",
            ),
          ],
        ),
      ),
    );
  }
}
