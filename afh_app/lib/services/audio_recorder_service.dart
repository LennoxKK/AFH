import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';

class AudioRecorderService {
  final AudioRecorder _audioRecord = AudioRecorder();

  Future<String?> startRecording() async {
    try {
      if (await _audioRecord.hasPermission()) {
        final directory = await getTemporaryDirectory();
        final path = '${directory.path}/recording.wav';
        
        await _audioRecord.start(
          const RecordConfig(),
          path: path,
        );
        
        return path;
      }
    } catch (e) {
      print('Recording error: $e');
    }
    return null;
  }

  Future<String?> stopRecording() async {
    return await _audioRecord.stop();
  }

  Future<List<double>> loadAudioFile(String filePath) async {
    final file = File(filePath);
    final bytes = await file.readAsBytes();
    
    List<double> audioData = [];
    for (int i = 44; i < bytes.length - 1; i += 2) {
      final value = (bytes[i + 1] << 8) | bytes[i];
      audioData.add(value / 32768.0);
    }
    
    return audioData;
  }

  void dispose() {
    _audioRecord.dispose();
  }
}