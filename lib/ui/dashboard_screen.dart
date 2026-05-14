import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/user_service.dart';
import '../../utils/theme.dart';
import '../../models/user.dart';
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
  
  // Quote rotation variables
  List<String> _quotes = [
    '"The beautiful thing about learning is that nobody can take it away from you."',
    '"Education is the most powerful weapon which you can use to change the world."',
    '"Invest in yourself. Your career is the engine of your wealth."',
    '"The only limit to our realization of tomorrow is our doubts today."',
    '"Your time is limited, don\'t waste it living someone else\'s life."',
    '"Stay hungry, stay foolish."',
    '"The purpose of our lives is to be happy."',
    '"Life is what happens when you\'re busy making other plans."'
  ];
  
  List<String> _authors = [
    '- B.B. King',
    '- Nelson Mandela',
    '- Robin Sharma',
    '- Franklin D. Roosevelt',
    '- Steve Jobs',
    '- Steve Jobs',
    '- Dalai Lama',
    '- John Lennon'
  ];
  
  int _currentQuoteIndex = 0;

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
                            
                            // Stats Section (Redesigned as separate cards)
                            _buildStatsSection(),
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
                LenzoTheme.primaryCyan.withOpacity(0.2), // Slightly stronger highlight
                LenzoTheme.secondaryPurple.withOpacity(0.2),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24), // More rounded
            boxShadow: [
              BoxShadow(
                color: LenzoTheme.primaryCyan.withOpacity(0.4), // Stronger shadow for highlight
                blurRadius: 25,
                offset: const Offset(0, 10),
              ),
            ],
            border: Border.all(
              color: LenzoTheme.primaryCyan.withOpacity(0.4),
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
                            color: LenzoTheme.primaryCyan.withOpacity(0.3),
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Profile icon on the right - tapping opens profile
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const ProfileScreen(),
                      ));
                    },
                    child: Icon(
                      Icons.person_outline,
                      size: 28, // Larger icon
                      color: LenzoTheme.primaryCyan,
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
                      color: Colors.black.withOpacity(0.15),
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _userData!.email,
                style: GoogleFonts.poppins(
                  fontSize: 18, // Slightly larger text
                  color: LenzoTheme.darkTextSecondary,
                  letterSpacing: 0.15,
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

   Widget _buildStatsSection() {
     return Padding(
       padding: const EdgeInsets.symmetric(horizontal: 12),
       child: Row(
         children: [
           Expanded(
             child: _buildStatCard(
               'Total Scans',
               '${_userData!.successCount + _userData!.failureCount}',
               Icons.insert_chart_outlined,
               LenzoTheme.primaryCyan,
             ),
           ),
           const SizedBox(width: 12),
           Expanded(
             child: _buildStatCard(
               'Successful',
               '${_userData!.successCount}',
               Icons.check_circle,
               LenzoTheme.successGreen,
             ),
           ),
           const SizedBox(width: 12),
           Expanded(
             child: _buildStatCard(
               'Failed',
               '${_userData!.failureCount}',
               Icons.cancel,
               LenzoTheme.errorRed,
             ),
           ),
         ],
       ),
     );
   }
  
   Widget _buildStatCard(String label, String value, IconData icon, Color color) {
     return InkWell(
       onTap: () {
         // Touch feedback handled by InkWell splash
       },
       borderRadius: BorderRadius.circular(12),
       child: Container(
         padding: const EdgeInsets.all(10),
         decoration: BoxDecoration(
           color: LenzoTheme.cardBackground,
           borderRadius: BorderRadius.circular(12),
           boxShadow: [
             BoxShadow(
               color: color.withOpacity(0.1),
               spreadRadius: 0,
               blurRadius: 8,
               offset: const Offset(0, 3),
             ),
           ],
           border: Border.all(
             color: color.withOpacity(0.3),
             width: 1,
           ),
         ),
         child: Column(
           mainAxisSize: MainAxisSize.min,
           mainAxisAlignment: MainAxisAlignment.center,
           children: [
             Container(
               padding: const EdgeInsets.all(6),
               decoration: BoxDecoration(
                 color: color.withOpacity(0.1),
                 shape: BoxShape.circle,
               ),
               child: Icon(
                 icon,
                 color: color,
                 size: 16,
               ),
             ),
             const SizedBox(height: 6),
             Text(
               value,
               style: GoogleFonts.poppins(
                 fontSize: 16,
                 fontWeight: FontWeight.w600,
                 color: color,
                 letterSpacing: 0.1,
               ),
             ),
             const SizedBox(height: 2),
             Text(
               label,
               style: GoogleFonts.poppins(
                 fontSize: 10,
                 color: LenzoTheme.lightTextSecondary,
                 fontWeight: FontWeight.w500,
                 letterSpacing: 0.1,
               ),
               textAlign: TextAlign.center,
             ),
           ],
         ),
       ),
     );
   }

  Widget _buildStatItem(String label, String value, {Color? color, IconData? icon}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: (color ?? LenzoTheme.primaryCyan).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: color ?? LenzoTheme.primaryCyan,
              size: 24,
            ),
          ),
        const SizedBox(height: 12),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 26,
            fontWeight: FontWeight.w600,
            color: color ?? LenzoTheme.primaryCyan,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 6),
            Text(
              label,
            style: GoogleFonts.poppins(
              fontSize: 18,
              color: LenzoTheme.lightTextSecondary,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.2,
            ),
            ),
      ],
    );
  }



  Widget _buildQuoteSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            LenzoTheme.secondaryPurple.withOpacity(0.1),
            LenzoTheme.primaryCyan.withOpacity(0.1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: LenzoTheme.primaryCyan.withOpacity(0.2),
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
            child: GestureDetector(
              onTap: () {
                // Navigate to scan screen
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const HomeCameraScreen()),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.camera_alt,
                      size: 24,
                      color: LenzoTheme.primaryCyan,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Scan',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: LenzoTheme.primaryCyan,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: GestureDetector(
              onTap: () {
                // Already on dashboard, but we can refresh or show a toast
                // For now, just show a simple feedback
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
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.dashboard,
                      size: 24,
                      color: LenzoTheme.primaryCyan,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Dashboard',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: LenzoTheme.primaryCyan,
                        letterSpacing: 0.1,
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