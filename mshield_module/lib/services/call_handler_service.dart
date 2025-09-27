
import 'package:flutter/material.dart';
import 'firebase_service.dart';

class CallHandlerService {
  final FirebaseService _firebaseService = FirebaseService();

  Future<void> showCallWarning(BuildContext context, String phoneNumber) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('⚠️ Warning'),
        content: Text('This call from \$phoneNumber might be a scam. Please be careful.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
        ],
      ),
    );
  }

  Future<void> showReportDialog(BuildContext context, String phoneNumber) async {
    String? selectedReason;

    await showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Report this Caller?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile<String>(
                value: 'Scam Call',
                groupValue: selectedReason,
                onChanged: (val) => setState(() => selectedReason = val),
                title: const Text('Scam Call'),
              ),
              RadioListTile<String>(
                value: 'Misbehavior',
                groupValue: selectedReason,
                onChanged: (val) => setState(() => selectedReason = val),
                title: const Text('Misbehavior'),
              ),
              RadioListTile<String>(
                value: 'Robocall',
                groupValue: selectedReason,
                onChanged: (val) => setState(() => selectedReason = val),
                title: const Text('Computer/Robocall'),
              ),
              RadioListTile<String>(
                value: 'Promotional Call',
                groupValue: selectedReason,
                onChanged: (val) => setState(() => selectedReason = val),
                title: const Text('Promotional Call'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (selectedReason != null) {
                  final report = {
                    'phoneNumber': phoneNumber,
                    'reason': selectedReason,
                    'time': DateTime.now().toString(),
                  };
                  await _firebaseService.saveReportToFirestore(report);
                  await _firebaseService.appendReportToCsvAndUpload(report);
                }
                Navigator.pop(context);
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }
}
