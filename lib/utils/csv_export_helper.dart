import 'dart:convert';
import 'dart:typed_data';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

Future<void> exportToCsv(
  BuildContext context, {
  required String fileName,
  required List<List<dynamic>> rows,
}) async {
  final csvString = Csv().encode(rows);
  final bytes = Uint8List.fromList(utf8.encode(csvString));
  await FilePicker.saveFile(
    dialogTitle: 'Save CSV',
    fileName: fileName,
    bytes: bytes,
    type: FileType.custom,
    allowedExtensions: ['csv'],
  );
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$fileName exported.')),
    );
  }
}
