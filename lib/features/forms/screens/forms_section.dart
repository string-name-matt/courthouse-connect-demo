// lib/features/forms/screens/forms_section.dart

import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../utils/utils.dart';
import '../../authentication/providers/user_provider.dart';
import '../form_dialog_content.dart';
import '../models/conditional.dart';
import '../models/currency.dart';
import '../models/dropdown_question_model.dart';
import '../models/external_forms.dart';
import '../models/image_question_model.dart';
import '../models/notes.dart';
import '../models/number_question_model.dart';
import '../models/question.dart';
import '../models/text_question_model.dart';
import '../models/yes_no_optional_comment_question.dart';
import '../models/yes_no_question_model.dart';
import '../providers/form_state_provider.dart';
import '../widgets/cpr_registration_form.dart';

class FormSection extends ConsumerStatefulWidget {
  final ValueNotifier<int>? selectedIndexNotifier;

  const FormSection({Key? key, this.selectedIndexNotifier}) : super(key: key);

  @override
  ConsumerState<FormSection> createState() => _FormSectionState();
}

class _FormSectionState extends ConsumerState<FormSection> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  String _searchQuery = '';

  // New state variable for filtering
  String _selectedCategory = 'All';

  // ============================================================
  // 🔄 CPR FORM TOGGLE - Switch between external link and in-app form
  // ============================================================
  // Set to TRUE to use external link (https://employees.courthousefit.com/emp-forms/cpr/)
  // Set to FALSE to use the built-in CPR registration form
  static const bool USE_EXTERNAL_CPR_FORM = false;

  // ============================================================

  // Reference to the forms collection in Firestore
  final CollectionReference formsCollection = FirebaseFirestore.instance
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('forms');

  List<Map<String, dynamic>> _recentForms = [];
  bool _isLoadingRecentForms = true;
  final GlobalKey<AnimatedListState> _animatedListKey =
      GlobalKey<AnimatedListState>();

  @override
  void initState() {
    super.initState();
    if (widget.selectedIndexNotifier != null) {
      widget.selectedIndexNotifier!.addListener(_onSelectedIndexChanged);
    }
    _loadRecentForms();
  }

  @override
  void dispose() {
    if (widget.selectedIndexNotifier != null) {
      widget.selectedIndexNotifier!.removeListener(_onSelectedIndexChanged);
    }
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onSelectedIndexChanged() {
    if (widget.selectedIndexNotifier != null &&
        widget.selectedIndexNotifier!.value != 0) {
      _searchFocusNode.unfocus();
    }
  }

  Future<void> _loadRecentForms() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    List<String> recentFormsJson = prefs.getStringList('recent_forms') ?? [];

    setState(() {
      _recentForms = recentFormsJson
          .map((formJson) {
            try {
              return Map<String, dynamic>.from(jsonDecode(formJson));
            } catch (e) {
              debugPrint('Invalid JSON in recent forms: $formJson - Error: $e');
              return null; // Skip invalid entries
            }
          })
          .where((form) => form != null)
          .cast<Map<String, dynamic>>()
          .toList();
    });
  }

  Future<void> _updateRecentForms(Map<String, dynamic> form) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    List<String> recentFormsJson = prefs.getStringList('recent_forms') ?? [];

    // Remove the form if it already exists in the recent list
    recentFormsJson.removeWhere((formJson) {
      try {
        final decodedForm = Map<String, dynamic>.from(jsonDecode(formJson));
        return decodedForm['id'] == form['id'];
      } catch (e) {
        debugPrint('Invalid JSON in recent forms: $formJson - Error: $e');
        return true; // Remove invalid entries
      }
    });

    // Add the form to the top of the list
    try {
      recentFormsJson.insert(0, jsonEncode(form));
    } catch (e) {
      debugPrint('Failed to encode form as JSON: $form - Error: $e');
      return; // Skip saving if the form cannot be serialized
    }

    // Limit the recent forms list to 5 items
    if (recentFormsJson.length > 5) {
      recentFormsJson = recentFormsJson.sublist(0, 5);
    }

    // Save updated recent forms list to shared preferences
    await prefs.setStringList('recent_forms', recentFormsJson);

    // Update the in-memory recent forms list
    setState(() {
      _recentForms = recentFormsJson
          .map((formJson) {
            try {
              return Map<String, dynamic>.from(jsonDecode(formJson));
            } catch (e) {
              debugPrint(
                  'Invalid JSON during updateRecentForms load: $formJson - Error: $e');
              return null;
            }
          })
          .where((form) => form != null)
          .cast<Map<String, dynamic>>()
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Define a maximum width for the content
    const double maxContentWidth = 900.0;
    double horizontalPadding = MediaQuery.of(context).size.width * 0.07;
    double formsListHeight = isMobile(context)
        ? MediaQuery.of(context).size.height * 0.56
        : MediaQuery.of(context).size.height * 0.5;

    final userData = ref.watch(userDataProvider).value;
    // Here, we assume that the userData object has a boolean property `managerForms`
    // which is true if the user can see manager forms.
    final bool managerFormsAccess = userData?.managerForms ?? false;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () {
        FocusScope.of(context).unfocus();
      },
      child: Padding(
        padding:
            EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 20),
        child: Center(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search Field
              Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: maxContentWidth),
                  padding: isMobile(context)
                      ? const EdgeInsets.symmetric(
                          horizontal: 30.0, vertical: 5.0)
                      : const EdgeInsets.symmetric(
                          horizontal: 20.0, vertical: 20.0),
                  child: TextField(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    decoration: InputDecoration(
                      hintText: 'Search forms...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16.0, vertical: 14.0),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value.trim().toLowerCase();
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 10.0),
              // Filter Buttons (pass managerFormsAccess here)
              Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: maxContentWidth),
                  child: _buildFilterButtons(managerFormsAccess),
                ),
              ),
              const SizedBox(height: 10.0),
              // Use StreamBuilder to fetch forms from Firestore
              Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: maxContentWidth),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20.0, vertical: 1.0),
                  child: SizedBox(
                    height: formsListHeight,
                    child: userData == null
                        ? const Center(
                            child: CircularProgressIndicator(),
                          )
                        : _buildFormsList(managerFormsAccess),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build filter buttons for available categories.
  /// The [managerFormsAccess] flag will hide the "Manager Forms" button if false.
  Widget _buildFilterButtons(bool managerFormsAccess) {
    // Gather unique categories from external forms and recent forms.
    // We add "All" at the beginning.
    final Set<String> categorySet = {};

    // Adding categories from externalForms data
    for (var form in externalForms) {
      if (form['category'] != null) {
        categorySet.add(form['category']);
      }
    }

    // Adding categories from recent forms
    for (var form in _recentForms) {
      if (form['category'] != null) {
        categorySet.add(form['category']);
      }
    }

    // Convert the set to a list and sort it if needed.
    List<String> categories = ['All', ...categorySet.toList()];

    // Remove "Manager Forms" if the user does not have access.
    if (!managerFormsAccess) {
      categories.removeWhere((category) => category == 'Manager Forms');
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: categories.map((category) {
          final bool isSelected = _selectedCategory == category;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: ChoiceChip(
              label: Text(
                category,
                style: GoogleFonts.roboto(
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  _selectedCategory = category;
                });
              },
              selectedColor: Colors.blueAccent.shade100,
              backgroundColor: Colors.grey.shade200,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildFormsList(bool managerFormsAccess) {
    return StreamBuilder<QuerySnapshot>(
      stream: formsCollection.snapshots(),
      builder: (BuildContext context, AsyncSnapshot<QuerySnapshot> snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        // Create a list of forms starting with external forms
        List<Map<String, dynamic>> forms = [...externalForms];

        // Add Firestore forms if data is available
        if (snapshot.hasData && snapshot.data != null) {
          final formsData = snapshot.data!.docs;
          forms.addAll(formsData.where((doc) {
            // Only keep documents that actually have a questions field
            final data = doc.data() as Map<String, dynamic>;
            return data.containsKey('questions');
          }).map((doc) {
            final questionsRaw = doc['questions'];
            final questions = questionsRaw is List
                ? questionsRaw
                : (questionsRaw as Map).values.toList();

            return {
              'id': doc.id,
              'name': doc['name'],
              'category': doc['category'],
              'questions': questions,
            };
          }).toList());
        }

        // Filter forms based on the search query
        if (_searchQuery.isNotEmpty) {
          forms = forms
              .where((form) =>
                  form['name'].toString().toLowerCase().contains(_searchQuery))
              .toList();
        }

        // Apply category filter (if not "All")
        if (_selectedCategory != 'All') {
          forms = forms
              .where((form) =>
                  form['category'] != null &&
                  form['category'].toString() == _selectedCategory)
              .toList();
        }

        if (forms.isEmpty) {
          return const Center(
            child: Text('No forms available'),
          );
        }

        // Use _buildFormCategories for both mobile and desktop
        final categorizedFormsWidgets =
            _buildFormCategories(forms, managerFormsAccess);

        return ListView(
          children: categorizedFormsWidgets,
        )
            .animate()
            .fadeIn(duration: 200.ms)
            .slide(begin: const Offset(-0.1, 0), duration: 200.ms);
      },
    );
  }

  List<Widget> _buildFormCategories(
      List<Map<String, dynamic>> forms, bool managerFormsAccess) {
    Map<String, List<Map<String, dynamic>>> categorizedForms = {};

    for (var form in forms) {
      // Ignore the form if it doesn't match the search query (redundant filter, but extra safe)
      if (_searchQuery.isNotEmpty &&
          !form['name'].toString().toLowerCase().contains(_searchQuery)) {
        continue;
      }

      final String category = form['category'] ?? 'Uncategorized';
      if (!categorizedForms.containsKey(category)) {
        categorizedForms[category] = [];
      }
      categorizedForms[category]!.add(form);
    }

    List<Widget> formWidgets = [];

    // Add Recent Forms section if appropriate
    // if (_recentForms.isNotEmpty && _searchQuery.isEmpty) {
    //   formWidgets.add(_buildRecentFormsSection());
    // }

    if (forms.isEmpty) {
      formWidgets.add(const Center(
        child: Text('No forms available'),
      ));
    } else {
      // Add categorized sections
      categorizedForms.forEach((category, forms) {
        // Only include "Manager Forms" if managerFormsAccess is true
        if (category == 'Manager Forms' && !managerFormsAccess) {
          return;
        }

        formWidgets.add(
          Padding(
            key: ValueKey(category),
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Text(
              category,
              style: GoogleFonts.roboto(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.blueGrey[700],
              ),
            ),
          ),
        );
        formWidgets.addAll(forms.map((form) => _buildFormTile(form)).toList());
      });
    }
    return formWidgets;
  }

  // Widget _buildRecentFormsSection() {
  //   if (_searchQuery.isNotEmpty) {
  //     // Hide recent forms when searching
  //     return const SizedBox.shrink();
  //   }
  //
  //   return Column(
  //     crossAxisAlignment: CrossAxisAlignment.start,
  //     children: [
  //       if (_recentForms.isNotEmpty)
  //         Padding(
  //           padding: const EdgeInsets.symmetric(vertical: 8.0),
  //           child: Text(
  //             'Recent Forms',
  //             style: GoogleFonts.roboto(
  //               fontSize: 20,
  //               fontWeight: FontWeight.w600,
  //               color: Colors.blueGrey[700],
  //             ),
  //           ),
  //         ),
  //       ListView.builder(
  //         key: ValueKey(_recentForms.length),
  //         shrinkWrap: true,
  //         physics: const NeverScrollableScrollPhysics(),
  //         itemCount: _recentForms.length,
  //         itemBuilder: (context, index) {
  //           return AnimatedSwitcher(
  //             duration: const Duration(milliseconds: 200),
  //             child: _buildFormTile(_recentForms[index]),
  //           );
  //         },
  //       ),
  //     ],
  //   );
  // }

  Widget _buildFormTile(Map<String, dynamic> form) {
    bool isCustomForm =
        form['isCustomForm'] == true; // Check if it's a custom form
    bool isExternal = form.containsKey('url') &&
        !isCustomForm; // External forms that aren't custom

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Card(
        elevation: 4.0,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.0)),
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          title: Text(
            form['name'],
            style: GoogleFonts.roboto(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.blueGrey[800],
            ),
          ),
          trailing: Icon(
            isExternal ? Icons.open_in_new : Icons.arrow_forward_ios,
            size: 20,
            color: Colors.blueGrey,
          ),
          onTap: () {
            _updateRecentForms(form);
            if (isCustomForm) {
              _showCustomForm(form);
            } else if (isExternal) {
              _openExternalForm(form['url']);
            } else {
              _showFormDialog(form);
            }
          },
        ),
      )
          .animate()
          .fadeIn(duration: 200.ms)
          .slide(begin: const Offset(0.1, 0), duration: 200.ms),
    );
  }

  void _openExternalForm(String url) async {
    final Uri uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    } else {
      throw 'Could not launch $url';
    }
  }

  void _showCustomForm(Map<String, dynamic> form) {
    // Handle custom forms based on their ID
    if (form['id'] == 'cpr_signup') {
      // Get current user to check if they're a developer
      final userData = ref.read(userDataProvider).value;
      final bool isDeveloper = userData?.developer ?? false;

      // Only show internal form to developers, everyone else gets external link
      if (isDeveloper && !USE_EXTERNAL_CPR_FORM) {
        // Use built-in CPR registration form (developer preview only)
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          isDismissible: false,
          enableDrag: false,
          builder: (context) {
            return ProviderScope(
              parent: ProviderScope.containerOf(context),
              child: const CPRRegistrationForm(),
            );
          },
        );
      } else if (form.containsKey('url')) {
        // Use external link for non-developers or when toggle is enabled
        _openExternalForm(form['url']);
      }
    }
  }

  void _showFormDialog(Map<String, dynamic> form) {
    final rawQuestions = form['questions'];

    final normalizedQuestions = rawQuestions is List
        ? rawQuestions
        : (rawQuestions as Map).values.toList();

    List<Question> questions = parseQuestions(normalizedQuestions);

    // Clear previous form state
    ref.read(formStateProvider.notifier).clearResponses();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      builder: (context) {
        return ProviderScope(
          parent: ProviderScope.containerOf(context),
          child: FormDialogContent(form: form, questions: questions),
        );
      },
    );
  }

  List<Question> parseQuestions(List<dynamic> questionsData) {
    return questionsData.map<Question>((questionData) {
      final String type = questionData['type'];

      // 🔐 Convert to int safely, even if it's a string in Firestore
      final int id = int.tryParse(questionData['id'].toString()) ?? 0;

      final String text = questionData['text'];
      final bool isRequired = questionData['required'] ?? false;

      Conditional? conditional;
      if (questionData['conditional'] != null) {
        conditional = Conditional.fromMap(questionData['conditional']);
      }

      switch (type) {
        case 'yes_no_optional_comment':
          return YesNoOptionalCommentModel(
            id: id,
            text: text,
            isRequired: isRequired,
            conditional: conditional,
          );
        case 'dropdown':
          return DropdownQuestionModel(
            id: id,
            text: text,
            options: List<String>.from(questionData['options']),
            isRequired: isRequired,
            conditional: conditional,
          );
        case 'notes':
          return NotesModel(
            id: id,
            text: text,
            isRequired: isRequired,
            conditional: conditional,
          );
        case 'currency':
          return CurrencyModel(
            id: id,
            text: text,
            isRequired: isRequired,
            conditional: conditional,
          );
        case 'number':
          return NumberQuestionModel(
            id: id,
            text: text,
            isRequired: isRequired,
            conditional: conditional,
          );
        case 'text':
          return TextQuestionModel(
            id: id,
            text: text,
            isRequired: isRequired,
            conditional: conditional,
          );
        case 'yes_no':
          return YesNoQuestionModel(
            id: id,
            text: text,
            isRequired: isRequired,
            conditional: conditional,
          );
        case 'image':
          return ImageQuestionModel(
            id: id,
            text: text,
            isRequired: isRequired,
            conditional: conditional,
          );

        default:
          throw UnsupportedError('Unsupported question type: $type');
      }
    }).toList();
  }
}
