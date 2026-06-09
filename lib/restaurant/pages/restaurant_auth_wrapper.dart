import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'restaurant_dashboard_page.dart';
import 'restaurant_registration_page.dart';
import 'restaurant_registration_status_page.dart';

class RestaurantAuthWrapper extends StatelessWidget {
  const RestaurantAuthWrapper({super.key});

  static const Color _bg = Color(0xFFFFFBF7);

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const _RestaurantLoginPage();
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('restaurants')
          .where('ownerId', isEqualTo: user.uid)
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _RestaurantLoadingScreen();
        }

        if (snapshot.hasError) {
          return _RestaurantErrorScreen(
            message: 'Unable to load restaurant profile. Please try again.',
            onRetry: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const RestaurantAuthWrapper()),
              );
            },
          );
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return const RestaurantRegistrationPage();
        }

        final doc = docs.first;
        final data = doc.data();

        final status = (data['registrationStatus'] ?? '').toString();
        final isApproved = data['isApproved'] == true;
        final isActive = data['isActive'] == true;

        if (status == 'approved' && isApproved && isActive) {
          return const RestaurantDashboardPage();
        }

        return RestaurantRegistrationStatusPage(
          restaurantId: doc.id,
        );
      },
    );
  }
}

class _RestaurantLoadingScreen extends StatelessWidget {
  const _RestaurantLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: RestaurantAuthWrapper._bg,
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}
class _RestaurantLoginPage extends StatelessWidget {
  const _RestaurantLoginPage();

  Future<void> _signIn() async {
    final googleUser = await GoogleSignIn().signIn();

    if (googleUser == null) return;

    final googleAuth = await googleUser.authentication;

    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    await FirebaseAuth.instance.signInWithCredential(credential);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFBF7),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.storefront_rounded,
                size: 80,
                color: Colors.orange,
              ),
              const SizedBox(height: 24),
              const Text(
                'Restaurant Partner Portal',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Sign in to manage subscriptions, deliveries, customers and restaurant operations.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _signIn,
                  child: const Text('Continue with Google'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
class _RestaurantErrorScreen extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _RestaurantErrorScreen({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RestaurantAuthWrapper._bg,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline_rounded, color: Color(0xFFEF4444), size: 42),
                const SizedBox(height: 12),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: onRetry,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
