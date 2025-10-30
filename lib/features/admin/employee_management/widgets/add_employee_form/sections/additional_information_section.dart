part of '../add_employee_form.dart';

extension AdditionalInformationSection on _AddEmployeeFormState {
  Widget buildAdditionalInformationSection() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Additional Information',
              style: GoogleFonts.roboto(
                fontSize: 18,
                color: Colors.blueGrey[800],
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            this._buildSwitchField(
              "Is Admin",
              _isAdmin,
              (value) => setState(() => _isAdmin = value),
            ),
            const SizedBox(height: 16),
            this._buildSwitchField(
              "Is Active",
              _isActive,
              (value) => setState(() => _isActive = value),
            ),
            const SizedBox(height: 16),
            this._buildSwitchField(
              "Is Floater",
              _isFloater,
              (value) => setState(() => _isFloater = value),
            ),

            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),

            // Keys Issued Section
            Text(
              'Keys & Access',
              style: GoogleFonts.roboto(
                fontSize: 16,
                color: Colors.blueGrey[700],
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            this._buildSwitchField(
              "Keys Issued",
              _keysIssued,
              (value) => setState(() => _keysIssued = value),
            ),

            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),

            // Tech Request Section
            Text(
              'Technology Setup',
              style: GoogleFonts.roboto(
                fontSize: 16,
                color: Colors.blueGrey[700],
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            this._buildSwitchField(
              "New Tech Request",
              _newTechRequest,
              (value) => setState(() => _newTechRequest = value),
            ),

            // Conditional tech fields
            if (_newTechRequest) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blueGrey.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blueGrey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tech Requirements',
                      style: GoogleFonts.roboto(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.blueGrey[800],
                      ),
                    ),
                    const SizedBox(height: 12),

                    CheckboxListTile(
                      title: const Text('Needs Email Signature'),
                      value: _needsEmailSignature,
                      onChanged: (value) => setState(() => _needsEmailSignature = value ?? false),
                      contentPadding: EdgeInsets.zero,
                    ),
                    CheckboxListTile(
                      title: const Text('Needs Computer Login'),
                      value: _needsComputerLogin,
                      onChanged: (value) => setState(() => _needsComputerLogin = value ?? false),
                      contentPadding: EdgeInsets.zero,
                    ),
                    CheckboxListTile(
                      title: const Text('Needs ABC Access'),
                      value: _needsAbcAccess,
                      onChanged: (value) => setState(() => _needsAbcAccess = value ?? false),
                      contentPadding: EdgeInsets.zero,
                    ),
                    CheckboxListTile(
                      title: const Text('Needs to Book Appointments in ABC'),
                      value: _needsAbcBooking,
                      onChanged: (value) => setState(() => _needsAbcBooking = value ?? false),
                      contentPadding: EdgeInsets.zero,
                    ),
                    CheckboxListTile(
                      title: const Text('Needs Phone Number & Extension'),
                      value: _needsPhoneNumber,
                      onChanged: (value) => setState(() => _needsPhoneNumber = value ?? false),
                      contentPadding: EdgeInsets.zero,
                    ),
                    CheckboxListTile(
                      title: const Text('Taking Over Existing Phone Number'),
                      value: _takingOverPhone,
                      onChanged: (value) => setState(() => _takingOverPhone = value ?? false),
                      contentPadding: EdgeInsets.zero,
                    ),

                    if (_takingOverPhone) ...[
                      const SizedBox(height: 12),
                      this._buildTextField(
                        _oldEmployeePhoneController,
                        "Previous Employee Name/Number",
                        isRequired: false,
                        tooltip: "Enter the name or number of the employee being replaced",
                      ),
                    ],

                    const SizedBox(height: 16),
                    this._buildTextField(
                      _clubComputerController,
                      "Which Computer at the Club?",
                      isRequired: false,
                      tooltip: "Specify which computer this employee will use",
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _otherTechNotesController,
                      decoration: InputDecoration(
                        labelText: "Other Technology Needs or Employee Info",
                        labelStyle: GoogleFonts.roboto(
                          fontWeight: FontWeight.w600,
                          color: Colors.blueGrey,
                        ),
                        hintText: "Any additional tech requirements or notes for IT...",
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        focusedBorder: const OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(8)),
                          borderSide: BorderSide(color: Colors.blueGrey, width: 2),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      maxLines: 4,
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),

            // Welcome Email Section
            Text(
              'Email Notifications',
              style: GoogleFonts.roboto(
                fontSize: 16,
                color: Colors.blueGrey[700],
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            this._buildSwitchField(
              "Send Welcome Email",
              _sendWelcomeEmail,
              (value) => setState(() => _sendWelcomeEmail = value),
            ),
            const SizedBox(height: 12),
            this._buildSwitchField(
              "Include CPR Registration Info",
              _sendCPREmail,
              (value) => setState(() => _sendCPREmail = value),
            ),
            if (_sendCPREmail)
              Padding(
                padding: const EdgeInsets.only(left: 16, top: 8),
                child: Text(
                  'CPR registration link will be included in the welcome email. '
                  'Uncheck if employee is already CPR certified.',
                  style: GoogleFonts.roboto(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),

            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),

            // Elevate Information
            Text(
              'Elevate Information',
              style: GoogleFonts.roboto(
                fontSize: 16,
                color: Colors.blueGrey[700],
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            this._buildTextField(
              _elevatePhoneController,
              "Elevate Phone",
              isRequired: false,
              tooltip: "Enter the employee's Elevate work phone number",
            ),
            const SizedBox(height: 16),
            this._buildTextField(
              _elevateExtensionController,
              "Elevate Extension",
              isRequired: false,
              tooltip: "Enter the employee's Elevate extension",
            ),
          ],
        ),
      ),
    );
  }
}
