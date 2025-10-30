import 'dart:async';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_signin_button/button_list.dart';
import 'package:flutter_signin_button/button_view.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../home/main/main_screen.dart';
import '../providers/auth_provider.dart';
import '../../../services/authorized_users_repo.dart';

class LoginScreen extends ConsumerStatefulWidget {
  final bool unauthorized;

  const LoginScreen({super.key, this.unauthorized = false});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  final String businessId = 'courthouse_club_fitness';
  bool _hasEmailBeenVerified = false;
  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();
  Timer? _emailDebounce;

  // Email validation
  String? _emailValidationMessage;
  bool _isPasswordFieldEnabled = true;

  // Animation
  late AnimationController _animationController;
  late Animation<double> _animation;

  /// A helper getter to see if the email is currently valid
  /// (no error message + text is not empty).
  bool get _isEmailValid =>
      _hasEmailBeenVerified && _emailValidationMessage == null;

  @override
  void initState() {
    super.initState();
    _loadCachedEmail();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeIn,
    );
    _animationController.forward();

    _emailController.addListener(() {
      if (_emailDebounce?.isActive ?? false) _emailDebounce!.cancel();
      _emailDebounce = Timer(const Duration(milliseconds: 500), _validateEmail);
    });

    // ✅ Show unauthorized dialog if redirected
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.unauthorized) {
        _showUnauthorizedDialog();
      }
    });
  }

  void _showUnauthorizedDialog() {
    showDialog(
      context: context,
      barrierDismissible: false, // Prevents clicking outside to dismiss
      builder: (context) => AlertDialog(
        title: const Text("Access Denied"),
        content: const Text(
            "This account is not authorized to access the system.\n\n"
            "If you believe this is a mistake, please contact your administrator.\n\n"
            "** If you're seeing this after signing out, it's probably not true. I'm fixing it."),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  Future<void> _loadCachedEmail() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedEmail = prefs.getString('cached_email') ?? '';
    _emailController.text = cachedEmail; // Pre-fill the email field
  }

  Future<void> _cacheEmail(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('cached_email', email); // Save the email
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    _animationController.dispose();
    _emailDebounce?.cancel();
    super.dispose();
  }

  Future<void> _validateEmail() async {
    final email = _emailController.text.trim();

    // Only do the Firestore check if the email ends with .com or .org
    if (email.endsWith('.com') || email.endsWith('.org')) {
      setState(() {
        _isLoading = true;
        _emailValidationMessage = null;
        _hasEmailBeenVerified = false; // reset before we check
      });

      try {
        final repo = AuthorizedUsersRepo();
        final profile = await repo.findUserByEmailField(email, businessId: businessId);
        
        if (profile != null) {
          if (email.endsWith('@gmail.com') ||
              email.endsWith('@courthousefit.com')) {
            setState(() {
              _emailValidationMessage = 'Please use "Sign in with Google".';
              _isPasswordFieldEnabled = false;
              _hasEmailBeenVerified = false;
            });
          } else {
            // Email is valid for email-password sign in
            setState(() {
              _emailValidationMessage = null;
              _isPasswordFieldEnabled = true;
              _hasEmailBeenVerified = true; // Mark as verified
            });
          }
        } else {
          setState(() {
            _emailValidationMessage =
                'This email is not associated with an account. Please contact your supervisor if you think this is a mistake.';
            _isPasswordFieldEnabled = false;
            _hasEmailBeenVerified = false;
          });
        }
      } catch (e) {
        setState(() {
          _emailValidationMessage =
              'An error occurred while validating the email.';
          _isPasswordFieldEnabled = false;
          _hasEmailBeenVerified = false;
        });
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    } else {
      // If the user hasn't typed something ending in .com/.org,
      // consider it not "verified" yet:
      setState(() {
        _emailValidationMessage = null;
        _isPasswordFieldEnabled = true;
        _hasEmailBeenVerified = false;
      });
    }
  }

  Future<void> _signInWithEmailAndPassword() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        final email = _emailController.text.trim();
        final password = _passwordController.text.trim();

        // Authenticate the user using the email and password
        await ref.read(authServiceProvider).signIn(email, password);

        // Cache the email after successful login
        await _cacheEmail(email);

        // Navigate to the home screen
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const MainScreen(),
          ),
        );
      } on FirebaseAuthException catch (e) {
        String errorMessage;
        switch (e.code) {
          case 'account-disabled':
            errorMessage = 'This account has been deactivated. Please contact your administrator if you believe this is a mistake.';
            break;
          case 'account-not-found':
            errorMessage = 'This account is not authorized to access the system. Please contact your administrator.';
            break;
          case 'user-not-found':
          case 'wrong-password':
          case 'invalid-credential':
            errorMessage = 'Invalid email or password. Please try again.';
            break;
          case 'user-disabled':
            errorMessage = 'This account has been disabled. Please contact your administrator.';
            break;
          case 'too-many-requests':
            errorMessage = 'Too many failed login attempts. Please try again later.';
            break;
          default:
            errorMessage = e.message ?? 'Authentication error occurred.';
        }
        _showErrorMessage(errorMessage);
      } catch (e) {
        _showErrorMessage('An unexpected error occurred. Please try again.');
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  Future<void> _signInWithGoogle() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    final GoogleSignIn googleSignIn = GoogleSignIn(
      forceCodeForRefreshToken: true, // Prevents automatic sign-in persistence
      scopes: ['email'],
    );

    StreamSubscription<GoogleSignInAccount?>? signInListener;

    try {
      signInListener = googleSignIn.onCurrentUserChanged.listen((account) {
        if (account == null && mounted) {
          setState(() {
            _isLoading = false;
          });
          _showErrorMessage('Google sign-in was canceled.');
          signInListener?.cancel();
        }
      });

      if (kIsWeb) {
        final GoogleAuthProvider googleProvider = GoogleAuthProvider();
        googleProvider.setCustomParameters({
          'prompt': 'select_account', // Forces account selection
          'login_hint': 'courthousefit.com', // Suggests work email
        });
        await FirebaseAuth.instance.signInWithPopup(googleProvider);
      } else {
        final googleUser = await googleSignIn.signIn().timeout(
          const Duration(seconds: 5),
          onTimeout: () async {
            await googleSignIn.signOut();
            if (mounted) {
              setState(() {
                _isLoading = false;
              });
              _showErrorMessage('Google sign-in was canceled.');
            }
            return null;
          },
        );

        if (googleUser == null) {
          await googleSignIn.signOut();
          if (mounted) {
            setState(() {
              _isLoading = false;
            });
            _showErrorMessage('Google sign-in was canceled.');
          }
          return;
        }

        final googleAuth = await googleUser.authentication;
        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        await ref.read(authServiceProvider).signInWithCredential(credential);
      }

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MainScreen()),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        String errorMessage;
        switch (e.code) {
          case 'account-disabled':
            errorMessage = 'This account has been deactivated. Please contact your administrator if you believe this is a mistake.';
            break;
          case 'account-not-found':
            errorMessage = 'This account is not authorized to access the system. Please contact your administrator.';
            break;
          case 'user-disabled':
            errorMessage = 'This account has been disabled. Please contact your administrator.';
            break;
          default:
            errorMessage = e.message ?? 'Authentication error occurred.';
        }
        _showErrorMessage(errorMessage);
      }
    } catch (e) {
      if (mounted) {
        _showErrorMessage('An unexpected error occurred. Please try again.');
      }
    } finally {
      signInListener?.cancel();
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _showErrorMessage('Please enter your email to reset password.');
      return;
    }

    try {
      await ref.read(authServiceProvider).resetPassword(email);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password reset email sent.')),
      );
    } catch (e) {
      _showErrorMessage('An error occurred. Please try again.');
    }
  }

  void _showErrorMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF345d7d), Color(0xFF223f58)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: FadeTransition(
          opacity: _animation,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 32.0),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  double maxWidth = screenWidth < 500 ? screenWidth * 0.9 : 420;

                  return Center(
                      child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                      child: Container(
                        width: maxWidth,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24.0, vertical: 32),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.25),
                              blurRadius: 30,
                              offset: const Offset(0, 10),
                            )
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Lottie.asset(
                                'assets/lottie/ch_logo_main_white.json',
                                height: 200,
                                repeat: false,
                              ),
                              const SizedBox(height: 24),

                              // Google Sign In
                              SizedBox(
                                width: double.infinity,
                                child: Opacity(
                                  opacity: _isLoading ? 0.5 : 1.0,
                                  child: IgnorePointer(
                                    ignoring: _isLoading,
                                    child: SignInButton(
                                      Buttons.Google,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      text: "Sign in with Google",
                                      onPressed: _signInWithGoogle,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),

                              // Divider
                              const Row(
                                children: [
                                  Expanded(child: Divider(thickness: 1.5)),
                                  Padding(
                                    padding:
                                        EdgeInsets.symmetric(horizontal: 8.0),
                                    child: Text(
                                      'or use email',
                                      style: TextStyle(color: Colors.white70),
                                    ),
                                  ),
                                  Expanded(child: Divider(thickness: 1.5)),
                                ],
                              ),
                              const SizedBox(height: 20),

                              // Email Field
                              _buildEmailField(),

                              const SizedBox(height: 16),

                              // Password Field
                              _buildPasswordField(),

                              const SizedBox(height: 8),

                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: _isLoading ? null : _resetPassword,
                                  child: const Text(
                                    'Forgot Password?',
                                    style: TextStyle(color: Colors.white70),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 16),

                              // Sign In Button
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed:
                                      _isPasswordFieldEnabled && !_isLoading
                                          ? _signInWithEmailAndPassword
                                          : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blueGrey[700],
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 16),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Text(
                                          'Sign In',
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 16),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ));
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmailField() {
    return TextFormField(
      style: const TextStyle(color: Colors.white),
      controller: _emailController,
      focusNode: _emailFocusNode,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      onFieldSubmitted: (_) {
        _emailFocusNode.unfocus();
        FocusScope.of(context).requestFocus(_passwordFocusNode);
      },
      decoration: InputDecoration(
        labelText: 'Email',
        filled: true,
        fillColor: Colors.white.withOpacity(0.1),
        labelStyle: const TextStyle(color: Colors.white),
        prefixIcon: const Icon(Icons.email, color: Colors.white),
        suffixIcon:
            _isEmailValid ? const Icon(Icons.check, color: Colors.green) : null,
        errorText: _emailValidationMessage,
        enabledBorder: OutlineInputBorder(
          borderSide:
              BorderSide(color: _isEmailValid ? Colors.green : Colors.white38),
          borderRadius: BorderRadius.circular(12),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(
              color: _isEmailValid ? Colors.green : Colors.white70, width: 2),
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please enter your email';
        }
        final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+');
        if (!emailRegex.hasMatch(value)) {
          return 'Please enter a valid email';
        }
        return null;
      },
    );
  }

  Widget _buildPasswordField() {
    return TextFormField(
      style: const TextStyle(color: Colors.white),
      controller: _passwordController,
      focusNode: _passwordFocusNode,
      obscureText: true,
      textInputAction: TextInputAction.done,
      enabled: _isPasswordFieldEnabled,
      onFieldSubmitted: (_) {
        if (_isPasswordFieldEnabled && !_isLoading) {
          _signInWithEmailAndPassword();
        }
      },
      decoration: InputDecoration(
        labelText: 'Password',
        filled: true,
        fillColor: Colors.white.withOpacity(0.1),
        labelStyle: const TextStyle(color: Colors.white),
        prefixIcon: const Icon(Icons.lock, color: Colors.white),
        enabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Colors.white38),
          borderRadius: BorderRadius.circular(12),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Colors.white70, width: 2),
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
