import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart'; // Import the lottie package

class NoInternetScreen extends StatelessWidget {
  final VoidCallback onRetry;

  const NoInternetScreen({super.key, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Lottie animation
            Lottie.asset(
              'assets/no_internet.json',
              width: 250,
              height: 250,
              fit: BoxFit.cover,
            ),
            const SizedBox(height: 20), // Space between animation and text
            const Text(
              "Please Check Your Internet Connection",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.normal),
            ),
            const SizedBox(height: 20), // Space between text and retry button
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                )
              ),// Retry connection when button is pressed
              child:  Text(
                "Retry",
                style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white,
                fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
