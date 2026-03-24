import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'login_screen.dart';
import 'root_screen.dart';

// SplashScreen - unang screen na lumalabas pagbukas ng app
// Nagche-check kung may naka-login na user bago mag-navigate
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {

  @override
  void initState() {
    super.initState();
    // Timer - nagwa-wait ng 2 seconds bago mag-navigate
    // para ipakita muna ang splash logo
    Timer(const Duration(seconds: 2), () {
      // Kinukuha ang currently logged-in user mula sa Firebase Auth
      // Kung may user na = diretso sa RootScreen
      // Kung wala = napupunta sa LoginScreen
      final user = FirebaseAuth.instance.currentUser;
      Navigator.pushReplacement( // pushReplacement - hindi na makakabalik sa SplashScreen
        context,
        MaterialPageRoute(
          builder: (context) =>
          user != null ? const RootScreen() : const LoginScreen(),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        color: Colors.black,
        width: double.infinity,
        height: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // App logo - galing sa network image
            Image.network(
              "https://tse1.mm.bing.net/th/id/OIP.AChmW0A5ZVn9S3s5cRRdDgHaHD?pid=ImgDet&w=203&h=193&c=7&o=7&rm=3",
              width: 120,
            ),
            const SizedBox(height: 20),
            const Text(
              "FΛMΣ",
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}