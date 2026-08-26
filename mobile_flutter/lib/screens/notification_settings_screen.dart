import 'package:flutter/material.dart';
import 'package:mobile_flutter/main.dart';

class NotificationSettingsScreen extends StatefulWidget {
  @override
  _NotificationSettingsScreenState createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  bool _pushNotifications = true;
  bool _emailUpdates = false;
  bool _newCourseAlerts = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(title: Text('Notification Settings'), backgroundColor: appBackground, elevation: 0),
      body: ListView(
        padding: EdgeInsets.all(24),
        children: [
          _buildToggle('Push Notifications', 'Receive alerts on your device', _pushNotifications, (v) => setState(() => _pushNotifications = v)),
          Divider(color: Colors.grey[300]),
          _buildToggle('Email Updates', 'Weekly newsletters and tips', _emailUpdates, (v) => setState(() => _emailUpdates = v)),
          Divider(color: Colors.grey[300]),
          _buildToggle('New Course Alerts', 'Get notified when new content drops', _newCourseAlerts, (v) => setState(() => _newCourseAlerts = v)),
        ],
      ),
    );
  }

  Widget _buildToggle(String title, String sub, bool val, Function(bool) onChanged) {
    return SwitchListTile(
      title: Text(title, style: TextStyle(color: appText)),
      subtitle: Text(sub, style: TextStyle(color: appText.withOpacity(0.6))),
      value: val,
      activeColor: appPrimary,
      onChanged: onChanged,
    );
  }
}
