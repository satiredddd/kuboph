import 'dart:developer';

import 'package:kuboph/Login_Module/auth.dart';
import 'package:kuboph/Login_Module/login.dart';
import 'package:kuboph/main_screen.dart';
import 'package:kuboph/widgets/button.dart';
import 'package:kuboph/widgets/textfield.dart';
import 'package:kuboph/widgets/captcha_puzzle.dart'; // Import the CAPTCHA widget
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _auth = AuthService();

  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _street = TextEditingController();
  final _postalCode = TextEditingController();
  final _landmark = TextEditingController();
  
  bool _obscurePassword = true;
  String _selectedCity = 'Manila';
  String? _errorMessage;

  // List of cities in Metro Manila
  final List<String> _metromanilaCities = [
    'Manila',
    'Quezon City',
    'Caloocan',
    'Las Piñas',
    'Makati',
    'Malabon',
    'Mandaluyong',
    'Marikina',
    'Muntinlupa',
    'Navotas',
    'Parañaque',
    'Pasay',
    'Pasig',
    'Pateros',
    'San Juan',
    'Taguig',
    'Valenzuela',
  ];

  @override
  void dispose() {
    super.dispose();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _street.dispose();
    _postalCode.dispose();
    _landmark.dispose();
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
                    
                    // Name Field
                    CustomTextField(
                      hint: "Enter Name",
                      label: "Name",
                      controller: _name,
                    ),
                    const SizedBox(height: 20),
                    
                    // Email Field
                    CustomTextField(
                      hint: "Enter Email",
                      label: "Email",
                      controller: _email,
                    ),
                    const SizedBox(height: 20),
                    
                    // Password Field
                    CustomTextField(
                      hint: "Enter Password (min 6 characters)",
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
                    const SizedBox(height: 20),
                    
                    // Address Section Header
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          'Delivery Address',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[800],
                          ),
                        ),
                      ),
                    ),
                    
                    // Country Field (Disabled)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey[400]!),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.location_on, color: Colors.grey[600]),
                          const SizedBox(width: 10),
                          Text(
                            'Philippines',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[700],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 15),
                    
                    // Region Field (Disabled)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey[400]!),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.map, color: Colors.grey[600]),
                          const SizedBox(width: 10),
                          Text(
                            'Metro Manila',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[700],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 15),
                    
                    // City Dropdown
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF8B7355)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedCity,
                          isExpanded: true,
                          icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF8B7355)),
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.black87,
                          ),
                          items: _metromanilaCities.map((String city) {
                            return DropdownMenuItem<String>(
                              value: city,
                              child: Row(
                                children: [
                                  const Icon(Icons.location_city, 
                                    color: Color(0xFF8B7355), 
                                    size: 20
                                  ),
                                  const SizedBox(width: 10),
                                  Text(city),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (String? newValue) {
                            setState(() {
                              _selectedCity = newValue!;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    
                    // Street Address
                    CustomTextField(
                      hint: "House/Unit/Floor No., Building Name, Street Name",
                      label: "Street Address",
                      controller: _street,
                    ),
                    const SizedBox(height: 15),
                    
                    // Postal Code
                    CustomTextField(
                      hint: "Enter Postal Code",
                      label: "Postal Code",
                      controller: _postalCode,
                    ),
                    const SizedBox(height: 15),
                    
                    // Landmark
                    CustomTextField(
                      hint: "Nearby landmark (Optional)",
                      label: "Landmark",
                      controller: _landmark,
                    ),
                    const SizedBox(height: 30),
                    
                    CustomButton(
                      label: "Signup",
                      onPressed: _signup,
                    ),
                    const SizedBox(height: 20),
                    
                    // Login Link
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Text("Already have an account? "),
                      InkWell(
                        onTap: () => goToLogin(context),
                        child:
                            const Text("Login", style: TextStyle(color: Colors.red)),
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

  goToLogin(BuildContext context) => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );

  goToHome(BuildContext context) => Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const MainScreen()),
      );

  // Create user profile in Firestore
  Future<void> _createUserProfile(User user, String displayName) async {
    try {
      // Update Firebase Auth display name
      await user.updateDisplayName(displayName);

      // Build complete address
      String completeAddress = '${_street.text}, $_selectedCity, Metro Manila, Philippines ${_postalCode.text}';
      if (_landmark.text.isNotEmpty) {
        completeAddress += ' (Near ${_landmark.text})';
      }

      // Create user document in Firestore
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'email': user.email,
        'displayName': displayName,
        'name': displayName,
        'createdAt': FieldValue.serverTimestamp(),
        'role': 'customer',
        // Address fields
        'address': {
          'country': 'Philippines',
          'region': 'Metro Manila',
          'city': _selectedCity,
          'street': _street.text,
          'postalCode': _postalCode.text,
          'landmark': _landmark.text,
          'completeAddress': completeAddress,
        },
      });

      log('User profile created successfully');
    } catch (e) {
      log('Error creating user profile: $e');
      rethrow;
    }
  }

  void _showCaptchaAndSignup() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => CaptchaPuzzleDialog(
        onSuccess: () {
          _performSignup();
        },
        onCancel: () {
          // User cancelled CAPTCHA
        },
      ),
    );
  }

  _signup() async {
    // Validate required fields
    if (_name.text.trim().isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your name';
      });
      return;
    }

    if (_email.text.trim().isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your email address';
      });
      return;
    }

    if (_password.text.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a password';
      });
      return;
    }

    if (_password.text.length < 6) {
      setState(() {
        _errorMessage = 'Password must be at least 6 characters';
      });
      return;
    }

    if (_street.text.trim().isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your street address';
      });
      return;
    }

    if (_postalCode.text.trim().isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your postal code';
      });
      return;
    }

    // Clear error and show CAPTCHA
    setState(() {
      _errorMessage = null;
    });

    _showCaptchaAndSignup();
  }

  Future<void> _performSignup() async {
    try {
      final user = await _auth.createUserWithEmailAndPassword(
        _email.text.trim(),
        _password.text,
      );
      
      if (user != null) {
        log("User Created Successfully");
        await _createUserProfile(user, _name.text.trim());
        
        if (mounted) {
          goToHome(context);
        }
      } else {
        setState(() {
          _errorMessage = 'Failed to create account. Please try again.';
        });
      }
    } on FirebaseAuthException catch (e) {
      log('FirebaseAuthException: ${e.code} - ${e.message}');
      String message = 'Signup failed. Please try again.';
      
      switch (e.code) {
        case 'email-already-in-use':
          message = 'This email is already registered. Please login instead.';
          break;
        case 'invalid-email':
          message = 'Invalid email address format.';
          break;
        case 'operation-not-allowed':
          message = 'Email/password accounts are not enabled.';
          break;
        case 'weak-password':
          message = 'Password is too weak. Please use a stronger password.';
          break;
        case 'network-request-failed':
          message = 'Network error. Please check your connection.';
          break;
        default:
          message = 'Signup error: ${e.message ?? e.code}';
      }
      
      setState(() {
        _errorMessage = message;
      });
    } catch (e) {
      log('General error during signup: $e');
      setState(() {
        _errorMessage = 'An unexpected error occurred. Please try again.';
      });
    }
  }
}