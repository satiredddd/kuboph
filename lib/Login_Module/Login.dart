import 'dart:developer';

import 'package:kuboph/Login_Module/Signup.dart';
import 'package:kuboph/Login_Module/auth.dart';
import 'package:kuboph/widgets/captcha_puzzle.dart';
import 'package:kuboph/main_screen.dart';
import 'package:kuboph/widgets/button.dart';
import 'package:kuboph/widgets/textfield.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _auth = AuthService();

  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isGoogleLoading = false;
  bool _isFacebookLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    super.dispose();
    _email.dispose();
    _password.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE4E4E4),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 25),
                child: Column(
                  children: [
                    const SizedBox(height: 1),
                    const Image(image: AssetImage('assets/final.png')),
                    
                    // Error Message Banner
                    if (_errorMessage != null)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 20),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade300),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.error_outline, color: Colors.red.shade700, size: 20),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: TextStyle(
                                  color: Colors.red.shade700,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.close, color: Colors.red.shade700, size: 18),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () {
                                setState(() {
                                  _errorMessage = null;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    
                    CustomTextField(
                      hint: "Enter Email",
                      label: "Email",
                      controller: _email,
                    ),
                    const SizedBox(height: 20),
                    CustomTextField(
                      hint: "Enter Password",
                      label: "Password",
                      controller: _password,
                      isPassword: true,
                      obscureText: _obscurePassword,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility_off : Icons.visibility,
                          color: Colors.grey,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Forgot Password
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _showForgotPasswordDialog,
                        child: const Text(
                          'Forgot Password?',
                          style: TextStyle(
                            color: Color(0xFF8B7355),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    CustomButton(
                      label: "Login",
                      onPressed: _login,
                    ),
                    const SizedBox(height: 20),
                    // Divider with "OR"
                    Row(
                      children: [
                        Expanded(child: Divider(color: Colors.grey[400], thickness: 1)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            "OR",
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ),
                        Expanded(child: Divider(color: Colors.grey[400], thickness: 1)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Google Sign-In Button - Full Width
                    SizedBox(
                      width: double.infinity,
                      child: _isGoogleLoading
                          ? const Center(child: CircularProgressIndicator())
                          : OutlinedButton.icon(
                              onPressed: _signInWithGoogle,
                              icon: Image.asset(
                                'assets/google_logo.png',
                                height: 24,
                                width: 24,
                                errorBuilder: (context, error, stackTrace) {
                                  return const Icon(Icons.g_mobiledata,
                                      size: 24, color: Colors.red);
                                },
                              ),
                              label: const Text(
                                'Continue with Google',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.black87,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 24, vertical: 12),
                                side: BorderSide(color: Colors.grey[300]!),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                backgroundColor: Colors.white,
                              ),
                            ),
                    ),
                    const SizedBox(height: 12),
                    // Facebook Sign-In Button - Full Width
                    SizedBox(
                      width: double.infinity,
                      child: _isFacebookLoading
                          ? const Center(child: CircularProgressIndicator())
                          : OutlinedButton.icon(
                              onPressed: _signInWithFacebook,
                              icon: Image.asset(
                                'assets/facebook_logo.png',
                                height: 24,
                                width: 24,
                                errorBuilder: (context, error, stackTrace) {
                                  return const Icon(Icons.facebook,
                                      size: 24, color: Colors.blue);
                                },
                              ),
                              label: const Text(
                                'Continue with Facebook',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.black87,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 24, vertical: 12),
                                side: BorderSide(color: Colors.grey[300]!),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                backgroundColor: Colors.white,
                              ),
                            ),
                    ),
                    const SizedBox(height: 20),
                    // Sign Up Link
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Text("Don't have an account? "),
                      InkWell(
                        onTap: () => goToSignup(context),
                        child:
                            const Text("Signup", style: TextStyle(color: Colors.red)),
                      )
                    ]),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
          // Terms and Privacy Policy - Fixed at bottom
          Container(
            color: const Color(0xFFE4E4E4),
            padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 15),
            child: RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.black87,
                ),
                children: [
                  const TextSpan(text: 'By continuing, you agree to our '),
                  WidgetSpan(
                    child: GestureDetector(
                      onTap: () => _launchURL(
                          'https://www.termsfeed.com/live/0d580de1-09c8-48b2-9f8d-d628956039d5'),
                      child: const Text(
                        'Privacy & Cookie Policy',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.blue,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
                  const TextSpan(text: ' and '),
                  WidgetSpan(
                    child: GestureDetector(
                      onTap: () => _launchURL(
                          'https://www.termsfeed.com/live/b163cd80-1a78-4713-8270-8dcb658dc44d'),
                      child: const Text(
                        'Terms & Conditions',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.blue,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Launch URL helper
  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      log('Could not launch $url');
    }
  }

  goToSignup(BuildContext context) => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const SignupScreen()),
      );

  goToHome(BuildContext context) => Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const MainScreen()),
      );

  // Create/Update user profile in Firestore
  Future<void> _createUserProfile(User user) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'email': user.email,
        'displayName': user.displayName ?? user.email?.split('@')[0] ?? 'User',
        'photoURL': user.photoURL,
        'lastLogin': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      log('Error creating user profile: $e');
    }
  }

  // Forgot Password Dialog
  void _showForgotPasswordDialog() {
    final emailController = TextEditingController();
    String? dialogError;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Reset Password'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Enter your email address and we\'ll send you a link to reset your password.',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              
              // Error message in dialog
              if (dialogError != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.red.shade300),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red.shade700, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          dialogError!,
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              
              TextField(
                controller: emailController,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (emailController.text.isEmpty) {
                  setDialogState(() {
                    dialogError = 'Please enter your email';
                  });
                  return;
                }
                
                try {
                  await FirebaseAuth.instance.sendPasswordResetEmail(
                    email: emailController.text.trim(),
                  );
                  
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Password reset email sent! Check your inbox.'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } on FirebaseAuthException catch (e) {
                  String message = 'Failed to send reset email';
                  if (e.code == 'user-not-found') {
                    message = 'No account found with this email';
                  } else if (e.code == 'invalid-email') {
                    message = 'Invalid email address';
                  }
                  
                  setDialogState(() {
                    dialogError = message;
                  });
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF8B7355),
                foregroundColor: Colors.white,
              ),
              child: const Text('Send Reset Link'),
            ),
          ],
        ),
      ),
    );
  }

  void _showCaptchaAndLogin() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => CaptchaPuzzleDialog(
        onSuccess: () {
          _performLogin();
        },
        onCancel: () {
          // User cancelled CAPTCHA
        },
      ),
    );
  }

  _login() async {
    // Validate inputs first
    if (_email.text.trim().isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your email address';
      });
      return;
    }

    if (_password.text.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your password';
      });
      return;
    }

    // Clear previous error and show CAPTCHA
    setState(() {
      _errorMessage = null;
    });
    
    _showCaptchaAndLogin();
  }

  Future<void> _performLogin() async {
    try {
      final user = await _auth.loginUserWithEmailAndPassword(
        _email.text.trim(),
        _password.text,
      );

      if (user != null) {
        log("User Logged In");
        await _createUserProfile(user);
        if (mounted) {
          goToHome(context);
        }
      } else {
        // If user is null but no exception was thrown
        setState(() {
          _errorMessage = 'Login failed. Please check your credentials.';
        });
      }
    } on FirebaseAuthException catch (e) {
      log('FirebaseAuthException: ${e.code} - ${e.message}');
      String message = 'Login failed. Please try again.';
      
      switch (e.code) {
        case 'wrong-password':
          message = 'Incorrect password. Please try again.';
          break;
        case 'user-not-found':
          message = 'No account found with this email address.';
          break;
        case 'invalid-email':
          message = 'Invalid email address format.';
          break;
        case 'user-disabled':
          message = 'This account has been disabled.';
          break;
        case 'too-many-requests':
          message = 'Too many failed login attempts. Please try again later.';
          break;
        case 'invalid-credential':
          message = 'Incorrect email or password.';
          break;
        case 'network-request-failed':
          message = 'Network error. Please check your connection.';
          break;
        case 'operation-not-allowed':
          message = 'Email/password sign-in is not enabled.';
          break;
        default:
          message = 'Login error: ${e.message ?? e.code}';
      }
      
      setState(() {
        _errorMessage = message;
      });
    } catch (e) {
      log('General error during login: $e');
      setState(() {
        _errorMessage = 'An unexpected error occurred. Please try again.';
      });
    }
  }

  _signInWithGoogle() async {
    setState(() {
      _isGoogleLoading = true;
      _errorMessage = null;
    });

    try {
      final user = await _auth.signInWithGoogle();

      setState(() {
        _isGoogleLoading = false;
      });

      if (user != null) {
        log("Google Sign-In Successful");
        await _createUserProfile(user);
        if (mounted) {
          goToHome(context);
        }
      } else {
        setState(() {
          _errorMessage = 'Google sign-in was cancelled.';
        });
        log("Google Sign-In Failed or Cancelled");
      }
    } catch (e) {
      log('Google Sign-In Error: $e');
      setState(() {
        _isGoogleLoading = false;
        _errorMessage = 'Google sign-in failed. Please try again.';
      });
    }
  }

  _signInWithFacebook() async {
    setState(() {
      _isFacebookLoading = true;
      _errorMessage = null;
    });

    try {
      final user = await _auth.signInWithFacebook();

      setState(() {
        _isFacebookLoading = false;
      });

      if (user != null) {
        log("Facebook Sign-In Successful");
        await _createUserProfile(user);
        if (mounted) {
          goToHome(context);
        }
      } else {
        setState(() {
          _errorMessage = 'Facebook sign-in was cancelled.';
        });
        log("Facebook Sign-In Failed or Cancelled");
      }
    } catch (e) {
      log('Facebook Sign-In Error: $e');
      setState(() {
        _isFacebookLoading = false;
        _errorMessage = 'Facebook sign-in failed. Please try again.';
      });
    }
  }
}