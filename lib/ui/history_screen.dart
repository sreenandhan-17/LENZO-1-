import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../models/scan_result.dart';
import '../services/db_service.dart';
import '../utils/constants.dart';
import '../utils/theme.dart';

import 'result_bottom_sheet.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with SingleTickerProviderStateMixin {
  final DbService _dbService = DbService();
  final TextEditingController _searchController = TextEditingController();
  String _filterMode = 'all';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();

    // Run cleanup on screen load
    _cleanupOldResults();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _cleanupOldResults() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await _dbService.cleanupOldResults(user.uid);
    }
  }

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
            'Scan History',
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
        actions: [
          IconButton(
            icon: Icon(
              Icons.delete_sweep_rounded,
              color: isDark
                  ? LenzoTheme.darkTextSecondary
                  : LenzoTheme.lightTextSecondary,
            ),
            tooltip: 'Auto-cleanup note',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Scans older than 30 days are automatically removed',
                  ),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Search bar ──
          _buildSearchBar(isDark),

          // ── Filter chips ──
          _buildFilterChips(isDark),

          const SizedBox(height: 8),

          // ── History list ──
          Expanded(
            child: StreamBuilder<List<ScanResult>>(
              stream: _filterMode == 'all'
                  ? _dbService.getScanHistory(user.uid)
                  : _dbService.getScanHistoryByMode(user.uid, _filterMode),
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
                          'Failed to load history',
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

                // Apply search filter
                final filtered = _searchQuery.isEmpty
                    ? results
                    : results.where((r) {
                        return r.title.toLowerCase().contains(
                              _searchQuery.toLowerCase(),
                            ) ||
                            r.result.toLowerCase().contains(
                              _searchQuery.toLowerCase(),
                            );
                      }).toList();

                if (filtered.isEmpty) {
                  return _buildEmptyState(isDark);
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    return _buildHistoryCard(filtered[index], isDark, index);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _searchQuery = v),
        decoration: InputDecoration(
          hintText: 'Search scans...',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear_rounded, size: 20),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          filled: true,
          fillColor: isDark ? LenzoTheme.darkCard : LenzoTheme.lightCard,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(LenzoTheme.radiusRound),
            borderSide: BorderSide(
              color: isDark ? LenzoTheme.darkBorder : LenzoTheme.lightBorder,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(LenzoTheme.radiusRound),
            borderSide: BorderSide(
              color: isDark ? LenzoTheme.darkBorder : LenzoTheme.lightBorder,
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChips(bool isDark) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _filterChip('All', 'all', LenzoTheme.primaryCyan, isDark),
          const SizedBox(width: 8),
          _filterChip(
            'General',
            AppConstants.modeGeneral,
            LenzoTheme.generalColor,
            isDark,
          ),
          const SizedBox(width: 8),
          _filterChip(
            'Food',
            AppConstants.modeFood,
            LenzoTheme.foodColor,
            isDark,
          ),
          const SizedBox(width: 8),
          _filterChip('🌿 Nature', 'nature', LenzoTheme.natureColor, isDark),
          const SizedBox(width: 8),
          _filterChip('📖 Books', 'books', LenzoTheme.booksColor, isDark),
          const SizedBox(width: 8),
          _filterChip('📋 Notes', 'notes', LenzoTheme.notesColor, isDark),
        ],
      ),
    );
  }

  Widget _filterChip(String label, String mode, Color color, bool isDark) {
    final isSelected = _filterMode == mode;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _filterMode = mode),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(LenzoTheme.radiusRound),
          color: isSelected
              ? color.withValues(alpha: 0.15)
              : Colors.transparent,
          border: Border.all(
            color: isSelected
                ? color
                : (isDark ? LenzoTheme.darkBorder : LenzoTheme.lightBorder),
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: LenzoTheme.labelMedium.copyWith(
            color: isSelected
                ? color
                : (isDark
                      ? LenzoTheme.darkTextSecondary
                      : LenzoTheme.lightTextSecondary),
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryCard(ScanResult result, bool isDark, int index) {
    final modeColor = _getModeColor(result.mode);
    final dateStr = DateFormat('MMM d, yyyy · h:mm a').format(result.createdAt);
    final user = FirebaseAuth.instance.currentUser;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Dismissible(
        key: Key(result.id),
        direction: DismissDirection.endToStart,
        background: Container(
          decoration: BoxDecoration(
            color: Colors.red.shade700,
            borderRadius: BorderRadius.circular(LenzoTheme.radiusLg),
          ),
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
        ),
        onDismissed: (direction) {
          if (user != null) {
            _dbService.moveToTrash(user.uid, result.id);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Scan moved to Recently Deleted'),
                behavior: SnackBarBehavior.floating,
                backgroundColor: LenzoTheme.primaryCyan,
              ),
            );
          }
        },
        child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (context) => ResultBottomSheet(
              result: result.result,
              mode: result.mode,
              imageUrl: result.imageUrl,
            ),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? LenzoTheme.darkCard : LenzoTheme.lightCard,
            borderRadius: BorderRadius.circular(LenzoTheme.radiusLg),
            border: Border.all(
              color: isDark ? LenzoTheme.darkBorder : LenzoTheme.lightBorder,
            ),
            boxShadow: [
              BoxShadow(
                color: modeColor.withValues(alpha: 0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              // Image thumbnail
              ClipRRect(
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(LenzoTheme.radiusLg),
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
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),

              // Arrow
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: isDark
                      ? LenzoTheme.darkTextSecondary
                      : LenzoTheme.lightTextSecondary,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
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
              color: LenzoTheme.primaryCyan.withValues(alpha: 0.1),
            ),
            child: Icon(
              Icons.history_rounded,
              size: 40,
              color: LenzoTheme.primaryCyan.withValues(alpha: 0.4),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No scans yet',
            style: LenzoTheme.headingSmall.copyWith(
              color: isDark
                  ? LenzoTheme.darkTextPrimary
                  : LenzoTheme.lightTextPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Start scanning to build your history!',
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
