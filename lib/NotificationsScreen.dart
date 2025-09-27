// notifications_screen.dart
import 'package:flutter/material.dart';

class NotificationsScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Notifications")),
      body: Column(
        children: [
          SwitchListTile(
            title: Text("App Notifications"),
            value: true,
            onChanged: (_) {},
          ),
          SwitchListTile(
            title: Text("Promotional Messages"),
            value: false,
            onChanged: (_) {},
          ),
        ],
      ),
    );
  }
}
