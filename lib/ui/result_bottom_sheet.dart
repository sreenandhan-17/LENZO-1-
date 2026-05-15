import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/constants.dart';
import '../utils/theme.dart';
import '../services/tts_service.dart';
import 'package:provider/provider.dart';

class ResultBottomSheet extends StatefulWidget {
  final String result;
  final String mode;
  final String imageUrl;

  const ResultBottomSheet({
    super.key,
    required this.result,
    required this.mode,
    required this.imageUrl,
  });

  @override
  State<ResultBottomSheet> createState() => _ResultBottomSheetState();
}

class _ResultBottomSheetState extends State<ResultBottomSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _slideAnim;
  late Animation<double> _fadeAnim;
  final ScrollController _scrollController = ScrollController();
  bool _isSpeaking = false;
  late final TtsService _ttsService;

  @override
  void initState() {
    super.initState();
    _ttsService = context.read<TtsService>();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _slideAnim = Tween<double>(begin: 0.3, end: 0.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _fadeAnim = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _ttsService.stop();
    _animController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Color get _modeColor {
    switch (widget.mode) {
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

  IconData get _modeIcon {
    switch (widget.mode) {
      case AppConstants.modeGeneral:
        return Icons.travel_explore_rounded;
      case AppConstants.modeNature:
        return Icons.eco_rounded;
      case AppConstants.modeFood:
        return Icons.restaurant_menu_rounded;
      case AppConstants.modeBooks:
        return Icons.auto_stories_rounded;
      case AppConstants.modeNotes:
        return Icons.sticky_note_2_rounded;
      default:
        return Icons.center_focus_strong_rounded;
    }
  }

  String get _modeTitle {
    switch (widget.mode) {
      case AppConstants.modeGeneral:
        return 'General Scan';
      case AppConstants.modeNature:
        return 'Nature Analysis';
      case AppConstants.modeFood:
        return 'Food Analysis';
      case AppConstants.modeBooks:
        return 'Book Analysis';
      case AppConstants.modeNotes:
        return 'Smart Notes';
      default:
        return 'Scan Result';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: Offset(0, _slideAnim.value),
              end: Offset.zero,
            ).animate(_animController),
            child: DraggableScrollableSheet(
              initialChildSize: 0.7,
              minChildSize: 0.4,
              maxChildSize: 0.95,
              builder: (context, scrollController) {
                return Container(
                  decoration: BoxDecoration(
                    color: isDark
                        ? LenzoTheme.darkSurface
                        : LenzoTheme.lightSurface,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(LenzoTheme.radiusXl),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _modeColor.withValues(alpha: 0.15),
                        blurRadius: 32,
                        offset: const Offset(0, -8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // ── Handle bar ──
                      Padding(
                        padding: const EdgeInsets.only(top: 12, bottom: 8),
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(2),
                            color: isDark
                                ? LenzoTheme.darkBorder
                                : LenzoTheme.lightBorder,
                          ),
                        ),
                      ),

                      // ── Header ──
                      _buildHeader(isDark),

                      const SizedBox(height: 8),
                      Divider(
                        color: isDark
                            ? LenzoTheme.darkBorder
                            : LenzoTheme.lightBorder,
                        height: 1,
                      ),

                      // ── Result content ──
                      Expanded(
                        child: SingleChildScrollView(
                          controller: scrollController,
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Image preview
                              if (widget.imageUrl.isNotEmpty) ...[
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    LenzoTheme.radiusMd,
                                  ),
                                  child: Image.network(
                                    widget.imageUrl,
                                    height: 180,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, e2, s2) => Container(
                                      height: 180,
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        color: _modeColor.withValues(
                                          alpha: 0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          LenzoTheme.radiusMd,
                                        ),
                                      ),
                                      child: Icon(
                                        _modeIcon,
                                        size: 48,
                                        color: _modeColor.withValues(
                                          alpha: 0.4,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 20),
                              ],

                              // Parsed result
                              _buildFormattedResult(isDark),
                            ],
                          ),
                        ),
                      ),

                      // ── Action bar ──
                      _buildActionBar(isDark),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LenzoTheme.scanModeGradient(widget.mode),
            ),
            child: Icon(_modeIcon, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _modeTitle,
                  style: LenzoTheme.headingSmall.copyWith(
                    color: isDark
                        ? LenzoTheme.darkTextPrimary
                        : LenzoTheme.lightTextPrimary,
                  ),
                ),
                Text(
                  'Powered by Gemini 2.0 Flash',
                  style: LenzoTheme.bodySmall.copyWith(
                    color: isDark
                        ? LenzoTheme.darkTextSecondary
                        : LenzoTheme.lightTextSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () async {
              final tts = context.read<TtsService>();
              if (_isSpeaking) {
                await tts.stop();
                setState(() => _isSpeaking = false);
              } else {
                setState(() => _isSpeaking = true);
                await tts.speak(widget.result);
                // The handler in service will update, but we should also check completion
                if (mounted) setState(() => _isSpeaking = false);
              }
            },
            icon: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _isSpeaking 
                    ? _modeColor.withValues(alpha: 0.2)
                    : (isDark ? LenzoTheme.darkCard : LenzoTheme.lightBorder.withValues(alpha: 0.5)),
                border: _isSpeaking ? Border.all(color: _modeColor, width: 1.5) : null,
              ),
              child: Icon(
                _isSpeaking ? Icons.stop_rounded : Icons.volume_up_rounded,
                size: 18,
                color: _isSpeaking 
                    ? _modeColor 
                    : (isDark ? LenzoTheme.darkTextSecondary : LenzoTheme.lightTextSecondary),
              ),
            ),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark
                    ? LenzoTheme.darkCard
                    : LenzoTheme.lightBorder.withValues(alpha: 0.5),
              ),
              child: Icon(
                Icons.close_rounded,
                size: 18,
                color: isDark
                    ? LenzoTheme.darkTextSecondary
                    : LenzoTheme.lightTextSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormattedResult(bool isDark) {
    // Parse and render the result with rich formatting
    final lines = widget.result.split('\n');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: lines.map((line) {
        final trimmed = line.trim();
        if (trimmed.isEmpty) return const SizedBox(height: 8);

        // Bold headers (lines with **)
        if (trimmed.contains('**')) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: _buildRichLine(trimmed, isDark),
          );
        }

        // Bullet points
        if (trimmed.startsWith('- ') || trimmed.startsWith('• ')) {
          return Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _modeColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    trimmed.substring(2),
                    style: LenzoTheme.bodyMedium.copyWith(
                      color: isDark
                          ? LenzoTheme.darkTextPrimary
                          : LenzoTheme.lightTextPrimary,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        // Regular text
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            trimmed,
            style: LenzoTheme.bodyMedium.copyWith(
              color: isDark
                  ? LenzoTheme.darkTextPrimary
                  : LenzoTheme.lightTextPrimary,
              height: 1.6,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildRichLine(String text, bool isDark) {
    // Parse **bold** sections
    final parts = <InlineSpan>[];
    final regex = RegExp(r'\*\*(.+?)\*\*');
    int lastEnd = 0;

    for (final match in regex.allMatches(text)) {
      if (match.start > lastEnd) {
        parts.add(
          TextSpan(
            text: text.substring(lastEnd, match.start),
            style: LenzoTheme.bodyMedium.copyWith(
              color: isDark
                  ? LenzoTheme.darkTextPrimary
                  : LenzoTheme.lightTextPrimary,
            ),
          ),
        );
      }
      parts.add(
        TextSpan(
          text: match.group(1),
          style: LenzoTheme.labelMedium.copyWith(
            color: _modeColor,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      );
      lastEnd = match.end;
    }

    if (lastEnd < text.length) {
      parts.add(
        TextSpan(
          text: text.substring(lastEnd),
          style: LenzoTheme.bodyMedium.copyWith(
            color: isDark
                ? LenzoTheme.darkTextPrimary
                : LenzoTheme.lightTextPrimary,
          ),
        ),
      );
    }

    return RichText(text: TextSpan(children: parts));
  }

  Widget _buildActionBar(bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      decoration: BoxDecoration(
        color: isDark ? LenzoTheme.darkSurface : LenzoTheme.lightSurface,
        border: Border(
          top: BorderSide(
            color: isDark ? LenzoTheme.darkBorder : LenzoTheme.lightBorder,
          ),
        ),
      ),
      child: Row(
        children: [
           // Copy button
           Expanded(
             child: OutlinedButton.icon(
               onPressed: () async {
                 try {
                   await Clipboard.setData(ClipboardData(text: widget.result));
                   if (!mounted) return;
                   ScaffoldMessenger.of(context).showSnackBar(
                     SnackBar(
                       content: const Text('Copied to clipboard'),
                       backgroundColor: LenzoTheme.accentGreen,
                       behavior: SnackBarBehavior.floating,
                     ),
                   );
                 } catch (e) {
                   if (!mounted) return;
                   ScaffoldMessenger.of(context).showSnackBar(
                     SnackBar(
                       content: Text('Failed to copy: $e'),
                       backgroundColor: Colors.red,
                       behavior: SnackBarBehavior.floating,
                     ),
                   );
                 }
               },
               icon: const Icon(Icons.copy_rounded, size: 18),
               label: const Text('Copy'),
               style: OutlinedButton.styleFrom(
                 padding: const EdgeInsets.symmetric(vertical: 14),
                 side: BorderSide(color: _modeColor, width: 1.5),
                 foregroundColor: _modeColor,
                 shape: RoundedRectangleBorder(
                   borderRadius: BorderRadius.circular(LenzoTheme.radiusRound),
                 ),
               ),
             ),
          ),
          const SizedBox(width: 12),
          // Share button
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(LenzoTheme.radiusRound),
                gradient: LenzoTheme.scanModeGradient(widget.mode),
              ),
              child: ElevatedButton.icon(
                onPressed: () {
                  // Share functionality placeholder
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Share feature coming soon!'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                icon: const Icon(Icons.share_rounded, size: 18),
                label: const Text('Share'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(LenzoTheme.radiusRound),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
