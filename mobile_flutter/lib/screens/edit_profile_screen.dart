import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile_flutter/providers/app_state.dart';
import 'package:mobile_flutter/main.dart';

class EditProfileScreen extends StatefulWidget {
  @override
  _EditProfileScreenState createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;

  @override
  void initState() {
    super.initState();
    final profile = Provider.of<AppState>(context, listen: false).profileData;
    _nameController = TextEditingController(text: profile?['fullName'] ?? '');
    _emailController = TextEditingController(text: profile?['email'] ?? '');
    _phoneController = TextEditingController(text: profile?['phoneNumber'] ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(title: Text('Edit Profile'), backgroundColor: appBackground, elevation: 0),
      body: ListView(
        padding: EdgeInsets.all(24),
        children: [
          Center(
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundColor: appPrimary.withOpacity(0.2),
                  child: Icon(Icons.person, size: 50, color: appPrimary),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: CircleAvatar(
                    backgroundColor: appPrimary,
                    radius: 18,
                    child: Icon(Icons.camera_alt, size: 18, color: appBackground),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 32),
          SizedBox(height: 32),
          _buildTextField('Full Name', 'Student Trader', _nameController),
          SizedBox(height: 16),
          _buildTextField('Email Address', 'student@example.com', _emailController),
          SizedBox(height: 16),
          _buildTextField('Phone Number', '+1 234 567 8900', _phoneController),
          SizedBox(height: 40),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: appPrimary,
              foregroundColor: appBackground,
              padding: EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              final success = await Provider.of<AppState>(context, listen: false).updateProfile(
                _nameController.text,
                _emailController.text,
                _phoneController.text,
              );
              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Profile updated successfully')));
                Navigator.pop(context);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to update profile')));
              }
            },
            child: Text('Save Changes', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(String label, String placeholder, TextEditingController controller) {
    return TextField(
      controller: controller,
      style: TextStyle(color: appText),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: appText.withOpacity(0.5)),
        hintText: placeholder,
        hintStyle: TextStyle(color: appText.withOpacity(0.3)),
        filled: true,
        fillColor: appSurface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }
}
