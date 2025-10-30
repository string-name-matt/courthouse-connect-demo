import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../../utils/utils.dart';
import '../../../authentication/providers/user_provider.dart';
import '../../../authentication/screens/change_password_dialog.dart';
import '../../../authentication/screens/login_screen.dart';
import '../../../club_news/club_news_section.dart';
import '../../../forms/screens/forms_section.dart';
import '../../../news/important_news_section.dart';
import 'links/useful_links_section.dart';
import 'user_detail_section.dart';

class HomeScreen extends ConsumerStatefulWidget {
  final ValueNotifier<int>? selectedIndexNotifier;

  const HomeScreen({Key? key, this.selectedIndexNotifier}) : super(key: key);

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _redirected = false; // To prevent repeated redirection

  @override
  Widget build(BuildContext context) {
    final userDataAsync = ref.watch(userDataProvider);

    // Redirect to login if user is unauthorized
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (userDataAsync.value == null && !_redirected) {
        _redirected = true; // Prevent infinite loop
        print("User is unauthorized. Redirecting to login screen...");

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) =>
                const LoginScreen(unauthorized: true), // ✅ Pass flag
          ),
        );
      }
    });

    return userDataAsync.when(
      data: (userData) {
        if (userData == null) {
          return const Center(
            child: Text('Redirecting...'),
          );
        }

        // Handle password change enforcement
        if (userData.requiresPasswordChange && !_redirected) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (context) => ChangePasswordDialog(email: userData.email),
            );
          });
          _redirected = true;
        }

        double horizontalPadding = MediaQuery.of(context).size.width * 0.07;
        double verticalPadding = isMobile(context) ? 10.0 : 30.0;

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                color: Colors.white60,
                padding: EdgeInsets.symmetric(
                    horizontal: horizontalPadding, vertical: verticalPadding),
                child: UserDetailsSection(
                  userData: userData,
                  onVisitTapped: (int screenIndex) {
                    widget.selectedIndexNotifier?.value = screenIndex;
                  },
                ),
              ),
              const SizedBox(height: 50),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: const ImportantNewsSection(),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: const ClubNewsSection(),
              ),
              const SizedBox(height: 50),
              const UsefulLinksSection(),
              const SizedBox(height: 50),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1550),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 20, right: 20),
                        child: RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: 'YOUR ',
                                style: TextStyle(
                                  fontWeight: FontWeight.normal,
                                  color: Colors.blueGrey[800],
                                  fontSize: isMobile(context) ? 18 : 20,
                                ),
                              ),
                              TextSpan(
                                text: 'FORMS',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blueGrey[500],
                                  fontSize: isMobile(context) ? 20 : 20,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.only(left: 20, right: 20),
                        child: Divider(thickness: 1.5),
                      ),
                    ],
                  ),
                ),
              ),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1600),
                  child: FormSection(
                      selectedIndexNotifier: widget.selectedIndexNotifier),
                ),
              ),
              const SizedBox(height: 50),
            ],
          ),
        );
      },
      loading: () => Skeletonizer(
        child: Container(
          color: Colors.blueGrey[50],
          height: 200,
          width: double.infinity,
        ),
      ),
      error: (error, stack) => Center(child: Text('Error: $error')),
    );
  }
}
