
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:csv/csv.dart';

class FirebaseService {
  final _firestore = FirebaseFirestore.instance;
  final _storage = FirebaseStorage.instance;

  Future<void> saveReportToFirestore(Map<String, dynamic> report) async {
    await _firestore.collection('call_reports').add(report);
  }

  Future<void> appendReportToCsvAndUpload(Map<String, dynamic> report) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('\${dir.path}/call_reports.csv');
    bool exists = await file.exists();

    List<List<dynamic>> rows = [];

    if (exists) {
      final content = await file.readAsString();
      rows = CsvToListConverter().convert(content);
    } else {
      rows.add(['Phone Number', 'Reason', 'Time']);
    }

    rows.add([report['phoneNumber'], report['reason'], report['time']]);

    final csv = const ListToCsvConverter().convert(rows);
    await file.writeAsString(csv);

    await _storage.ref('call_reports/call_reports.csv').putFile(file);
  }
}
