import 'package:flutter/material.dart';

class NotificationsScreen extends StatelessWidget {
  final List<String> notifications = [
    "Emergency alert: Stay safe!",
    "Your profile was updated successfully.",
    "New safety tips are available.",
  ];

  NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Notifications"),
        centerTitle: true,
      ),
      body: notifications.isEmpty
          ? Center(
              child: Text(
                "No notifications yet",
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            )
          : ListView.separated(
              itemCount: notifications.length,
              separatorBuilder: (_, __) => Divider(),
              itemBuilder: (context, index) {
                return ListTile(
                  leading: Icon(Icons.notifications, color: Colors.deepPurple),
                  title: Text(notifications[index]),
                );
              },
            ),
    );
  }
}
