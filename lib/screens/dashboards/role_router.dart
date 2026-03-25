import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'client_dashboard.dart';
import 'provider_dashboard.dart';
import 'admin_dashboard.dart';
import '../auth/national_id_verification_screen.dart';

class RoleRouter extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('No authenticated user found.')),
      );
    }

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection("users").doc(user.uid).get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading user data...'),
                ],
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Error loading data: \n${snapshot.error}',
                  style: const TextStyle(color: Colors.red, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, color: Colors.orange, size: 64),
                    const SizedBox(height: 16),
                    Text(
                      'User document not found in Firestore for UID:\n${user.uid}',
                      style: const TextStyle(fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => FirebaseAuth.instance.signOut(),
                      child: const Text('Sign Out'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        try {
          final data = snapshot.data!.data() as Map<String, dynamic>?;
          final role = data?['role'];
          final isVerified = data?['isVerified'] ?? false;

          if (role == "client") {
            return ClientDashboard();
          }

          if (role == "provider") {
            if (!isVerified) {
              return const NationalIdVerificationScreen();
            }
            return ProviderDashboard();
          }

          if (role == "admin") {
            return AdminDashboard();
          }

          return Scaffold(
             body: Center(
               child: Column(
                 mainAxisAlignment: MainAxisAlignment.center,
                 children: [
                   Text('Unknown or missing role: $role'),
                   const SizedBox(height: 16),
                   ElevatedButton(
                     onPressed: () => FirebaseAuth.instance.signOut(),
                     child: const Text('Sign Out'),
                   ),
                 ],
               ),
             ),
          );

        } catch (e) {
          return Scaffold(
            body: Center(
              child: Text('Data parsing error: $e'),
            ),
          );
        }
      },
    );
  }
}