import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../services/user_service.dart';
import '../../services/db_service.dart';
import '../../models/user.dart';
import '../../models/scan_result.dart';
import '../../utils/theme.dart';
import 'profile_screen.dart';
import 'home_camera_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  UserModel? _userData;
  bool _isLoading = true;
  final UserService _userService = UserService();
  final DbService _dbService = DbService();
  
  // Quote rotation variables
  final List<String> _quotes = [
    '"The beautiful thing about learning is that nobody can take it away from you."',
    '"Education is the most powerful weapon which you can use to change the world."',
    '"Invest in yourself. Your career is the engine of your wealth."',
    '"The only limit to our realization of tomorrow is our doubts today."',
    '"Your time is limited, don\'t waste it living someone else\'s life."',
    '"Stay hungry, stay foolish."',
    '"The purpose of our lives is to be happy."',
    '"Life is what happens when you\'re busy making other plans."'
  ];
  
  final List<String> _authors = [
    '- B.B. King',
    '- Nelson Mandela',
    '- Robin Sharma',
    '- Franklin D. Roosevelt',
    '- Steve Jobs',
    '- Steve Jobs',
    '- Dalai Lama',
    '- John Lennon'
  ];
  
  final int _currentQuoteIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);
    try {
      final userData = await _userService.getUserProfile();
      if (mounted) {
        setState(() {
          _userData = userData;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading user data: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // No app bar - we'll put navigation at the bottom
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _userData == null
              ? const Center(child: Text('User data not available'))
              : Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // User Info Section (with profile access)
                            _buildUserInfoSection(),
                            const SizedBox(height: 24),
                            
                            // Creative Scanning DNA Section
                            _buildScanningDNASection(),
                            const SizedBox(height: 24),
                            
                            // Stats Section (Category Donut Chart)
                            _buildCategoryChartSection(),
                            const SizedBox(height: 24),
                            
                            // Quote Section (Enhanced)
                            _buildQuoteSection(),
                          ],
                        ),
                      ),
                    ),
                    // Bottom navigation buttons
                    _buildBottomNavigation(),
                  ],
                ),
    );
  }

   Widget _buildUserInfoSection() {
      final String greeting = _getGreeting();
      return Padding(
        padding: const EdgeInsets.only(top: 16), // Moved down a bit
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                LenzoTheme.primaryCyan.withValues(alpha: 0.2), // Slightly stronger highlight
                LenzoTheme.secondaryPurple.withValues(alpha: 0.2),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24), // More rounded
            boxShadow: [
              BoxShadow(
                color: LenzoTheme.primaryCyan.withValues(alpha: 0.4), // Stronger shadow for highlight
                blurRadius: 25,
                offset: const Offset(0, 10),
              ),
            ],
            border: Border.all(
              color: LenzoTheme.primaryCyan.withValues(alpha: 0.4),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10), // More prominent profile avatar
                    decoration: BoxDecoration(
                      gradient: LenzoTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(14), // More rounded
                    ),
                    child: Icon(
                      Icons.person_outline,
                      size: 32, // Larger icon
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      greeting,
                      style: GoogleFonts.poppins(
                        fontSize: 28, // Larger text
                        fontWeight: FontWeight.w700,
                        color: LenzoTheme.primaryCyan,
                        letterSpacing: 0.4,
                        shadows: [
                          Shadow(
                            blurRadius: 5,
                            color: LenzoTheme.primaryCyan.withValues(alpha: 0.3),
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Profile icon on the right - tapping opens profile
                  AnimatedHoverButton(
                    onTap: () {
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const ProfileScreen(),
                      ));
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: LenzoTheme.primaryCyan.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.person_outline,
                        size: 28, // Larger icon
                        color: LenzoTheme.primaryCyan,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                _userData!.username.isNotEmpty
                    ? _userData!.username
                    : _userData!.email.split('@')[0],
                style: GoogleFonts.poppins(
                  fontSize: 24, // Larger text
                  fontWeight: FontWeight.w600,
                  color: LenzoTheme.darkTextPrimary,
                  letterSpacing: 0.25,
                  shadows: [
                    Shadow(
                      blurRadius: 2,
                      color: Colors.black.withValues(alpha: 0.15),
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

   String _getGreeting() {
     final hour = DateTime.now().hour;
     if (hour < 12) {
       return 'Good Morning!';
     } else if (hour < 17) {
       return 'Good Afternoon!';
     } else if (hour < 20) {
       return 'Good Evening!';
     } else {
       return 'Good Night!';
     }
   }

   Widget _buildScanningDNASection() {
     return StreamBuilder<List<ScanResult>>(
       stream: _dbService.getScanHistory(_userData!.uid),
       builder: (context, snapshot) {
         if (!snapshot.hasData || snapshot.data!.isEmpty) {
           return const SizedBox.shrink();
         }

         final results = snapshot.data!;
         
         // Count categories
         final Map<String, int> counts = {
           'general': 0,
           'text': 0,
           'food': 0,
           'nature': 0,
         };
         
         for (var result in results) {
           final mode = result.mode.toLowerCase();
           if (counts.containsKey(mode)) {
             counts[mode] = counts[mode]! + 1;
           }
         }

         // Find top category
         String topCategory = 'general';
         int maxCount = -1;
         counts.forEach((key, value) {
           if (value > maxCount) {
             maxCount = value;
             topCategory = key;
           }
         });

         String title = "The Curious Mind";
         String description = "Analyzing everything in sight.";
         Color themeColor = LenzoTheme.primaryCyan;
         IconData themeIcon = Icons.psychology;

         switch (topCategory) {
           case 'food':
             title = "The Foodie";
             description = "Exploring the world one bite at a time.";
             themeColor = Colors.orangeAccent;
             themeIcon = Icons.restaurant;
             break;
           case 'text':
             title = "The Scholar";
             description = "Extracting knowledge from everywhere.";
             themeColor = Colors.blueAccent;
             themeIcon = Icons.menu_book;
             break;
           case 'nature':
             title = "The Explorer";
             description = "Discovering the great outdoors.";
             themeColor = Colors.greenAccent;
             themeIcon = Icons.eco;
             break;
           case 'general':
             title = "The Curious Mind";
             description = "Analyzing everything in sight.";
             themeColor = LenzoTheme.primaryCyan;
             themeIcon = Icons.psychology;
             break;
         }

         return Container(
           width: double.infinity,
           padding: const EdgeInsets.all(20),
           decoration: BoxDecoration(
             gradient: LinearGradient(
               colors: [
                 themeColor.withValues(alpha: 0.2),
                 LenzoTheme.cardBackground,
               ],
               begin: Alignment.topLeft,
               end: Alignment.bottomRight,
             ),
             borderRadius: BorderRadius.circular(20),
             border: Border.all(color: themeColor.withValues(alpha: 0.3)),
             boxShadow: [
               BoxShadow(
                 color: themeColor.withValues(alpha: 0.1),
                 blurRadius: 10,
                 offset: const Offset(0, 4),
               ),
             ],
           ),
           child: Column(
             crossAxisAlignment: CrossAxisAlignment.start,
             children: [
               Row(
                 children: [
                   Icon(themeIcon, color: themeColor, size: 28),
                   const SizedBox(width: 12),
                   Text(
                     "Your Scanning DNA",
                     style: GoogleFonts.poppins(
                       fontSize: 14,
                       color: LenzoTheme.lightTextSecondary,
                       letterSpacing: 1.2,
                       fontWeight: FontWeight.w500,
                     ),
                   ),
                 ],
               ),
               const SizedBox(height: 12),
               Text(
                 title,
                 style: GoogleFonts.poppins(
                   fontSize: 24,
                   fontWeight: FontWeight.bold,
                   color: themeColor,
                 ),
               ),
               const SizedBox(height: 4),
               Text(
                 description,
                 style: GoogleFonts.poppins(
                   fontSize: 14,
                   color: LenzoTheme.darkTextSecondary,
                 ),
               ),
             ],
           ),
         );
       },
     );
   }

   Widget _buildCategoryChartSection() {
     return StreamBuilder<List<ScanResult>>(
       stream: _dbService.getScanHistory(_userData!.uid),
       builder: (context, snapshot) {
         if (snapshot.connectionState == ConnectionState.waiting) {
           return const Center(child: CircularProgressIndicator());
         }

         final results = snapshot.data ?? [];
         if (results.isEmpty) {
           return _buildEmptyChartPlaceholder();
         }

         final Map<String, int> counts = {
           'General': 0,
           'Text': 0,
           'Food': 0,
           'Nature': 0,
         };

         for (var result in results) {
           final mode = result.mode.toLowerCase();
           if (mode == 'food') {
             counts['Food'] = counts['Food']! + 1;
           } else if (mode == 'text') {
             counts['Text'] = counts['Text']! + 1;
           } else if (mode == 'nature') {
             counts['Nature'] = counts['Nature']! + 1;
           } else {
             counts['General'] = counts['General']! + 1;
           }
         }

         final total = counts.values.fold(0, (sum, val) => sum + val);

         return Container(
           padding: const EdgeInsets.all(20),
           decoration: BoxDecoration(
             color: LenzoTheme.cardBackground,
             borderRadius: BorderRadius.circular(20),
             border: Border.all(color: LenzoTheme.darkBorder),
           ),
           child: Column(
             crossAxisAlignment: CrossAxisAlignment.start,
             children: [
               Text(
                 'Category Breakdown',
                 style: GoogleFonts.poppins(
                   fontSize: 18,
                   fontWeight: FontWeight.w600,
                   color: Colors.white,
                 ),
               ),
               const SizedBox(height: 24),
               SizedBox(
                 height: 200,
                 child: Row(
                   children: [
                     Expanded(
                       flex: 2,
                       child: PieChart(
                         PieChartData(
                           sectionsSpace: 4,
                           centerSpaceRadius: 40,
                           sections: [
                             if (counts['General']! > 0)
                               _buildPieChartSection(counts['General']!, total, LenzoTheme.primaryCyan, 'General'),
                             if (counts['Text']! > 0)
                               _buildPieChartSection(counts['Text']!, total, Colors.blueAccent, 'Text'),
                             if (counts['Food']! > 0)
                               _buildPieChartSection(counts['Food']!, total, Colors.orangeAccent, 'Food'),
                             if (counts['Nature']! > 0)
                               _buildPieChartSection(counts['Nature']!, total, Colors.greenAccent, 'Nature'),
                           ],
                         ),
                         duration: const Duration(milliseconds: 800),
                         curve: Curves.easeInOut,
                       ),
                     ),
                     const SizedBox(width: 16),
                     Expanded(
                       flex: 1,
                       child: Column(
                         mainAxisAlignment: MainAxisAlignment.center,
                         crossAxisAlignment: CrossAxisAlignment.start,
                         children: [
                           _buildLegendItem('General', LenzoTheme.primaryCyan, counts['General']!),
                           _buildLegendItem('Text', Colors.blueAccent, counts['Text']!),
                           _buildLegendItem('Food', Colors.orangeAccent, counts['Food']!),
                           _buildLegendItem('Nature', Colors.greenAccent, counts['Nature']!),
                         ],
                       ),
                     ),
                   ],
                 ),
               ),
             ],
           ),
         );
       },
     );
   }

   PieChartSectionData _buildPieChartSection(int value, int total, Color color, String title) {
     final percentage = (value / total * 100).toStringAsFixed(1);
     return PieChartSectionData(
       color: color,
       value: value.toDouble(),
       title: '$percentage%',
       radius: 45,
       titleStyle: GoogleFonts.poppins(
         fontSize: 12,
         fontWeight: FontWeight.bold,
         color: Colors.white,
       ),
     );
   }

   Widget _buildLegendItem(String title, Color color, int count) {
     if (count == 0) return const SizedBox.shrink();
     return Padding(
       padding: const EdgeInsets.symmetric(vertical: 4),
       child: Row(
         children: [
           Container(
             width: 12,
             height: 12,
             decoration: BoxDecoration(shape: BoxShape.circle, color: color),
           ),
           const SizedBox(width: 8),
           Expanded(
             child: Text(
               title,
               style: GoogleFonts.poppins(fontSize: 12, color: Colors.white),
             ),
           ),
           Text(
             count.toString(),
             style: GoogleFonts.poppins(
               fontSize: 12,
               fontWeight: FontWeight.bold,
               color: Colors.white,
             ),
           ),
         ],
       ),
     );
   }

   Widget _buildEmptyChartPlaceholder() {
     return Container(
       width: double.infinity,
       padding: const EdgeInsets.all(32),
       decoration: BoxDecoration(
         color: LenzoTheme.cardBackground,
         borderRadius: BorderRadius.circular(20),
         border: Border.all(color: LenzoTheme.darkBorder, width: 1),
       ),
       child: Column(
         children: [
           Icon(Icons.pie_chart_outline, size: 64, color: LenzoTheme.darkTextSecondary.withValues(alpha: 0.5)),
           const SizedBox(height: 16),
           Text(
             'No Scans Yet',
             style: GoogleFonts.poppins(
               fontSize: 18,
               fontWeight: FontWeight.w600,
               color: Colors.white,
             ),
           ),
           const SizedBox(height: 8),
           Text(
             'Start scanning to see your breakdown!',
             textAlign: TextAlign.center,
             style: GoogleFonts.poppins(
               fontSize: 14,
               color: LenzoTheme.darkTextSecondary,
             ),
           ),
         ],
       ),
     );
   }





  Widget _buildQuoteSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            LenzoTheme.secondaryPurple.withValues(alpha: 0.1),
            LenzoTheme.primaryCyan.withValues(alpha: 0.1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: LenzoTheme.primaryCyan.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Watermark quote icon
          Positioned(
            top: -10,
            left: -10,
            child: Opacity(
              opacity: 0.05,
              child: Icon(
                Icons.format_quote,
                size: 120,
                color: LenzoTheme.primaryCyan,
              ),
            ),
          ),
          // Quote content
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _quotes[_currentQuoteIndex],
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontStyle: FontStyle.italic,
                    color: LenzoTheme.primaryCyan,
                    height: 1.8,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    _authors[_currentQuoteIndex],
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: LenzoTheme.secondaryPurple,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Bottom navigation buttons
  Widget _buildBottomNavigation() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: AnimatedHoverButton(
              onTap: () {
                // Navigate to scan screen
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const HomeCameraScreen()),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: LenzoTheme.primaryCyan.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: LenzoTheme.primaryCyan.withValues(alpha: 0.2)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.camera_alt,
                      size: 28,
                      color: LenzoTheme.primaryCyan,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Scan',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: LenzoTheme.primaryCyan,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: AnimatedHoverButton(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Already on Dashboard'),
                    backgroundColor: LenzoTheme.primaryCyan,
                    duration: Duration(seconds: 1),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: LenzoTheme.secondaryPurple.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: LenzoTheme.secondaryPurple.withValues(alpha: 0.2)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.dashboard,
                      size: 28,
                      color: LenzoTheme.secondaryPurple,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Dashboard',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: LenzoTheme.secondaryPurple,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AnimatedHoverButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const AnimatedHoverButton({super.key, required this.child, required this.onTap});

  @override
  State<AnimatedHoverButton> createState() => _AnimatedHoverButtonState();
}

class _AnimatedHoverButtonState extends State<AnimatedHoverButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isHovered = true),
      onTapUp: (_) => setState(() => _isHovered = false),
      onTapCancel: () => setState(() => _isHovered = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _isHovered ? 0.9 : 1.0,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeInOut,
        child: widget.child,
      ),
    );
  }
}