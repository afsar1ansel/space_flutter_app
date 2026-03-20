import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

import 'employee_task_screen.dart'; 

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _showPassword = false;
  bool _isLoading = false;
  String _error = "";

  Future<void> _handleLogin() async {
    final phone = _phoneController.text.trim();
    final password = _passwordController.text.trim();

    if (phone.isEmpty) {
      setState(() => _error = "Phone number is required.");
      return;
    }
    if (password.isEmpty) {
      setState(() => _error = "Password is required.");
      return;
    }

    setState(() {
      _isLoading = true;
      _error = "";
    });

    try {
      
      final response = await _apiService.validateUser(phone, password);

      // 1. Match React logic: Check for errFlag
      if (response['errFlag'] == 0) {
        final prefs = await SharedPreferences.getInstance();
        
        // Save Session Data
        await prefs.setString('token', response['token'] ?? '');
        await prefs.setString('username', response['employeeName'] ?? '');
        await prefs.setString('userType', 'employee');

        // Permissions Encoding (Matching React's btoa)
        final permissionsString = jsonEncode(response['page_access']);
        final encodedPermissions = base64Encode(utf8.encode(permissionsString));
        await prefs.setString('permission', encodedPermissions);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Login Successful! Welcome, ${response['employeeName']}')),
          );

          // 2. Dynamic Navigation (Matching React's page_route logic)
          String initialRoute = '/employee-task'; // Default fallback
          if (response['page_access'] != null && (response['page_access'] as List).isNotEmpty) {
            initialRoute = response['page_access'][0]['page_route'] ?? initialRoute;
          }

          if (!context.mounted) return;
          Navigator.of(context).pushReplacement(
           MaterialPageRoute(builder: (context) => const EmployeeTaskScreen()),
          );
        }
      } else {
        // Handle API-level errors (e.g., wrong password)
        setState(() => _error = response['message'] ?? "An unknown error occurred.");
      }
    } catch (e) {
      setState(() {
        _error = e.toString().contains('Connection refused') 
            ? "Could not connect to server." 
            : e.toString().replaceAll('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background Gradient (Matching "animated-background" class)
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0F172A), Color(0xFF1E293B), Color(0xFF0F172A)],
              ),
            ),
          ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo Container (Matching React <img>)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 32),
                    child: Image.asset(
                      'assets/logo.png', // Ensure this matches your pubspec.yaml
                      height: 80,
                      width: 280,
                      errorBuilder: (context, error, stackTrace) => Text(
                        'SPACE LUGGAGE',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                  ),
                  
                  // Card UI (Matching Shadcn/ui Card in React)
                  Container(
                    constraints: const BoxConstraints(maxWidth: 450),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        )
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Employee Login',
                            style: GoogleFonts.outfit(
                              fontSize: 24,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Sign in to your employee portal',
                            style: TextStyle(color: Colors.grey),
                          ),
                          const SizedBox(height: 32),
                          
                          _buildInputLabel("Phone Number"),
                          _buildTextField(
                            controller: _phoneController,
                            placeholder: 'Enter your phone number',
                            icon: LucideIcons.phone,
                          ),
                          
                          const SizedBox(height: 20),
                          
                          _buildInputLabel("Password"),
                          _buildPasswordField(),
                          
                          if (_error.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: Text(
                                _error,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.red, fontSize: 13),
                              ),
                            ),
                          
                          const SizedBox(height: 32),
                          
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _handleLogin,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0F172A),
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: Colors.grey,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                elevation: 0,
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
                                  : const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(LucideIcons.logIn, size: 18),
                                        SizedBox(width: 10),
                                        Text(
                                          'Sign In',
                                          style: TextStyle(fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ],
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

  Widget _buildInputLabel(String label) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8.0),
        child: Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String placeholder,
    required IconData icon,
  }) {
    return TextField(
      controller: controller,
      enabled: !_isLoading,
      decoration: InputDecoration(
        hintText: placeholder,
        prefixIcon: Icon(icon, size: 18),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
      ),
    );
  }

  Widget _buildPasswordField() {
    return TextField(
      controller: _passwordController,
      obscureText: !_showPassword,
      enabled: !_isLoading,
      decoration: InputDecoration(
        hintText: 'Enter your password',
        prefixIcon: const Icon(LucideIcons.lock, size: 18),
        suffixIcon: IconButton(
          icon: Icon(_showPassword ? LucideIcons.eyeOff : LucideIcons.eye, size: 18),
          onPressed: () => setState(() => _showPassword = !_showPassword),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
      ),
    );
  }
}