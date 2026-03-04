import 'package:flutter/material.dart';
import '../../data/services/auth_service.dart';
import '../widgets/login_character_widget.dart';
import 'dashboard_screen.dart';

/// Login and registration screen
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();
  final _authService = AuthService();
  
  bool _isLogin = true;
  bool _isLoading = false;
  String? _errorMessage;
  CharacterState _characterState = CharacterState.wave;

  @override
  void initState() {
    super.initState();
    
    // Listen to email field focus
    _emailFocusNode.addListener(() {
      setState(() {
        if (_emailFocusNode.hasFocus) {
          _characterState = _errorMessage != null ? CharacterState.thumbsDown : CharacterState.thumbsUp;
        } else if (!_passwordFocusNode.hasFocus) {
          _characterState = _errorMessage != null ? CharacterState.thumbsDown : CharacterState.wave;
        }
      });
    });

    // Listen to password field focus
    _passwordFocusNode.addListener(() {
      setState(() {
        if (_passwordFocusNode.hasFocus) {
          _characterState = CharacterState.coverEyes;
        } else if (!_emailFocusNode.hasFocus) {
          _characterState = _errorMessage != null ? CharacterState.thumbsDown : CharacterState.wave;
        }
      });
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      if (_isLogin) {
        // Login
        await _authService.login(
          _emailController.text.trim(),
          _passwordController.text,
        );
      } else {
        // Register
        try {
          await _authService.register(
            _emailController.text.trim(),
            _passwordController.text,
          );
          // After registration, login automatically
          await _authService.login(
            _emailController.text.trim(),
            _passwordController.text,
          );
        } catch (e) {
          // If registration fails, show detailed error
          final errorMsg = e.toString();
          if (errorMsg.contains('Network error')) {
            throw Exception('Cannot connect to server. Make sure the backend is running at http://localhost:8000');
          } else if (errorMsg.contains('422')) {
            throw Exception('Invalid email or password format. Password must be at least 8 characters with 1 uppercase and 1 digit.');
          } else if (errorMsg.contains('400')) {
            throw Exception('Email already registered. Please login instead.');
          } else {
            rethrow;
          }
        }
      }

      // Navigate to dashboard
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '').replaceAll('AuthException: Registration failed: ', '').replaceAll('AuthException: Login failed: ', '');
        // Update character to thumbs down on error
        _characterState = CharacterState.thumbsDown;
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _skipLogin() async {
    // Skip login and go to dashboard (offline mode)
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const DashboardScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Animated Character
                  Center(
                    child: LoginCharacterWidget(
                      state: _characterState,
                      showClosedEyes: _characterState == CharacterState.coverEyes,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // App Title
                  Text(
                    'FocusMind',
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isLogin ? 'Sign in to sync your data' : 'Create an account',
                    style: Theme.of(context).textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),

                  // Email field
                  TextFormField(
                    controller: _emailController,
                    focusNode: _emailFocusNode,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.email),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your email';
                      }
                      if (!value.contains('@')) {
                        return 'Please enter a valid email';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Password field
                  TextFormField(
                    controller: _passwordController,
                    focusNode: _passwordFocusNode,
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.lock),
                    ),
                    obscureText: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your password';
                      }
                      if (!_isLogin && value.length < 8) {
                        return 'Password must be at least 8 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),

                  // Error message
                  if (_errorMessage != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(color: Colors.red.shade900),
                      ),
                    ),

                  // Submit button
                  ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(_isLogin ? 'Sign In' : 'Sign Up'),
                  ),
                  const SizedBox(height: 16),

                  // Toggle login/register
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _isLogin = !_isLogin;
                        _errorMessage = null;
                      });
                    },
                    child: Text(
                      _isLogin
                          ? 'Don\'t have an account? Sign up'
                          : 'Already have an account? Sign in',
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Skip login button
                  TextButton(
                    onPressed: _skipLogin,
                    child: const Text('Skip (Use offline mode)'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
