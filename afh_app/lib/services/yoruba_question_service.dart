import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:geolocator/geolocator.dart';
import '../models/yoruba_questions.dart';

class YorubaQuestionService {
  Future<Map<String, double>?> getCurrentLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) return null;
      
      final position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 10));
      return {'latitude': position.latitude, 'longitude': position.longitude};
    } catch (e) {
      if (kDebugMode) print('❌ Location error: $e');
      return null;
    }
  }

  Future<File?> exportSurveyToCSV({required int diseaseId, required String diseaseName, required List<YorubaAnswer> answers}) async {
    try {
      if (answers.isEmpty) throw Exception('Kò sí ìdáhun láti kó jọmọ̀ CSV');
      
      final location = await getCurrentLocation();
      final csvHeader = 'Disease ID,Disease Name,Question ID,Question Text,Answer Text,Timestamp,Latitude,Longitude\n';
      StringBuffer csvBuffer = StringBuffer(csvHeader);

      for (var answer in answers) {
        final escapedQuestion = _escapeCsvField(answer.questionText);
        final escapedAnswer = _escapeCsvField(answer.answerText);
        final latitude = location?['latitude']?.toStringAsFixed(6) ?? '';
        final longitude = location?['longitude']?.toStringAsFixed(6) ?? '';
        csvBuffer.write('$diseaseId,"$diseaseName","${answer.questionId}","$escapedQuestion","$escapedAnswer","${answer.timestamp.toIso8601String()}","$latitude","$longitude"\n');
      }

      Directory? directory;
      try {
        directory = await getApplicationDocumentsDirectory();
      } on MissingPluginException catch (e) {
        if (kDebugMode) print('❌ Path provider plugin missing: $e');
        throw Exception('Path provider kò sí. Jọ̀wọ́ jẹ́rìí pé ìwé ìkójọpọ̀ (package) tí o yé wà.');
      } on Exception catch (e) {
        if (kDebugMode) print('❌ Error getting directory: $e');
        throw Exception('Kò gbọ́ láti gba fáìlì síbì: $e');
      }

      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
      final filename = 'yoruba_survey_disease${diseaseId}_$timestamp.csv';
      final filePath = '${directory.path}/$filename';
      
      final file = File(filePath);
      await file.writeAsString(csvBuffer.toString());

      if (kDebugMode) {
        print('✅ CSV jáde: $filePath');
        print('📊 Àkóónú CSV:\n${csvBuffer.toString()}');
      }
      return file;

    } on MissingPluginException catch (e) {
      if (kDebugMode) print('❌ MissingPluginException: $e');
      return null;
    } catch (e) {
      if (kDebugMode) print('❌ CSV export error: $e');
      return null;
    }
  }

  String _escapeCsvField(String field) => field.replaceAll('"', '""');

  Future<List<File>> getExportedCSVFiles() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      return directory.listSync().whereType<File>().where((file) => file.path.endsWith('.csv')).toList();
    } catch (e) {
      if (kDebugMode) print('❌ Error getting CSV files: $e');
      return [];
    }
  }

  Future<bool> deleteCSVFile(File file) async { try { await file.delete(); return true; } catch (e) { return false; } }

  String getFileSizeString(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(2)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}