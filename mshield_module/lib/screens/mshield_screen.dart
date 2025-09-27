
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/call_handler_service.dart';

class MShieldScreen extends StatelessWidget {
  final CallHandlerService _callHandler = CallHandlerService();

  void _simulateCall(BuildContext context) async {
    String unknownNumber = "+91 9876543210";

    await _callHandler.showCallWarning(context, unknownNumber);
    await Future.delayed(const Duration(seconds: 2));
    await _callHandler.showReportDialog(context, unknownNumber);
  }

  @override
  Widget build(BuildContext context) {
    final userPhone = FirebaseAuth.instance.currentUser?.phoneNumber ?? "Unknown";

    return Scaffold(
      appBar: AppBar(title: const Text("MShield")),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text("MShield is Activated!", style: TextStyle(fontSize: 20)),
            const SizedBox(height: 20),
            Text("Your number: \$userPhone"),
            const Spacer(),
            ElevatedButton(
              onPressed: () => _simulateCall(context),
              child: const Text("📞 Simulate Unknown Call"),
            ),
          ],
        ),
      ),
    );
  }
}
