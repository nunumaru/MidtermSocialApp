import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'root_screen.dart';

// LoginScreen - handles email/password authentication gamit ang Firebase Auth
// StatefulWidget dahil may mga state: _isLoading, _obscurePassword, _errorMessage
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance; // Firebase Auth instance

  bool _isLoading = false;         // Pinipigilan ang double-submit habang nag-lo-login
  bool _obscurePassword = true;    // Toggle para ipakita/itago ang password
  String? _errorMessage;           // Nullable - null kapag walang error

  // _login - nagse-send ng credentials sa Firebase Auth
  // Kapag successful, navigate sa RootScreen (HomeScreen)
  // Kapag failed, ipinakita ang error message mula sa FirebaseAuthException
  Future<void> _login() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null; // I-clear ang previous error bago mag-attempt
    });

    try {
      await _auth.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      if (mounted) {
        // pushReplacement - hindi na makakabalik sa LoginScreen after mag-login
        // Pareho ang pattern ng SplashScreen navigation
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const RootScreen()),
        );
      }
    } on FirebaseAuthException catch (e) {
      // FirebaseAuthException - specific error para sa Firebase Auth failures
      // e.g. wrong-password, user-not-found, invalid-email
      setState(() {
        _errorMessage = e.message;
      });
    } finally {
      // Laging ire-reset ang _isLoading kahit may error o success
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    // I-dispose ang controllers para maiwasan ang memory leaks
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        // SafeArea - para hindi matakpan ng status bar o notch ang content
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Welcome back',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Sign in to continue',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 16),
              ),
              const SizedBox(height: 40),

              // Email input field
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress, // Email keyboard layout
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Email',
                  hintStyle: TextStyle(color: Colors.grey.shade600),
                  filled: true,
                  fillColor: Colors.grey.shade900,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: Icon(Icons.email_outlined, color: Colors.grey.shade600),
                ),
              ),
              const SizedBox(height: 16),

              // Password input field
              // obscureText - nagtatago ng password characters
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Password',
                  hintStyle: TextStyle(color: Colors.grey.shade600),
                  filled: true,
                  fillColor: Colors.grey.shade900,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: Icon(Icons.lock_outlined, color: Colors.grey.shade600),
                  // Toggle visibility ng password
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: Colors.grey.shade600,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Error message - visible lang kapag may FirebaseAuthException
              if (_errorMessage != null)
                Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.red, fontSize: 13),
                ),
              const SizedBox(height: 24),

              // Login button - disabled kapag nag-lo-load (_isLoading = true)
              // Nagpapakita ng CircularProgressIndicator habang nag-a-authenticate
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _login,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.black),
                  )
                      : const Text(
                    'Log in',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Sign up link - TODO: i-connect sa RegisterScreen
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text("Don't have an account? ",
                      style: TextStyle(color: Colors.grey.shade500)),
                  GestureDetector(
                    onTap: () {
                      // TODO: Navigator.push to register screen
                    },
                    child: const Text(
                      'Sign up',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}