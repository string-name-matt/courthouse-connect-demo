part of '../add_employee_form.dart';

extension ContactInformationSection on _AddEmployeeFormState {
  Widget buildContactInformationSection() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Contact Information',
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
                    _emailController,
                    "Email",
                    tooltip: "Enter a valid email address",
                    focusNode: _emailFocusNode,
                    onFieldSubmitted: (value) async {
                      await this._checkEmailAndDuplicate(value);
                      FocusScope.of(context).requestFocus(_phoneFocusNode);
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: this._buildTextField(
                    _phoneController,
                    "Phone",
                    tooltip: "Enter a phone number (e.g., (503) 555-5555)",
                    focusNode: _phoneFocusNode,
                  ),
                ),
              ],
            ),
            if (_isCheckingEmail)
              const Padding(
                padding: EdgeInsets.only(top: 8.0),
                child: Text(
                  "Checking email...",
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            if (_isDuplicateEmail)
              AnimatedOpacity(
                duration: const Duration(milliseconds: 300),
                opacity: _isDuplicateEmail ? 1.0 : 0.0,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    "Looks like there's already an employee with that email in our system.",
                    style: GoogleFonts.roboto(
                      fontSize: 12,
                      color: Colors.redAccent,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ),
            if (_showUploadOption)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  Text(
                    "Would you like to include a profile image for this employee?",
                    style: GoogleFonts.roboto(
                      fontSize: 14,
                      color: Colors.blueGrey[700],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueGrey[700],
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: this._pickImage,
                        // from ImageUpload extension
                        child: Text(
                          "Yes",
                          style: GoogleFonts.roboto(
                            fontSize: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (_selectedImage != null || _profilePictureUrl != null)
                        Row(
                          children: [
                            if (_isUploadingImage)
                              Shimmer.fromColors(
                                baseColor: Colors.grey[300]!,
                                highlightColor: Colors.grey[100]!,
                                child: Container(
                                  width: 100,
                                  height: 100,
                                  color: Colors.white,
                                ),
                              )
                            else
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image(
                                  image: _selectedImage != null
                                      ? FileImage(_selectedImage!)
                                      : NetworkImage(_profilePictureUrl!)
                                          as ImageProvider,
                                  width: 100,
                                  height: 100,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.remove_circle,
                                  color: Colors.red),
                              onPressed: () {
                                setState(() {
                                  _selectedImage = null;
                                  _profilePictureUrl = null;
                                });
                              },
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            if (!_showUploadOption &&
                _emailController.text.isNotEmpty &&
                RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
                    .hasMatch(_emailController.text.trim()) &&
                !_isDuplicateEmail &&
                !_isCheckingEmail)
              const Padding(
                padding: EdgeInsets.only(top: 16.0),
                child: Text(
                  "Profile image will be fetched from Google for Gmail accounts.",
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
