import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../models/scan_result.dart';
import '../services/db_service.dart';
import '../utils/constants.dart';
import '../utils/theme.dart';
import 'package:google_fonts/google_fonts.dart';

class RecentlyDeletedScreen extends StatefulWidget {
  const RecentlyDeletedScreen({super.key});

  @override
  State<RecentlyDeletedScreen> createState() => _RecentlyDeletedScreenState();
}

class _RecentlyDeletedScreenState extends State<RecentlyDeletedScreen> {
  final DbService _dbService = DbService();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please sign in to view history')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: ShaderMask(
          shaderCallback: (bounds) =>
              LenzoTheme.primaryGradient.createShader(bounds),
          child: Text(
            'Recently Deleted',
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
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<ScanResult>>(
              stream: _dbService.getRecentlyDeleted(user.uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: LenzoTheme.primaryCyan,
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 48,
                          color: Colors.red.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Failed to load deleted scans',
                          style: LenzoTheme.bodyMedium.copyWith(
                            color: isDark
                                ? LenzoTheme.darkTextSecondary
                                : LenzoTheme.lightTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final results = snapshot.data ?? [];

                if (results.isEmpty) {
                  return _buildEmptyState(isDark);
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  itemCount: results.length,
                  itemBuilder: (context, index) {
                    return _buildDeletedCard(results[index], isDark, index, user.uid);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeletedCard(ScanResult result, bool isDark, int index, String userId) {
    final modeColor = _getModeColor(result.mode);
    final dateStr = DateFormat('MMM d, yyyy · h:mm a').format(result.createdAt);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? LenzoTheme.darkCard : LenzoTheme.lightCard,
          borderRadius: BorderRadius.circular(LenzoTheme.radiusLg),
          border: Border.all(
            color: isDark ? LenzoTheme.darkBorder : LenzoTheme.lightBorder,
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                // Image thumbnail
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(LenzoTheme.radiusLg),
                  ),
                  child: result.imageUrl.isNotEmpty
                      ? Image.network(
                          result.imageUrl,
                          width: 80,
                          height: 90,
                          fit: BoxFit.cover,
                          errorBuilder: (_, e2, s2) =>
                              _buildPlaceholderThumb(modeColor, result.mode),
                        )
                      : _buildPlaceholderThumb(modeColor, result.mode),
                ),
                // Content
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                  LenzoTheme.radiusRound,
                                ),
                                color: modeColor.withValues(alpha: 0.12),
                              ),
                              child: Text(
                                result.modeLabel,
                                style: LenzoTheme.bodySmall.copyWith(
                                  color: modeColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              dateStr,
                              style: LenzoTheme.bodySmall.copyWith(
                                color: isDark
                                    ? LenzoTheme.darkTextSecondary
                                    : LenzoTheme.lightTextSecondary,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          result.title,
                          style: LenzoTheme.labelMedium.copyWith(
                            color: isDark
                                ? LenzoTheme.darkTextPrimary
                                : LenzoTheme.lightTextPrimary,
                            fontSize: 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          result.preview,
                          style: LenzoTheme.bodySmall.copyWith(
                            color: isDark
                                ? LenzoTheme.darkTextSecondary
                                : LenzoTheme.lightTextSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            // Actions
            Container(
              decoration: BoxDecoration(
                color: isDark ? Colors.black12 : Colors.grey.shade100,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(LenzoTheme.radiusLg),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      onPressed: () {
                        _dbService.restoreScanResult(userId, result.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Scan restored to History'),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: LenzoTheme.accentGreen,
                          ),
                        );
                      },
                      icon: const Icon(Icons.restore_rounded, color: LenzoTheme.accentGreen, size: 20),
                      label: Text(
                        'Restore',
                        style: GoogleFonts.poppins(
                          color: LenzoTheme.accentGreen,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  Container(width: 1, height: 30, color: isDark ? LenzoTheme.darkBorder : LenzoTheme.lightBorder),
                  Expanded(
                    child: TextButton.icon(
                      onPressed: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Permanent Delete'),
                            content: const Text('This action cannot be undone. Delete forever?'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                              TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
                            ],
                          ),
                        );
                        if (confirmed == true) {
                          _dbService.permanentlyDeleteScanResult(userId, result.id);
                        }
                      },
                      icon: const Icon(Icons.delete_forever_rounded, color: Colors.redAccent, size: 20),
                      label: Text(
                        'Delete',
                        style: GoogleFonts.poppins(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholderThumb(Color color, String mode) {
    IconData icon;
    switch (mode) {
      case AppConstants.modeGeneral:
        icon = Icons.travel_explore_rounded;
        break;
      case AppConstants.modeNature:
        icon = Icons.eco_rounded;
        break;
      case AppConstants.modeFood:
        icon = Icons.restaurant_menu_rounded;
        break;
      case AppConstants.modeBooks:
        icon = Icons.auto_stories_rounded;
        break;
      case AppConstants.modeNotes:
        icon = Icons.sticky_note_2_rounded;
        break;
      default:
        icon = Icons.center_focus_strong_rounded;
    }

    return Container(
      width: 80,
      height: 90,
      color: color.withValues(alpha: 0.1),
      child: Icon(icon, color: color.withValues(alpha: 0.4), size: 32),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: LenzoTheme.secondaryPurple.withValues(alpha: 0.1),
            ),
            child: Icon(
              Icons.delete_outline_rounded,
              size: 40,
              color: LenzoTheme.secondaryPurple.withValues(alpha: 0.4),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Trash is empty',
            style: LenzoTheme.headingSmall.copyWith(
              color: isDark
                  ? LenzoTheme.darkTextPrimary
                  : LenzoTheme.lightTextPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'No recently deleted items',
            style: LenzoTheme.bodyMedium.copyWith(
              color: isDark
                  ? LenzoTheme.darkTextSecondary
                  : LenzoTheme.lightTextSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Color _getModeColor(String mode) {
    switch (mode) {
      case AppConstants.modeGeneral:
        return LenzoTheme.generalColor;
      case AppConstants.modeNature:
        return LenzoTheme.natureColor;
      case AppConstants.modeFood:
        return LenzoTheme.foodColor;
      case AppConstants.modeBooks:
        return LenzoTheme.booksColor;
      case AppConstants.modeNotes:
        return LenzoTheme.notesColor;
      default:
        return LenzoTheme.primaryCyan;
    }
  }
}
