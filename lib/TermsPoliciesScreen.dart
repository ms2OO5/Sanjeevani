// terms_policies_screen.dart
import 'package:flutter/material.dart';

class TermsPoliciesScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Terms & Policies")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Text(
          "Here will be all the terms and policies of the app.",
          style: TextStyle(fontSize: 16),
        ),
      ),
    );
  }
}
