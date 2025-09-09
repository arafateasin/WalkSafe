import 'dart:io';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_sound/flutter_sound.dart';

class VoiceRecordingService {
  static final VoiceRecordingService _instance =
      VoiceRecordingService._internal();
  factory VoiceRecordingService() => _instance;
  VoiceRecordingService._internal();

  FlutterSoundRecorder? _recorder;
  Timer? _recordingTimer;
  bool _isRecording = false;
  String? _currentRecordingPath;
  bool _isInitialized = false;

  bool get isRecording => _isRecording;
  String? get currentRecordingPath => _currentRecordingPath;

  // Initialize the recorder
  Future<void> _initializeRecorder() async {
    if (!_isInitialized) {
      _recorder = FlutterSoundRecorder();
      await _recorder!.openRecorder();
      _isInitialized = true;
    }
  }

  // Request microphone permission
  Future<bool> requestPermission() async {
    try {
      final status = await Permission.microphone.request();
      return status == PermissionStatus.granted;
    } catch (e) {
      debugPrint('Error requesting microphone permission: $e');
      return false;
    }
  }

  // Check if microphone permission is granted
  Future<bool> hasPermission() async {
    try {
      final status = await Permission.microphone.status;
      return status == PermissionStatus.granted;
    } catch (e) {
      debugPrint('Error checking microphone permission: $e');
      return false;
    }
  }

  // Start panic recording (30 seconds max)
  Future<String?> startPanicRecording() async {
    try {
      // Check/request permission
      if (!await hasPermission()) {
        final granted = await requestPermission();
        if (!granted) {
          debugPrint('Microphone permission denied');
          return null;
        }
      }

      // Initialize recorder
      await _initializeRecorder();

      // Stop any existing recording
      if (_isRecording) {
        await stopRecording();
      }

      // Generate unique filename
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filename = 'panic_recording_$timestamp.aac';
      _currentRecordingPath = '${directory.path}/$filename';

      // Start recording
      await _recorder!.startRecorder(
        toFile: _currentRecordingPath!,
        codec: Codec.aacADTS,
      );
      _isRecording = true;

      // Set 30-second timer
      _recordingTimer = Timer(const Duration(seconds: 30), () {
        stopRecording();
      });

      debugPrint('Panic recording started: $_currentRecordingPath');
      return _currentRecordingPath;
    } catch (e) {
      debugPrint('Error starting panic recording: $e');
      _isRecording = false;
      return null;
    }
  }

  // Start regular recording with optional duration
  Future<String?> startRecording({Duration? maxDuration}) async {
    try {
      // Check/request permission
      if (!await hasPermission()) {
        final granted = await requestPermission();
        if (!granted) {
          debugPrint('Microphone permission denied');
          return null;
        }
      }

      // Initialize recorder
      await _initializeRecorder();

      // Stop any existing recording
      if (_isRecording) {
        await stopRecording();
      }

      // Generate unique filename
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filename = 'recording_$timestamp.aac';
      _currentRecordingPath = '${directory.path}/$filename';

      // Start recording
      await _recorder!.startRecorder(
        toFile: _currentRecordingPath!,
        codec: Codec.aacADTS,
      );
      _isRecording = true;

      // Set timer if maxDuration is provided
      if (maxDuration != null) {
        _recordingTimer = Timer(maxDuration, () {
          stopRecording();
        });
      }

      debugPrint('Recording started: $_currentRecordingPath');
      return _currentRecordingPath;
    } catch (e) {
      debugPrint('Error starting recording: $e');
      _isRecording = false;
      return null;
    }
  }

  // Stop recording
  Future<String?> stopRecording() async {
    try {
      if (!_isRecording || _recorder == null) {
        return _currentRecordingPath;
      }

      // Stop the recorder
      final path = await _recorder!.stopRecorder();
      _isRecording = false;

      // Cancel timer
      _recordingTimer?.cancel();
      _recordingTimer = null;

      debugPrint('Recording stopped: $path');
      return path ?? _currentRecordingPath;
    } catch (e) {
      debugPrint('Error stopping recording: $e');
      _isRecording = false;
      return _currentRecordingPath;
    }
  }

  // Pause recording
  Future<bool> pauseRecording() async {
    try {
      if (_isRecording && _recorder != null) {
        await _recorder!.pauseRecorder();
        debugPrint('Recording paused');
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error pausing recording: $e');
      return false;
    }
  }

  // Resume recording
  Future<bool> resumeRecording() async {
    try {
      if (_isRecording && _recorder != null) {
        await _recorder!.resumeRecorder();
        debugPrint('Recording resumed');
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error resuming recording: $e');
      return false;
    }
  }

  // Get recording duration
  Future<Duration?> getRecordingDuration() async {
    try {
      if (_currentRecordingPath != null &&
          File(_currentRecordingPath!).existsSync()) {
        // For Flutter Sound, we would need to implement duration calculation
        // This is a simplified version
        return const Duration(seconds: 30); // Placeholder
      }
      return null;
    } catch (e) {
      debugPrint('Error getting recording duration: $e');
      return null;
    }
  }

  // Delete recording file
  Future<bool> deleteRecording(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        debugPrint('Recording deleted: $filePath');
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error deleting recording: $e');
      return false;
    }
  }

  // Get all recordings
  Future<List<String>> getAllRecordings() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final recordings = <String>[];

      await for (final entity in directory.list()) {
        if (entity is File &&
            (entity.path.contains('recording_') ||
                entity.path.contains('panic_recording_')) &&
            entity.path.endsWith('.aac')) {
          recordings.add(entity.path);
        }
      }

      // Sort by creation time (newest first)
      recordings.sort((a, b) {
        final fileA = File(a);
        final fileB = File(b);
        return fileB.lastModifiedSync().compareTo(fileA.lastModifiedSync());
      });

      return recordings;
    } catch (e) {
      debugPrint('Error getting recordings: $e');
      return [];
    }
  }

  // Get recording file size
  Future<int> getRecordingSize(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        return await file.length();
      }
      return 0;
    } catch (e) {
      debugPrint('Error getting recording size: $e');
      return 0;
    }
  }

  // Check if file is a valid recording
  Future<bool> isValidRecording(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return false;

      final size = await file.length();
      return size > 0;
    } catch (e) {
      debugPrint('Error validating recording: $e');
      return false;
    }
  }

  // Clean up and dispose
  Future<void> dispose() async {
    try {
      // Stop any ongoing recording
      if (_isRecording) {
        await stopRecording();
      }

      // Cancel timer
      _recordingTimer?.cancel();
      _recordingTimer = null;

      // Close recorder
      if (_recorder != null && _isInitialized) {
        await _recorder!.closeRecorder();
        _recorder = null;
        _isInitialized = false;
      }

      debugPrint('VoiceRecordingService disposed');
    } catch (e) {
      debugPrint('Error disposing VoiceRecordingService: $e');
    }
  }
}
