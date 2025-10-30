import 'package:flutter/material.dart';

class AddHelpArticleFooter extends StatelessWidget {
  final int currentStep;
  final VoidCallback onNextStep;
  final VoidCallback onPreviousStep;
  final VoidCallback onSave;
  final bool isSaving;

  const AddHelpArticleFooter({
    super.key,
    required this.currentStep,
    required this.onNextStep,
    required this.onPreviousStep,
    required this.onSave,
    this.isSaving = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.blueGrey[50],
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (currentStep > 0)
            TextButton(
              onPressed: onPreviousStep,
              child: const Text("Back"),
            ),
          ElevatedButton(
            onPressed: isSaving ? null : (currentStep == 0 ? onNextStep : onSave),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: isSaving && currentStep == 1
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Theme.of(context).colorScheme.onPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        "Saving...",
                        style: TextStyle(color: Colors.white),
                      ),
                    ],
                  )
                : Text(
                    currentStep == 0 ? "Next" : "Save",
                    style: const TextStyle(color: Colors.white),
                  ),
          ),
        ],
      ),
    );
  }
}
