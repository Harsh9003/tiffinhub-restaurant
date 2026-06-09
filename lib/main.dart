import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:tiffinhub_restaurant/restaurant/pages/restaurant_auth_wrapper.dart';

import 'firebase_options.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const TiffinHubRestaurantApp());
}

class TiffinHubRestaurantApp extends StatelessWidget {
  const TiffinHubRestaurantApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TiffinHub Restaurant',
      debugShowCheckedModeBanner: false,
      home: const RestaurantAuthWrapper(),
    );
  }
}