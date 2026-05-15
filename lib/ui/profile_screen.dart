import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/db_service.dart';
import '../services/storage_service.dart';
import '../providers/theme_provider.dart';
import '../utils/theme.dart';
import 'login_screen.dart';
import 'history_screen.dart';
import 'recently_deleted_screen.dart';
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();
  final DbService _dbService = DbService();
  final StorageService _storageService = StorageService();
  final ImagePicker _imagePicker = ImagePicker();
  int _scanCount = 0;
  bool _isLoading = true;
  bool _isPhotoUploading = false;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final count = await _dbService.getScanCount(user.uid);
      if (mounted) {
        setState(() {
          _scanCount = count;
          _isLoading = false;
        });
      }
    } else if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _pickAndUploadProfilePicture() async {
    if (_isPhotoUploading) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showSnackBar('Please sign in to update your profile picture.');
      return;
    }

    // Ask user for source
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Theme.of(context).brightness == Brightness.dark 
          ? LenzoTheme.darkCard 
          : LenzoTheme.lightCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt, color: LenzoTheme.primaryCyan),
              title: const Text('Take a photo'),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: LenzoTheme.secondaryPurple),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    try {
      final pickedImage = await _imagePicker.pickImage(
        source: source,
        imageQuality: 90,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (pickedImage == null) return;

      if (!mounted) return;
      setState(() => _isPhotoUploading = true);

      final imageBytes = await pickedImage.readAsBytes();
      final photoUrl = await _storageService.compressAndUploadProfileImage(
        imageBytes: imageBytes,
        userId: user.uid,
      );

      await user.updatePhotoURL(photoUrl);
      await user.reload();
      await _dbService.updateUserPhotoUrl(userId: user.uid, photoUrl: photoUrl);

      if (!mounted) return;
      setState(() => _isPhotoUploading = false);
      _showSnackBar('Profile picture updated.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPhotoUploading = false);
      _showSnackBar(e.toString());
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _handleSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? LenzoTheme.darkCard : LenzoTheme.lightCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LenzoTheme.radiusLg),
          ),
          title: Text(
            'Sign Out',
            style: LenzoTheme.headingSmall.copyWith(
              color: isDark
                  ? LenzoTheme.darkTextPrimary
                  : LenzoTheme.lightTextPrimary,
            ),
          ),
          content: Text(
            'Are you sure you want to sign out?',
            style: LenzoTheme.bodyMedium.copyWith(
              color: isDark
                  ? LenzoTheme.darkTextSecondary
                  : LenzoTheme.lightTextSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Cancel',
                style: LenzoTheme.labelMedium.copyWith(
                  color: isDark
                      ? LenzoTheme.darkTextSecondary
                      : LenzoTheme.lightTextSecondary,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(LenzoTheme.radiusMd),
                ),
              ),
              child: const Text('Sign Out'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _authService.signOut();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = FirebaseAuth.instance.currentUser;
    final themeProvider = context.watch<ThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: ShaderMask(
          shaderCallback: (bounds) =>
              LenzoTheme.primaryGradient.createShader(bounds),
          child: Text(
            'Profile',
            style: LenzoTheme.headingSmall.copyWith(color: Colors.white),
          ),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_rounded,
            color: isDark
                ? LenzoTheme.darkTextPrimary
                : LenzoTheme.lightTextPrimary,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // ── Avatar & Info ──
            _buildProfileHeader(user, isDark),
            const SizedBox(height: 28),

            // ── Stats ──
            _buildStatsRow(isDark),
            const SizedBox(height: 28),

            // ── Settings ──
            _buildSettingsSection(isDark, themeProvider),
            const SizedBox(height: 28),

            // ── About ──
            _buildAboutSection(isDark),
            const SizedBox(height: 28),

            // ── Sign Out ──
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _handleSignOut,
                icon: const Icon(Icons.logout_rounded, size: 20),
                label: const Text('Sign Out'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red, width: 1.5),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(LenzoTheme.radiusRound),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader(User? user, bool isDark) {
    return Column(
      children: [
        // Avatar
        Semantics(
          button: true,
          label: 'Change profile picture',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _pickAndUploadProfilePicture,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LenzoTheme.primaryGradient,
                    boxShadow: LenzoTheme.glowShadow(LenzoTheme.primaryCyan),
                  ),
                  child: user?.photoURL != null
                      ? ClipOval(
                          child: Image.network(
                            user!.photoURL!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, e2, s2) =>
                                _buildAvatarFallback(user),
                          ),
                        )
                      : _buildAvatarFallback(user),
                ),
                if (_isPhotoUploading)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black.withValues(alpha: 0.55),
                      ),
                      child: const Center(
                        child: SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LenzoTheme.primaryGradient,
                      border: Border.all(
                        color: isDark
                            ? LenzoTheme.darkSurface
                            : LenzoTheme.lightSurface,
                        width: 3,
                      ),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      color: Colors.white,
                      size: 17,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: _isPhotoUploading ? null : _pickAndUploadProfilePicture,
          icon: const Icon(Icons.photo_library_rounded, size: 18),
          label: Text(_isPhotoUploading ? 'Uploading...' : 'Change Photo'),
        ),
        const SizedBox(height: 8),

        // Name
        Text(
          user?.displayName ?? 'LENZO User',
          style: LenzoTheme.headingMedium.copyWith(
            color: isDark
                ? LenzoTheme.darkTextPrimary
                : LenzoTheme.lightTextPrimary,
          ),
        ),
        const SizedBox(height: 4),

        // Email
        Text(
          user?.email ?? '',
          style: LenzoTheme.bodyMedium.copyWith(
            color: isDark
                ? LenzoTheme.darkTextSecondary
                : LenzoTheme.lightTextSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildAvatarFallback(User? user) {
    final initial = (user?.displayName?.isNotEmpty == true)
        ? user!.displayName![0].toUpperCase()
        : 'L';
    return Center(
      child: Text(
        initial,
        style: LenzoTheme.headingLarge.copyWith(
          color: Colors.white,
          fontSize: 36,
        ),
      ),
    );
  }

  Widget _buildStatsRow(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? LenzoTheme.darkCard : LenzoTheme.lightCard,
        borderRadius: BorderRadius.circular(LenzoTheme.radiusLg),
        border: Border.all(
          color: isDark ? LenzoTheme.darkBorder : LenzoTheme.lightBorder,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _statItem(
            icon: Icons.center_focus_strong_rounded,
            value: _isLoading ? '...' : '$_scanCount',
            label: 'Total Scans',
            color: LenzoTheme.primaryCyan,
            isDark: isDark,
          ),
          Container(
            width: 1,
            height: 40,
            color: isDark ? LenzoTheme.darkBorder : LenzoTheme.lightBorder,
          ),
          _statItem(
            icon: Icons.auto_delete_rounded,
            value: '30',
            label: 'Day Retention',
            color: LenzoTheme.accentOrange,
            isDark: isDark,
          ),
          Container(
            width: 1,
            height: 40,
            color: isDark ? LenzoTheme.darkBorder : LenzoTheme.lightBorder,
          ),
          _statItem(
            icon: Icons.bolt_rounded,
            value: 'AI',
            label: 'Gemini Flash',
            color: LenzoTheme.accentMagenta,
            isDark: isDark,
          ),
        ],
      ),
    );
  }

  Widget _statItem({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    required bool isDark,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: LenzoTheme.headingSmall.copyWith(
            color: isDark
                ? LenzoTheme.darkTextPrimary
                : LenzoTheme.lightTextPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: LenzoTheme.bodySmall.copyWith(
            color: isDark
                ? LenzoTheme.darkTextSecondary
                : LenzoTheme.lightTextSecondary,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsSection(bool isDark, ThemeProvider themeProvider) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? LenzoTheme.darkCard : LenzoTheme.lightCard,
        borderRadius: BorderRadius.circular(LenzoTheme.radiusLg),
        border: Border.all(
          color: isDark ? LenzoTheme.darkBorder : LenzoTheme.lightBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'SETTINGS',
              style: LenzoTheme.labelMedium.copyWith(
                color: isDark
                    ? LenzoTheme.darkTextSecondary
                    : LenzoTheme.lightTextSecondary,
                fontSize: 12,
                letterSpacing: 1,
              ),
            ),
          ),

          // Theme toggle
          ListTile(
            leading: Icon(
              themeProvider.isDark
                  ? Icons.dark_mode_rounded
                  : Icons.light_mode_rounded,
              color: LenzoTheme.primaryCyan,
            ),
            title: Text(
              'Dark Mode',
              style: LenzoTheme.bodyLarge.copyWith(
                color: isDark
                    ? LenzoTheme.darkTextPrimary
                    : LenzoTheme.lightTextPrimary,
                fontSize: 15,
              ),
            ),
            trailing: Switch.adaptive(
              value: themeProvider.isDark,
              onChanged: (_) => themeProvider.toggleTheme(),
              activeTrackColor: LenzoTheme.primaryCyan,
            ),
          ),

          Divider(
            height: 1,
            color: isDark ? LenzoTheme.darkBorder : LenzoTheme.lightBorder,
          ),

          // Scan History
          ListTile(
            leading: const Icon(
              Icons.history_rounded,
              color: LenzoTheme.primaryCyan,
            ),
            title: Text(
              'Scan History',
              style: LenzoTheme.bodyLarge.copyWith(
                color: isDark
                    ? LenzoTheme.darkTextPrimary
                    : LenzoTheme.lightTextPrimary,
                fontSize: 15,
              ),
            ),
            trailing: Icon(
              Icons.chevron_right_rounded,
              color: isDark ? LenzoTheme.darkTextSecondary : LenzoTheme.lightTextSecondary,
            ),
            onTap: () {
              Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const HistoryScreen(),
              ));
            },
          ),

          Divider(
            height: 1,
            color: isDark ? LenzoTheme.darkBorder : LenzoTheme.lightBorder,
          ),

          // Recently Deleted
          ListTile(
            leading: const Icon(
              Icons.delete_sweep_rounded,
              color: Colors.redAccent,
            ),
            title: Text(
              'Recently Deleted',
              style: LenzoTheme.bodyLarge.copyWith(
                color: isDark
                    ? LenzoTheme.darkTextPrimary
                    : LenzoTheme.lightTextPrimary,
                fontSize: 15,
              ),
            ),
            trailing: Icon(
              Icons.chevron_right_rounded,
              color: isDark ? LenzoTheme.darkTextSecondary : LenzoTheme.lightTextSecondary,
            ),
            onTap: () {
              Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const RecentlyDeletedScreen(),
              ));
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAboutSection(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? LenzoTheme.darkCard : LenzoTheme.lightCard,
        borderRadius: BorderRadius.circular(LenzoTheme.radiusLg),
        border: Border.all(
          color: isDark ? LenzoTheme.darkBorder : LenzoTheme.lightBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ABOUT',
            style: LenzoTheme.labelMedium.copyWith(
              color: isDark
                  ? LenzoTheme.darkTextSecondary
                  : LenzoTheme.lightTextSecondary,
              fontSize: 12,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LenzoTheme.primaryGradient,
                ),
                child: const Icon(
                  Icons.center_focus_strong_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShaderMask(
                    shaderCallback: (bounds) =>
                        LenzoTheme.primaryGradient.createShader(bounds),
                    child: Text(
                      'LENZO',
                      style: LenzoTheme.headingSmall.copyWith(
                        color: Colors.white,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                  Text(
                    'v1.0.0 • Powered by Gemini 2.0 Flash',
                    style: LenzoTheme.bodySmall.copyWith(
                      color: isDark
                          ? LenzoTheme.darkTextSecondary
                          : LenzoTheme.lightTextSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
