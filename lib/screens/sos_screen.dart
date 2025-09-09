import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/user_provider.dart';
import '../services/sos_service.dart';
import '../services/location_service.dart';
import '../services/voice_recording_service.dart';
import '../models/user_model.dart';

class SOSScreen extends StatefulWidget {
  const SOSScreen({super.key});

  @override
  State<SOSScreen> createState() => _SOSScreenState();
}

class _SOSScreenState extends State<SOSScreen> with TickerProviderStateMixin {
  int countdown = 5;
  Timer? _timer;
  bool sosTriggered = false;
  bool isLoading = false;
  bool isLocationTracking = false;
  bool isVoiceRecording = false;
  String? errorMessage;
  String? currentLocation;

  final SOSService _sosService = SOSService();
  final LocationService _locationService = LocationService();
  final VoiceRecordingService _voiceRecordingService = VoiceRecordingService();

  late AnimationController _pulseController;
  late AnimationController _rotationController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _rotationAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _checkPermissionsAndStart();
  }

  void _initializeAnimations() {
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _rotationController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _rotationAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(_rotationController);

    _pulseController.repeat(reverse: true);
  }

  Future<void> _checkPermissionsAndStart() async {
    try {
      // Check location permission
      bool hasLocationPermission = await _locationService
          .isLocationServiceEnabled();
      if (!hasLocationPermission) {
        _showPermissionDialog();
        return;
      }

      // Check if user has emergency contacts
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      if (!userProvider.hasEmergencyContacts) {
        _showNoContactsDialog();
        return;
      }

      _startCountdown();
    } catch (e) {
      setState(() {
        errorMessage = 'Failed to initialize SOS: $e';
      });
    }
  }

  void _startCountdown() {
    HapticFeedback.heavyImpact(); // Vibrate when countdown starts

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (countdown > 1) {
        setState(() => countdown--);
        HapticFeedback.lightImpact(); // Light vibration each second
      } else {
        timer.cancel();
        _triggerSOS();
      }
    });
  }

  Future<void> _triggerSOS() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      HapticFeedback.heavyImpact();
      _rotationController.repeat();

      final userProvider = Provider.of<UserProvider>(context, listen: false);
      UserModel? user = userProvider.user;

      if (user == null) {
        throw Exception('User not found');
      }

      // Start voice recording for panic button
      setState(() {
        isVoiceRecording = true;
      });
      await _voiceRecordingService.startPanicRecording();

      // Auto-stop voice recording after 30 seconds
      Timer(const Duration(seconds: 30), () {
        if (mounted) {
          setState(() {
            isVoiceRecording = false;
          });
        }
      });

      bool success = await _sosService.sendSOSAlert(user);

      if (success) {
        setState(() {
          sosTriggered = true;
          isLoading = false;
          isLocationTracking = _sosService.isSOSActive;
        });

        // Start monitoring location tracking status
        _monitorLocationTracking();

        _showSOSSuccessDialog();
      } else {
        throw Exception('Failed to send SOS alert');
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage = 'Failed to send SOS: $e';
      });

      _showErrorDialog(e.toString());
    }
  }

  // Monitor location tracking status
  void _monitorLocationTracking() {
    Timer.periodic(const Duration(seconds: 5), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        isLocationTracking = _sosService.isSOSActive;
      });

      if (!_sosService.isSOSActive) {
        timer.cancel();
      }
    });
  }

  // Stop SOS tracking
  Future<void> _stopSOS() async {
    try {
      await _sosService.stopSOS();
      await _voiceRecordingService.stopRecording();
      setState(() {
        isLocationTracking = false;
        sosTriggered = false;
        isVoiceRecording = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('SOS tracking stopped'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to stop SOS: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showPermissionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Location Permission Required'),
        content: const Text(
          'SOS feature requires location access to send your location to emergency contacts. Please enable location services.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _locationService.openLocationSettings();
              Navigator.of(context).pop();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  void _showNoContactsDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('No Emergency Contacts'),
        content: const Text(
          'You need to add emergency contacts before using SOS. Please add contacts in your profile.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
              Navigator.of(context).pushNamed('/profile');
            },
            child: const Text('Add Contacts'),
          ),
        ],
      ),
    );
  }

  void _showSOSSuccessDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('🚨 SOS Sent Successfully'),
        content: const Text(
          'Emergency alerts have been sent to your contacts with your current location.',
        ),
        actions: [
          TextButton(
            onPressed: () async {
              bool cancelled = await _sosService.cancelLastSOS();
              Navigator.of(context).pop();
              if (cancelled) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Cancellation message sent to contacts'),
                    backgroundColor: Colors.orange,
                  ),
                );
              }
            },
            child: const Text('Send Cancel Message'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String error) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('SOS Failed'),
        content: Text('Failed to send SOS alert:\n\n$error'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              setState(() {
                countdown = 5;
                sosTriggered = false;
                errorMessage = null;
              });
              _checkPermissionsAndStart();
            },
            child: const Text('Retry'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _voiceRecordingService.dispose();
    _pulseController.dispose();
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);

    return Scaffold(
      backgroundColor: sosTriggered ? Colors.red.shade50 : null,
      appBar: AppBar(
        title: const Text("Emergency SOS"),
        backgroundColor: sosTriggered ? Colors.red : null,
        foregroundColor: sosTriggered ? Colors.white : null,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.red.shade100,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.error, color: Colors.red, size: 40),
                        const SizedBox(height: 10),
                        Text(
                          errorMessage!,
                          style: const TextStyle(color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                if (sosTriggered)
                  ..._buildSOSTriggeredWidget()
                else if (isLoading)
                  ..._buildLoadingWidget()
                else
                  ..._buildCountdownWidget(),

                const SizedBox(height: 40),

                // Emergency contacts info
                if (userProvider.hasEmergencyContacts) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Emergency Contacts',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...userProvider.emergencyContacts
                            .take(3)
                            .map(
                              (contact) => Text(
                                '${contact.name}: ${contact.phone}',
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                        if (userProvider.emergencyContacts.length > 3)
                          Text(
                            '+${userProvider.emergencyContacts.length - 3} more contacts',
                            style: const TextStyle(
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildSOSTriggeredWidget() {
    return [
      AnimatedBuilder(
        animation: _rotationAnimation,
        builder: (context, child) {
          return Transform.rotate(
            angle: _rotationAnimation.value * 2 * 3.14159,
            child: const Icon(Icons.warning, color: Colors.red, size: 100),
          );
        },
      ),
      const SizedBox(height: 20),
      const Text(
        "🚨 SOS Alert Sent!",
        style: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: Colors.red,
        ),
      ),
      const SizedBox(height: 10),

      // Location tracking status
      Container(
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isLocationTracking
              ? Colors.blue.shade50
              : Colors.orange.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isLocationTracking ? Colors.blue : Colors.orange,
          ),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isLocationTracking ? Icons.location_on : Icons.location_off,
                  color: isLocationTracking ? Colors.blue : Colors.orange,
                  size: 30,
                ),
                const SizedBox(width: 10),
                Text(
                  isLocationTracking
                      ? '📍 Live Location Tracking Active'
                      : '⚠️ Location Tracking Stopped',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: isLocationTracking ? Colors.blue : Colors.orange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              isLocationTracking
                  ? 'Your location is being shared with emergency contacts in real-time'
                  : 'Location sharing has ended',
              style: const TextStyle(fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),

      // Voice recording status
      if (isVoiceRecording)
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: Colors.red.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.red),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.mic, color: Colors.red, size: 30),
                  const SizedBox(width: 10),
                  Text(
                    '🎙️ Panic Recording Active',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.red,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Recording emergency audio for 30 seconds...',
                style: const TextStyle(fontSize: 14),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),

      const Text(
        "Emergency alerts have been sent to your contacts with your current location.",
        style: TextStyle(fontSize: 16),
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 30),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          if (isLocationTracking)
            ElevatedButton.icon(
              onPressed: _stopSOS,
              icon: const Icon(Icons.stop),
              label: const Text("Stop SOS"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
            ),
          ElevatedButton.icon(
            onPressed: () async {
              bool success = await _sosService.callPrimaryContact();
              if (!success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Failed to make call'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            icon: const Icon(Icons.phone),
            label: const Text("Call Contact"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Back to Home"),
          ),
        ],
      ),
    ];
  }

  List<Widget> _buildLoadingWidget() {
    return [
      const CircularProgressIndicator(
        valueColor: AlwaysStoppedAnimation<Color>(Colors.red),
        strokeWidth: 6,
      ),
      const SizedBox(height: 20),
      const Text(
        "Sending SOS Alert...",
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 10),
      const Text(
        "Getting your location and notifying contacts",
        style: TextStyle(fontSize: 16),
        textAlign: TextAlign.center,
      ),
    ];
  }

  List<Widget> _buildCountdownWidget() {
    return [
      const Text(
        "Emergency SOS will be sent in:",
        style: TextStyle(fontSize: 20),
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 20),
      AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _pulseAnimation.value,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.red,
                boxShadow: [
                  BoxShadow(
                    color: Colors.red.withValues(alpha: 0.3),
                    blurRadius: 20,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  "$countdown",
                  style: const TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          );
        },
      ),
      const SizedBox(height: 30),
      ElevatedButton.icon(
        onPressed: () async {
          _timer?.cancel();
          await _voiceRecordingService.stopRecording();
          setState(() {
            isVoiceRecording = false;
          });
          Navigator.pop(context);
        },
        icon: const Icon(Icons.cancel),
        label: const Text("Cancel SOS"),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.grey.shade600,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
    ];
  }
}
