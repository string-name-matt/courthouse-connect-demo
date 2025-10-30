class PhoneFormatter {
  /// Formats a phone number for display
  /// Takes a string of digits and returns formatted phone number like (503) 485-3308
  static String formatForDisplay(String phoneNumber) {
    if (phoneNumber.isEmpty) return '';
    
    // Remove all non-digit characters
    final digits = phoneNumber.replaceAll(RegExp(r'\D'), '');
    
    // Handle different lengths
    if (digits.length == 10) {
      return '(${digits.substring(0, 3)}) ${digits.substring(3, 6)}-${digits.substring(6)}';
    } else if (digits.length == 11 && digits.startsWith('1')) {
      // Handle numbers with country code
      return '(${digits.substring(1, 4)}) ${digits.substring(4, 7)}-${digits.substring(7)}';
    } else if (digits.length >= 10) {
      // Take the last 10 digits for formatting
      final last10 = digits.substring(digits.length - 10);
      return '(${last10.substring(0, 3)}) ${last10.substring(3, 6)}-${last10.substring(6)}';
    } else {
      // Return as-is if less than 10 digits
      return phoneNumber;
    }
  }
  
  /// Cleans a phone number for storage (removes formatting)
  static String cleanForStorage(String phoneNumber) {
    return phoneNumber.replaceAll(RegExp(r'\D'), '');
  }
}