part of 'add_employee_form.dart';

extension FormFieldBuilders on _AddEmployeeFormState {
  /// Generic labeled text field used across sections.
  Widget _buildTextField(
    TextEditingController controller,
    String label, {
    bool isRequired = true,
    bool enabled = true,
    String? tooltip,
    FocusNode? focusNode,
    ValueChanged<String>? onFieldSubmitted,
    ValueChanged<String>? onChanged,
  }) {
    return Tooltip(
      message: tooltip ?? "",
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        focusNode: focusNode,
        onFieldSubmitted: onFieldSubmitted,
        onChanged: onChanged,
        keyboardType: (label == "Phone" || label == "Elevate Phone")
            ? TextInputType.phone
            : label == "Employee Number"
                ? TextInputType.number
                : TextInputType.text,
        inputFormatters: (label == "Phone" || label == "Elevate Phone") ? [PhoneNumberFormatter()] : null,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.roboto(
            fontWeight: FontWeight.w600,
            color: Colors.blueGrey,
          ),
          hintText: (label == "Phone" || label == "Elevate Phone") ? "(   ) ###-####" : null,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(8)),
            borderSide: BorderSide(color: Colors.blueGrey, width: 2),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          errorStyle: const TextStyle(color: Colors.redAccent),
          filled: true,
          fillColor: Colors.grey.shade50,
        ),
        validator: (value) {
          if (isRequired && (value == null || value.isEmpty)) {
            return "Please enter $label";
          }
          if (label == "Email" &&
              value != null &&
              value.isNotEmpty &&
              !RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
                  .hasMatch(value.trim())) {
            return "Please enter a valid email";
          }
          return null;
        },
      ),
    );
  }

  /// Date picker field with formatted (MM/dd/yyyy) display.
  Widget _buildDatePickerField(
    DateTime? value,
    String label,
    ValueChanged<DateTime?> onChanged, {
    DateTime? firstDate,
    DateTime? lastDate,
    DateTime? initialDate,
  }) {
    final fmt = DateFormat('MM/dd/yyyy');

    // Get or create a stable controller per label
    final controller = _dateControllers.putIfAbsent(label, () {
      return TextEditingController(
        text: value != null ? fmt.format(value) : '',
      );
    });

    // If external value changed (e.g., via date picker), sync text if needed
    final desiredText = value != null ? fmt.format(value) : '';
    if (controller.text != desiredText) {
      // Only update if it's a programmatic change to avoid fighting the user's typing
      // Heuristic: update when the field isn’t focused.
      final isFocused =
          FocusScope.of(context).focusedChild?.context?.findRenderObject() ==
              null; // conservative; if unsure, just update
      if (!FocusScope.of(context).hasFocus) {
        controller.text = desiredText;
      }
    }

    Future<void> _openCalendar() async {
      final now = DateTime.now();

      // Determine appropriate initial date
      DateTime defaultInitialDate;
      if (initialDate != null) {
        defaultInitialDate = initialDate!;
      } else if (label.toLowerCase().contains('birth')) {
        // For Date of Birth, default to 18 years ago
        defaultInitialDate = DateTime(now.year - 18, now.month, now.day);
      } else {
        // For other dates (like Hire Date), default to today
        defaultInitialDate = now;
      }

      final picked = await showDatePicker(
        context: context,
        initialDate: value ?? defaultInitialDate,
        firstDate: firstDate ?? DateTime(1900),
        lastDate: lastDate ?? DateTime(now.year + 5),
        builder: (context, child) => Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: Colors.blueGrey[800],
                ),
          ),
          child: child!,
        ),
      );
      if (picked != null) {
        onChanged(picked);
        controller.text = fmt.format(picked);
        setState(() {}); // refresh any dependents
      }
    }

    DateTime? _parseFlexibleDate(String input) {
      final s = input.trim();
      if (s.isEmpty) return null;

      // Accept common formats
      final candidates = <DateFormat>[
        DateFormat('MM/dd/yyyy'),
        DateFormat('M/d/yyyy'),
        DateFormat('M/d/yy'),
        DateFormat('yyyy-MM-dd'),
      ];

      for (final f in candidates) {
        try {
          final d = f.parseStrict(s);
          return d;
        } catch (_) {}
      }

      // Compact digits like 01011990 or 1/1/90 without separators
      final digits = s.replaceAll(RegExp(r'[^0-9]'), '');
      if (RegExp(r'^\d{8}$').hasMatch(digits)) {
        // MMddyyyy
        final m = int.parse(digits.substring(0, 2));
        final d = int.parse(digits.substring(2, 4));
        final y = int.parse(digits.substring(4, 8));
        return DateTime.tryParse(
            '$y-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}');
      }
      if (RegExp(r'^\d{6}$').hasMatch(digits)) {
        // MMddyy -> assume 19xx/20xx pivot (e.g., 00-29 => 2000s, else 1900s)
        final m = int.parse(digits.substring(0, 2));
        final d = int.parse(digits.substring(2, 4));
        final yy = int.parse(digits.substring(4, 6));
        final y = (yy <= 29) ? 2000 + yy : 1900 + yy;
        return DateTime.tryParse(
            '$y-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}');
      }

      return null;
    }

    String? _validator(String? text) {
      if (text == null || text.trim().isEmpty) {
        return "Please select $label";
      }
      final parsed = _parseFlexibleDate(text);
      if (parsed == null) return "Enter a valid date (e.g. 01/31/1990)";
      if (firstDate != null && parsed.isBefore(firstDate!)) {
        return "Date must be on/after ${fmt.format(firstDate!)}";
      }
      if (lastDate != null && parsed.isAfter(lastDate!)) {
        return "Date must be on/before ${fmt.format(lastDate!)}";
      }
      return null;
    }

    void _onChanged(String text) {
      final parsed = _parseFlexibleDate(text);
      // Only update the model when we successfully parse a date
      if (parsed != null) {
        onChanged(parsed);
      }
    }

    return Tooltip(
      message: "Enter or pick the $label",
      child: TextFormField(
        controller: controller,
        keyboardType: TextInputType.datetime,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.roboto(
            fontWeight: FontWeight.w600,
            color: Colors.blueGrey,
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(8)),
            borderSide: BorderSide(color: Colors.blueGrey, width: 2),
          ),
          suffixIcon: IconButton(
            icon: const Icon(Icons.calendar_today, color: Colors.blueGrey),
            onPressed: _openCalendar,
            tooltip: 'Pick $label',
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          errorStyle: const TextStyle(color: Colors.redAccent),
          filled: true,
          fillColor: Colors.grey.shade50,
          hintText: 'MM/DD/YYYY',
        ),
        validator: _validator,
        onChanged: _onChanged, // supports typing/paste
      ),
    );
  }

  /// Common dropdown builder.
  Widget _buildDropdownField(
    String? value,
    List<String> items,
    String label,
    ValueChanged<String?> onChanged, {
    String? tooltip,
  }) {
    return Tooltip(
      message: tooltip ?? "",
      child: DropdownButtonFormField<String>(
        value: value,
        items: items
            .map((item) => DropdownMenuItem<String>(
                  value: item,
                  child: Text(item),
                ))
            .toList(),
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.roboto(
            fontWeight: FontWeight.w600,
            color: Colors.blueGrey,
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(8)),
            borderSide: BorderSide(color: Colors.blueGrey, width: 2),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          filled: true,
          fillColor: Colors.grey.shade50,
        ),
        validator: (v) =>
            v == null || v.isEmpty ? "Please select $label" : null,
      ),
    );
  }

  /// Common switch builder with optional contextual notes.
  Widget _buildSwitchField(
    String label,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: GoogleFonts.roboto(
                fontWeight: FontWeight.w600,
                color: Colors.blueGrey,
              ),
            ),
            Switch(
              value: value,
              onChanged: onChanged,
              activeColor: Colors.blueGrey,
              activeTrackColor: Colors.blueGrey.withOpacity(0.5),
            ),
          ],
        ),
        if (label == "Is Admin")
          Padding(
            padding: const EdgeInsets.only(left: 8.0, top: 4.0),
            child: Text(
              "Grant administrative privileges, enabling access to advanced features and settings. Use cautiously.",
              style: GoogleFonts.roboto(fontSize: 12, color: Colors.grey[600]),
            ),
          ),
        if (label == "Is Active")
          Padding(
            padding: const EdgeInsets.only(left: 8.0, top: 4.0),
            child: Text(
              "Activate the employee's account for login and access. Deactivation can be used to temporarily restrict access.",
              style: GoogleFonts.roboto(fontSize: 12, color: Colors.grey[600]),
            ),
          ),
        if (label == "Is Floater")
          Padding(
            padding: const EdgeInsets.only(left: 8.0, top: 4.0),
            child: Text(
              "Mark as floater if employee can work across multiple clubs.",
              style: GoogleFonts.roboto(fontSize: 12, color: Colors.grey[600]),
            ),
          ),
      ],
    );
  }
}
