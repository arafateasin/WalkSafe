import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class HelplinesScreen extends StatelessWidget {
  const HelplinesScreen({super.key});

  // Function to open phone dialer
  Future<void> _callNumber(String number) async {
    final Uri url = Uri(scheme: 'tel', path: number);
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      throw 'Could not launch $url';
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> helplines = [
      {"name": "Police", "number": "999", "icon": Icons.local_police, "color": Colors.blue},
      {"name": "Ambulance", "number": "991", "icon": Icons.local_hospital, "color": Colors.red},
      {"name": "Fire Department", "number": "993", "icon": Icons.local_fire_department, "color": Colors.orange},
      {"name": "Women Helpline", "number": "15999", "icon": Icons.woman, "color": Colors.purple},
      {"name": "Child Helpline", "number": "1098", "icon": Icons.child_care, "color": Colors.green},
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text("Emergency Helplines"),
      ),
      body: ListView.builder(
        itemCount: helplines.length,
        itemBuilder: (context, index) {
          final helpline = helplines[index];
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: ListTile(
              leading: Icon(helpline["icon"], color: helpline["color"], size: 32),
              title: Text(helpline["name"], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
              subtitle: Text("Call ${helpline["number"]}"),
              onTap: () => _callNumber(helpline["number"]),
            ),
          );
        },
      ),
    );
  }
}
