import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:safewalk/providers/theme_provider.dart';
import '../providers/user_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late TextEditingController nameController;
  late TextEditingController emailController;
  late TextEditingController phoneController;
  late TextEditingController addressController;

  bool notificationsEnabled = false;
  bool darkModeEnabled = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final user = Provider.of<UserProvider>(context, listen: false).user;

    nameController = TextEditingController(text: user?.name ?? "");
    emailController = TextEditingController(text: user?.email ?? "");
    phoneController = TextEditingController(text: user?.phone ?? "");
    addressController = TextEditingController(text: user?.address ?? "");
  }

  // Pick image from camera or gallery
  Future<void> _pickImage() async {
    showModalBottomSheet(
      context: context,
      builder: (_) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: Icon(Icons.camera_alt, color: Colors.deepPurple),
                title: Text("Take a photo"),
                onTap: () async {
                  final pickedFile = await ImagePicker().pickImage(
                    source: ImageSource.camera,
                  );
                  if (pickedFile != null) {
                    setState(() {});
                  }
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: Icon(Icons.photo_library, color: Colors.deepPurple),
                title: Text("Choose from gallery"),
                onTap: () async {
                  final pickedFile = await ImagePicker().pickImage(
                    source: ImageSource.gallery,
                  );
                  if (pickedFile != null) {
                    setState(() {});
                    Provider.of<UserProvider>(
                      context,
                      listen: false,
                    ).updateProfileImage(
                      File(pickedFile.path),
                    ); // 👈 save in provider
                  }
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);

    return Scaffold(
      appBar: AppBar(title: Text("Profile"), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Profile Picture
            Stack(
              alignment: Alignment.bottomRight,
              children: [
                CircleAvatar(
                  radius: 60,
                  backgroundColor: Colors.transparent,
                  backgroundImage: userProvider.user?.profileImagePath != null
                      ? (userProvider.user!.profileImagePath!.startsWith('http')
                            ? NetworkImage(userProvider.user!.profileImagePath!)
                            : FileImage(
                                    File(userProvider.user!.profileImagePath!),
                                  )
                                  as ImageProvider)
                      : AssetImage("pictures/avatar.jpg") as ImageProvider,
                ),
                GestureDetector(
                  onTap: _pickImage,
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: Colors.deepPurple,
                    child: Icon(Icons.edit, color: Colors.white, size: 18),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Personal Information Section
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "Personal Information",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 10),

            _buildTextField(
              Icons.person,
              "Full Name",
              nameController,
              editable: true,
            ),
            _buildTextField(
              Icons.email,
              "Email",
              emailController,
              editable: false,
            ),
            _buildTextField(
              Icons.phone,
              "Phone Number",
              phoneController,
              editable: true,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            ),
            _buildTextField(
              Icons.location_on,
              "City / Address",
              addressController,
              editable: true,
            ),

            const SizedBox(height: 20),

            // Settings Section
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "Settings & Preferences",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 10),

            SwitchListTile(
              title: Text("Notifications"),
              subtitle: Text("Emergency alerts and updates"),
              secondary: Icon(Icons.notifications, color: Colors.deepPurple),
              value: userProvider.user?.notificationsEnabled ?? true,
              onChanged: (value) {
                userProvider.updateNotificationsEnabled(value);
              },
            ),

            SwitchListTile(
              title: Text("Dark Mode"),
              subtitle: Text("Switch between light and dark theme"),
              secondary: Icon(Icons.nightlight_round, color: Colors.deepPurple),
              value: Provider.of<ThemeProvider>(context).isDarkMode,
              onChanged: (value) {
                Provider.of<ThemeProvider>(
                  context,
                  listen: false,
                ).toggleTheme(value);
              },
            ),

            const SizedBox(height: 30),

            // Save Changes Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSaving
                    ? null
                    : () async {
                        final phone = phoneController.text.trim();
                        if (phone.isEmpty ||
                            phone.length < 10 ||
                            phone.length > 15 ||
                            !RegExp(r'^\d+$').hasMatch(phone)) {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text("Invalid Phone Number"),
                              content: Text(
                                "Please enter a valid phone number (10-15 digits, numbers only).",
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: Text("OK"),
                                ),
                              ],
                            ),
                          );
                          return;
                        }

                        setState(() => _isSaving = true);

                        await userProvider.updateProfile(
                          name: nameController.text,
                          phone: phoneController.text,
                          address: addressController.text,
                        );

                        await Future.delayed(
                          Duration(seconds: 1),
                        ); // Simulate save delay

                        setState(() => _isSaving = false);

                        showDialog(
                          context: context,
                          builder: (context) {
                            return AlertDialog(
                              title: Row(
                                children: [
                                  Icon(
                                    Icons.check_circle,
                                    color: Colors.green,
                                    size: 32,
                                  ),
                                  SizedBox(width: 8),
                                  Text("Profile Saved"),
                                ],
                              ),
                              content: Text(
                                "Your profile has been updated successfully!",
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: Text("OK"),
                                ),
                              ],
                            );
                          },
                        );
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isSaving
                      ? Colors.deepPurple.shade200
                      : Colors.deepPurple,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 4,
                  shadowColor: Colors.deepPurpleAccent,
                ),
                icon: _isSaving
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Icon(Icons.save, color: Colors.white),
                label: Text(
                  _isSaving ? "Saving..." : "Save Profile",
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Log Out Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pushReplacementNamed(context, '/login');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: Icon(Icons.logout),
                label: Text("Log Out", style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Reusable text field
  Widget _buildTextField(
    IconData icon,
    String label,
    TextEditingController controller, {
    bool editable = true,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: controller,
        enabled: editable,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        decoration: InputDecoration(
          icon: Icon(icon, color: Colors.deepPurple),
          labelText: label,
          border: InputBorder.none,
        ),
      ),
    );
  }
}
