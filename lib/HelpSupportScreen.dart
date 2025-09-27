// help_support_screen.dart
import 'package:flutter/material.dart';

class HelpSupportScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Help & Support")),
      body: ListView(
        children: [
          ListTile(title: Text("FAQs"), leading: Icon(Icons.question_answer)),
          ListTile(title: Text("Contact Us"), leading: Icon(Icons.support_agent)),
        ],
      ),
    );
  }
}
