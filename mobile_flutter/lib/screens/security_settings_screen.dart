import 'package:flutter/material.dart';
import 'package:mobile_flutter/main.dart';

class SecuritySettingsScreen extends StatefulWidget {
  @override
  _SecuritySettingsScreenState createState() => _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState extends State<SecuritySettingsScreen> {
  bool _twoFactor = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(title: Text('Security Settings'), backgroundColor: appBackground, elevation: 0),
      body: ListView(
        padding: EdgeInsets.all(24),
        children: [
          SwitchListTile(
            title: Text('Two-Factor Authentication', style: TextStyle(color: Colors.white)),
            subtitle: Text('Secure your account with SMS codes', style: TextStyle(color: Colors.white54)),
            value: _twoFactor,
            activeColor: appPrimary,
            onChanged: (val) {
              setState(() => _twoFactor = val);
            },
          ),
          Divider(color: Colors.white24),
          ListTile(
            title: Text('Change Password', style: TextStyle(color: Colors.white)),
            trailing: Icon(Icons.chevron_right, color: Colors.white38),
            onTap: () {},
          ),
          Divider(color: Colors.white24),
          SizedBox(height: 24),
          Text('Active Devices', style: TextStyle(color: appPrimary, fontWeight: FontWeight.bold, fontSize: 16)),
          SizedBox(height: 16),
          _buildDeviceItem('iPhone 13 Pro', 'Current Device', true),
          _buildDeviceItem('MacBook Pro', 'Last active 2 days ago', false),
        ],
      ),
    );
  }

  Widget _buildDeviceItem(String name, String status, bool isCurrent) {
    return ListTile(
      leading: Icon(Icons.phone_iphone, color: isCurrent ? appPrimary : Colors.white54),
      title: Text(name, style: TextStyle(color: Colors.white)),
      subtitle: Text(status, style: TextStyle(color: isCurrent ? appPrimary : Colors.white54)),
      trailing: isCurrent ? null : TextButton(
        child: Text('Revoke', style: TextStyle(color: Colors.redAccent)),
        onPressed: () {},
      ),
    );
  }
}
