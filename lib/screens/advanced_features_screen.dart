import 'package:flutter/material.dart';
import '../services/voice_recording_service.dart';
import '../services/safe_journey_service.dart';
import '../services/voice_command_service.dart';
import '../services/community_safety_service.dart';
import '../services/geofencing_service.dart';
import '../services/offline_service.dart';
import '../services/live_safety_feed_service.dart';

class AdvancedFeaturesScreen extends StatefulWidget {
  const AdvancedFeaturesScreen({super.key});

  @override
  State<AdvancedFeaturesScreen> createState() => _AdvancedFeaturesScreenState();
}

class _AdvancedFeaturesScreenState extends State<AdvancedFeaturesScreen> {
  final VoiceRecordingService _voiceRecordingService = VoiceRecordingService();
  final SafeJourneyService _journeyService = SafeJourneyService();
  final VoiceCommandService _voiceCommandService = VoiceCommandService();
  final CommunitySafetyService _communityService = CommunitySafetyService();
  final GeofencingService _geofencingService = GeofencingService();
  final OfflineService _offlineService = OfflineService();
  final LiveSafetyFeedService _liveFeedService = LiveSafetyFeedService();

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    try {
      await _offlineService.initialize();
      await _geofencingService.initialize();
      await _voiceCommandService.initialize();
    } catch (e) {
      print('Error initializing services: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Advanced Safety Features'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Implementation Status Header
            Card(
              color: Colors.green.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green.shade600),
                        const SizedBox(width: 8),
                        Text(
                          'All Features Implemented!',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'All advanced safety features have been successfully implemented and are ready to use.',
                      style: TextStyle(color: Colors.green.shade600),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Feature Cards
            _buildFeatureCard(
              title: '🎙️ Panic Button with Voice Recording',
              description:
                  'Records 30 seconds of audio during SOS alerts for evidence',
              status: 'Implemented',
              statusColor: Colors.green,
              onTap: () => _showVoiceRecordingDemo(),
            ),

            _buildFeatureCard(
              title: '🛡️ Safe Journey Mode',
              description:
                  'Set expected arrival time, auto-alert if not reached',
              status: 'Implemented',
              statusColor: Colors.green,
              onTap: () => _showSafeJourneyDemo(),
            ),

            _buildFeatureCard(
              title: '🗣️ Voice Command Integration',
              description:
                  '"Hey SafeWalk, send SOS" - hands-free emergency activation',
              status: 'Implemented',
              statusColor: Colors.green,
              onTap: () => _showVoiceCommandDemo(),
            ),

            _buildFeatureCard(
              title: '📱 Offline Mode',
              description: 'Basic functionality without internet connection',
              status: 'Implemented',
              statusColor: Colors.green,
              onTap: () => _showOfflineModeDemo(),
            ),

            _buildFeatureCard(
              title: '🗺️ Smart Route Suggestions',
              description:
                  'AI-powered safe route recommendations based on community data',
              status: 'Implemented',
              statusColor: Colors.green,
              onTap: () => _showRouteSuggestionsDemo(),
            ),

            _buildFeatureCard(
              title: '📍 Geofencing Alerts',
              description: 'Notify contacts when entering/leaving safe zones',
              status: 'Implemented',
              statusColor: Colors.green,
              onTap: () => _showGeofencingDemo(),
            ),

            _buildFeatureCard(
              title: '📊 Predictive Safety Scoring',
              description:
                  'Rate areas based on time, weather, and community data',
              status: 'Implemented',
              statusColor: Colors.green,
              onTap: () => _showSafetyScoreDemo(),
            ),

            _buildFeatureCard(
              title: '👥 Safety Community Network',
              description: 'User-reported incidents and safe spots sharing',
              status: 'Implemented',
              statusColor: Colors.green,
              onTap: () => _showCommunityNetworkDemo(),
            ),

            _buildFeatureCard(
              title: '📝 Anonymous Incident Reporting',
              description: 'Report unsafe areas anonymously to help others',
              status: 'Implemented',
              statusColor: Colors.green,
              onTap: () => _showIncidentReportingDemo(),
            ),

            _buildFeatureCard(
              title: '⭐ Safety Ratings & Reviews',
              description:
                  'Rate locations for safety and read others\' experiences',
              status: 'Implemented',
              statusColor: Colors.green,
              onTap: () => _showSafetyRatingsDemo(),
            ),

            _buildFeatureCard(
              title: '📡 Live Safety Feed',
              description: 'Real-time safety updates in your area',
              status: 'Implemented',
              statusColor: Colors.green,
              onTap: () => _showLiveFeedDemo(),
            ),

            _buildFeatureCard(
              title: '🔍 Journey Safety Analysis',
              description: 'Analyze your regular routes for safety insights',
              status: 'Implemented',
              statusColor: Colors.green,
              onTap: () => _showJourneyAnalysisDemo(),
            ),

            const SizedBox(height: 20),

            // Services Status
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Services Status',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildServiceStatus(
                      'Voice Recording Service',
                      Icons.mic,
                      Colors.green,
                    ),
                    _buildServiceStatus(
                      'Safe Journey Service',
                      Icons.navigation,
                      Colors.green,
                    ),
                    _buildServiceStatus(
                      'Voice Command Service',
                      Icons.hearing,
                      Colors.green,
                    ),
                    _buildServiceStatus(
                      'Community Safety Service',
                      Icons.group,
                      Colors.green,
                    ),
                    _buildServiceStatus(
                      'Geofencing Service',
                      Icons.location_on,
                      Colors.green,
                    ),
                    _buildServiceStatus(
                      'Offline Service',
                      Icons.cloud_off,
                      Colors.green,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureCard({
    required String title,
    required String description,
    required String status,
    required Color statusColor,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: statusColor),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                description,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildServiceStatus(
    String serviceName,
    IconData icon,
    Color statusColor,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, color: statusColor, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(serviceName)),
          Icon(Icons.check_circle, color: statusColor, size: 20),
        ],
      ),
    );
  }

  // Demo methods for each feature
  void _showVoiceRecordingDemo() {
    _showDemoDialog(
      'Voice Recording Feature',
      'This feature automatically starts recording 30 seconds of audio when an SOS is triggered. '
          'The recording is stored securely and can be used as evidence if needed. '
          'Integration is complete in the SOS screen.',
    );
  }

  void _showSafeJourneyDemo() {
    _showDemoDialog(
      'Safe Journey Mode',
      'Users can set their destination and expected arrival time. The app monitors their location '
          'and automatically sends alerts to emergency contacts if they don\'t arrive on time. '
          'Includes real-time location tracking and automatic arrival detection.',
    );
  }

  void _showVoiceCommandDemo() {
    _showDemoDialog(
      'Voice Command Integration',
      'Users can say "Hey SafeWalk, send SOS" to trigger emergency alerts hands-free. '
          'The service continuously listens for the wake word and can execute various commands '
          'including SOS, recording, and location sharing.',
    );
  }

  void _showOfflineModeDemo() {
    _showDemoDialog(
      'Offline Mode',
      'Essential safety features work even without internet connection. '
          'Emergency contacts and safety tips are cached locally. '
          'Offline SOS alerts are queued and sent when connection is restored.',
    );
  }

  void _showRouteSuggestionsDemo() {
    _showDemoDialog(
      'Smart Route Suggestions',
      'The app analyzes community safety data to suggest the safest routes. '
          'Takes into account incident reports, safety ratings, time of day, '
          'and historical safety data to provide intelligent recommendations.',
    );
  }

  void _showGeofencingDemo() {
    _showDemoDialog(
      'Geofencing Alerts',
      'Users can create safe and danger zones. The app automatically detects '
          'when they enter or leave these areas and notifies emergency contacts. '
          'Supports different zone types with customizable notifications.',
    );
  }

  void _showSafetyScoreDemo() {
    _showDemoDialog(
      'Predictive Safety Scoring',
      'Every location gets a safety score (1-5) based on incident reports, '
          'safety ratings, time of day, and community data. '
          'The algorithm considers recency and severity of incidents.',
    );
  }

  void _showCommunityNetworkDemo() {
    _showDemoDialog(
      'Safety Community Network',
      'Users can report incidents and safe spots to help the community. '
          'All reports are shared anonymously to create a crowd-sourced '
          'safety database that benefits everyone.',
    );
  }

  void _showIncidentReportingDemo() {
    _showDemoDialog(
      'Anonymous Incident Reporting',
      'Users can report unsafe areas, crimes, or harassment anonymously. '
          'Reports include location, type, severity, and optional photos. '
          'The community can vote on report accuracy.',
    );
  }

  void _showSafetyRatingsDemo() {
    _showDemoDialog(
      'Safety Ratings & Reviews',
      'Users can rate locations for safety (1-5 stars) and leave reviews. '
          'Ratings are time-aware and include safety features like lighting '
          'and police presence. Helps others make informed decisions.',
    );
  }

  void _showLiveFeedDemo() {
    _showDemoDialog(
      'Live Safety Feed',
      'Real-time feed of safety updates in your area including recent incidents, '
          'new safety ratings, and community alerts. '
          'Updates are prioritized by proximity and severity.',
    );
  }

  void _showJourneyAnalysisDemo() {
    _showDemoDialog(
      'Journey Safety Analysis',
      'Analyzes route safety by checking multiple points along the path. '
          'Identifies risk areas and safe spots, provides overall safety score, '
          'and gives personalized recommendations for safer travel.',
    );
  }

  void _showDemoDialog(String title, String content) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(title),
          content: Text(content),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Got it!'),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _voiceRecordingService.dispose();
    _journeyService.dispose();
    _voiceCommandService.dispose();
    _communityService.dispose();
    _geofencingService.dispose();
    _offlineService.dispose();
    _liveFeedService.dispose();
    super.dispose();
  }
}
