part of 'add_employee_form.dart';

extension EmailValidation on _AddEmployeeFormState {
  /// Returns true if the email is a duplicate in Firestore.
  Future<bool> _checkEmailAndDuplicate(String email) async {
    setState(() {
      _isCheckingEmail = true;
      _isDuplicateEmail = false;
      _showUploadOption = false;
    });

    final normalizedEmail = email.trim().toLowerCase();
    final validEmailPattern =
        RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');

    if (!validEmailPattern.hasMatch(normalizedEmail)) {
      setState(() => _isCheckingEmail = false);
      return false; // <-- important: return a bool
    }

    final isGmail = normalizedEmail.endsWith('@gmail.com') ||
        normalizedEmail.endsWith('@courthousefit.com');

    final duplicate = await _checkForDuplicateEmail(normalizedEmail);

    setState(() {
      _isCheckingEmail = false;
      _isDuplicateEmail = duplicate;
      _showUploadOption = !isGmail && !duplicate;
    });

    return duplicate; // <-- important: return a bool
  }

  Future<bool> _checkForDuplicateEmail(String email) async {
    final querySnapshot = await FirebaseFirestore.instance
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('authorized_users')
        .where('email', isEqualTo: email)
        .limit(1)
        .get();

    return querySnapshot.docs.isNotEmpty;
  }
}
