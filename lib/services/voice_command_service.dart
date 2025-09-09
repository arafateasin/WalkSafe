import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/sos_service.dart';
import '../services/voice_recording_service.dart';
import '../services/firestore_service.dart';

class VoiceCommandService {
  static final VoiceCommandService _instance = VoiceCommandService._internal();
  factory VoiceCommandService() => _instance;
  VoiceCommandService._internal();

  final SpeechToText _speechToText = SpeechToText();
  final SOSService _sosService = SOSService();
  final VoiceRecordingService _voiceRecordingService = VoiceRecordingService();
  final FirestoreService _firestoreService = FirestoreService();

  bool _isListening = false;
  bool _isInitialized = false;
  StreamController<String>? _commandController;
  Timer? _listeningTimeout;

  // Command patterns
  final Map<String, RegExp> _commandPatterns = {
    'sos': RegExp(
      r'\b(sos|emergency|help|danger|alert)\b',
      caseSensitive: false,
    ),
    'call': RegExp(r'\b(call|phone|contact)\b', caseSensitive: false),
    'location': RegExp(r'\b(location|share|where)\b', caseSensitive: false),
    'record': RegExp(r'\b(record|recording|voice)\b', caseSensitive: false),
    'stop': RegExp(r'\b(stop|cancel|end)\b', caseSensitive: false),
    'safewalk': RegExp(
      r'\b(hey|hi|okay)\s+(safewalk|safe walk)\b',
      caseSensitive: false,
    ),
  };

  bool get isListening => _isListening;
  bool get isInitialized => _isInitialized;
  Stream<String>? get commandStream => _commandController?.stream;

  // Initialize voice command service
  Future<bool> initialize() async {
    try {
      if (_isInitialized) return true;

      // Check/request microphone permission
      final permission = await Permission.microphone.status;
      if (permission != PermissionStatus.granted) {
        final requested = await Permission.microphone.request();
        if (requested != PermissionStatus.granted) {
          debugPrint('Microphone permission denied for voice commands');
          return false;
        }
      }

      // Initialize speech recognition
      _isInitialized = await _speechToText.initialize(
        onError: (error) => debugPrint('Speech recognition error: $error'),
        onStatus: (status) => debugPrint('Speech recognition status: $status'),
      );

      if (_isInitialized) {
        _commandController = StreamController<String>.broadcast();
        debugPrint('Voice command service initialized successfully');
      }

      return _isInitialized;
    } catch (e) {
      debugPrint('Error initializing voice command service: $e');
      return false;
    }
  }

  // Start continuous listening for wake word
  Future<bool> startWakeWordDetection() async {
    if (!_isInitialized) {
      final initialized = await initialize();
      if (!initialized) return false;
    }

    if (_isListening) return true;

    try {
      _isListening = true;

      // Start listening for wake word
      await _speechToText.listen(
        onResult: (result) => _processWakeWord(result.recognizedWords),
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
        localeId: 'en_US',
        listenMode: ListenMode.dictation,
      );

      // Set timeout to restart listening
      _listeningTimeout = Timer(const Duration(seconds: 25), () {
        if (_isListening) {
          _restartWakeWordDetection();
        }
      });

      debugPrint('Wake word detection started');
      return true;
    } catch (e) {
      debugPrint('Error starting wake word detection: $e');
      _isListening = false;
      return false;
    }
  }

  // Stop wake word detection
  Future<void> stopWakeWordDetection() async {
    try {
      _isListening = false;
      _listeningTimeout?.cancel();
      _listeningTimeout = null;

      if (_speechToText.isListening) {
        await _speechToText.stop();
      }

      debugPrint('Wake word detection stopped');
    } catch (e) {
      debugPrint('Error stopping wake word detection: $e');
    }
  }

  // Process wake word detection
  void _processWakeWord(String recognizedWords) {
    final lowerWords = recognizedWords.toLowerCase();
    debugPrint('Recognized: $recognizedWords');

    // Check for wake word
    if (_commandPatterns['safewalk']!.hasMatch(lowerWords)) {
      debugPrint('Wake word detected: $recognizedWords');
      _onWakeWordDetected(recognizedWords);
    }
  }

  // Handle wake word detection
  void _onWakeWordDetected(String fullText) async {
    try {
      // Stop current listening
      await _speechToText.stop();

      // Provide audio feedback (you could add a beep sound here)
      _commandController?.add('wake_word_detected');

      // Start command listening
      await _startCommandListening();
    } catch (e) {
      debugPrint('Error handling wake word: $e');
    }
  }

  // Start listening for actual commands after wake word
  Future<void> _startCommandListening() async {
    try {
      debugPrint('Listening for commands...');

      await _speechToText.listen(
        onResult: (result) => _processCommand(result.recognizedWords),
        listenFor: const Duration(seconds: 10),
        pauseFor: const Duration(seconds: 2),
        partialResults: false,
        localeId: 'en_US',
      );

      // Restart wake word detection after command listening
      Timer(const Duration(seconds: 12), () {
        if (_isListening) {
          _restartWakeWordDetection();
        }
      });
    } catch (e) {
      debugPrint('Error starting command listening: $e');
      _restartWakeWordDetection();
    }
  }

  // Process voice commands
  Future<void> _processCommand(String command) async {
    final lowerCommand = command.toLowerCase();
    debugPrint('Processing command: $command');

    try {
      // SOS Commands
      if (_commandPatterns['sos']!.hasMatch(lowerCommand)) {
        _commandController?.add('sos_triggered');
        await _handleSOSCommand();
        return;
      }

      // Record Commands
      if (_commandPatterns['record']!.hasMatch(lowerCommand)) {
        _commandController?.add('recording_started');
        await _handleRecordCommand();
        return;
      }

      // Location Commands
      if (_commandPatterns['location']!.hasMatch(lowerCommand)) {
        _commandController?.add('location_shared');
        await _handleLocationCommand();
        return;
      }

      // Stop Commands
      if (_commandPatterns['stop']!.hasMatch(lowerCommand)) {
        _commandController?.add('action_stopped');
        await _handleStopCommand();
        return;
      }

      // If no command matched
      _commandController?.add('command_not_recognized');
      debugPrint('Command not recognized: $command');
    } catch (e) {
      debugPrint('Error processing command: $e');
      _commandController?.add('command_error');
    }
  }

  // Handle SOS command
  Future<void> _handleSOSCommand() async {
    try {
      debugPrint('Executing SOS command via voice');

      // Start voice recording immediately
      await _voiceRecordingService.startPanicRecording();

      // Get current user
      final userId = _firestoreService.currentUserId;
      if (userId != null) {
        final user = await _firestoreService.getUserData(userId);
        if (user != null) {
          // Trigger SOS
          await _sosService.sendSOSAlert(user);
          _commandController?.add('sos_activated');
        } else {
          debugPrint('User data not found for SOS');
          _commandController?.add('sos_error');
        }
      } else {
        debugPrint('No user logged in for SOS');
        _commandController?.add('sos_error');
      }
    } catch (e) {
      debugPrint('Error handling SOS command: $e');
    }
  }

  // Handle record command
  Future<void> _handleRecordCommand() async {
    try {
      debugPrint('Executing record command via voice');

      if (_voiceRecordingService.isRecording) {
        await _voiceRecordingService.stopRecording();
        _commandController?.add('recording_stopped');
      } else {
        await _voiceRecordingService.startRecording(
          maxDuration: const Duration(minutes: 5),
        );
        _commandController?.add('recording_started');
      }
    } catch (e) {
      debugPrint('Error handling record command: $e');
    }
  }

  // Handle location command
  Future<void> _handleLocationCommand() async {
    try {
      debugPrint('Executing location share command via voice');
      // This would integrate with your location sharing service
      _commandController?.add('location_shared');
    } catch (e) {
      debugPrint('Error handling location command: $e');
    }
  }

  // Handle stop command
  Future<void> _handleStopCommand() async {
    try {
      debugPrint('Executing stop command via voice');

      // Stop any ongoing recording
      if (_voiceRecordingService.isRecording) {
        await _voiceRecordingService.stopRecording();
      }

      // Stop SOS if active
      // You would need to check if SOS is active and stop it

      _commandController?.add('actions_stopped');
    } catch (e) {
      debugPrint('Error handling stop command: $e');
    }
  }

  // Restart wake word detection
  Future<void> _restartWakeWordDetection() async {
    if (!_isListening) return;

    try {
      await _speechToText.stop();
      await Future.delayed(const Duration(milliseconds: 500));
      await startWakeWordDetection();
    } catch (e) {
      debugPrint('Error restarting wake word detection: $e');
    }
  }

  // Manual command processing (for testing or direct input)
  Future<void> processManualCommand(String command) async {
    await _processCommand(command);
  }

  // Test voice recognition
  Future<bool> testVoiceRecognition() async {
    try {
      if (!_isInitialized) {
        final initialized = await initialize();
        if (!initialized) return false;
      }

      // Simple test listening
      await _speechToText.listen(
        onResult: (result) {
          debugPrint('Test recognition result: ${result.recognizedWords}');
          _commandController?.add('test_result: ${result.recognizedWords}');
        },
        listenFor: const Duration(seconds: 5),
      );

      return true;
    } catch (e) {
      debugPrint('Error testing voice recognition: $e');
      return false;
    }
  }

  // Get available locales
  Future<List<LocaleName>> getAvailableLocales() async {
    try {
      return await _speechToText.locales();
    } catch (e) {
      debugPrint('Error getting locales: $e');
      return [];
    }
  }

  // Check if speech recognition is available
  Future<bool> isSpeechAvailable() async {
    try {
      return await _speechToText.initialize();
    } catch (e) {
      debugPrint('Speech recognition not available: $e');
      return false;
    }
  }

  // Dispose resources
  Future<void> dispose() async {
    try {
      await stopWakeWordDetection();
      await _commandController?.close();
      _commandController = null;
      _isInitialized = false;
      debugPrint('Voice command service disposed');
    } catch (e) {
      debugPrint('Error disposing voice command service: $e');
    }
  }
}
