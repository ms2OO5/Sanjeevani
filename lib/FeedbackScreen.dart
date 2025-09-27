// feedback_screen.dart
import 'package:flutter/material.dart';

class FeedbackScreen extends StatelessWidget {
  final TextEditingController controller = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Feedback")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text("Your Feedback", style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            TextField(
              controller: controller,
              maxLines: 5,
              decoration: InputDecoration(
                border: OutlineInputBorder(),
                hintText: "Type your feedback here...",
              ),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                // handle submission
              },
              child: Text("Submit"),
            )
          ],
        ),
      ),
    );
  }
}
