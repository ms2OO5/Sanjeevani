// security_screen.dart
import 'package:flutter/material.dart';

class SecurityScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Security Settings")),
      body: ListView(
        padding: EdgeInsets.all(16),
        children: [
          ListTile(title: Text("Change Password"), leading: Icon(Icons.lock)),
          ListTile(title: Text("2FA Authentication"), leading: Icon(Icons.shield)),
        ],
      ),
    );
  }
}
