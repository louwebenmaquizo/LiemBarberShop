import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../auth/login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Color constants
  static const Color blueColor = Color(0xFF5BBCFF); // #5BBCFF (full opacity)
  static const Color blackColor = Colors.black87;

  void _handleLogout() {
    // Show confirmation dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Log Out',
          style: GoogleFonts.manrope(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Are you sure you want to log out?',
          style: GoogleFonts.manrope(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: GoogleFonts.manrope(),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              // Navigate to login screen and clear navigation stack
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
                (route) => false, // Remove all previous routes
              );
            },
            child: Text(
              'Log Out',
              style: GoogleFonts.manrope(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Settings Title
          Text(
            'Settings',
            style: GoogleFonts.manrope(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 24),

          // Settings Items
          _buildSettingsItem(
            icon: Icons.palette,
            title: 'Appearance',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Appearance settings coming soon',
                    style: GoogleFonts.manrope(),
                  ),
                  backgroundColor: blueColor,
                ),
              );
            },
          ),
          const SizedBox(height: 16),

          _buildSettingsItem(
            icon: Icons.person,
            title: 'Account Details',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Account details coming soon',
                    style: GoogleFonts.manrope(),
                  ),
                  backgroundColor: blueColor,
                ),
              );
            },
          ),
          const SizedBox(height: 16),

          _buildSettingsItem(
            icon: Icons.help_outline,
            title: 'Help Center',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Help center coming soon',
                    style: GoogleFonts.manrope(),
                  ),
                  backgroundColor: blueColor,
                ),
              );
            },
          ),
          const SizedBox(height: 16),

          _buildSettingsItem(
            icon: Icons.privacy_tip_outlined,
            title: 'Terms and Privacy Policy',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Terms and Privacy Policy coming soon',
                    style: GoogleFonts.manrope(),
                  ),
                  backgroundColor: blueColor,
                ),
              );
            },
          ),
          const SizedBox(height: 16),

          _buildSettingsItem(
            icon: Icons.logout,
            title: 'Log out',
            onTap: _handleLogout,
            isLogout: true,
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isLogout = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[200]!),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Icon in circle
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: blueColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: blackColor,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            // Title
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.manrope(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: isLogout ? Colors.red : Colors.black87,
                ),
              ),
            ),
            // Arrow icon
            Icon(
              Icons.chevron_right,
              color: Colors.grey[600],
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}

