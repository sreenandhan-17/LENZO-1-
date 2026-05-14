import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';
import '../utils/theme.dart';
import 'login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  late AnimationController _bgAnimController;
  late Animation<double> _bgAnim;

  final List<_OnboardingPage> _pages = [
    _OnboardingPage(
      icon: Icons.center_focus_strong_rounded,
      iconGradient: LenzoTheme.primaryGradient,
      title: 'Welcome to LENZO',
      subtitle: 'Your AI-powered visual intelligence companion',
      description:
          'Point your camera at anything and let LENZO identify, analyze, and extract information instantly.',
      featureIcons: [Icons.travel_explore, Icons.restaurant, Icons.notes],
      featureLabels: ['General', 'Food', 'Notes'],
    ),
    _OnboardingPage(
      icon: Icons.travel_explore_rounded,
      iconGradient: LenzoTheme.scanModeGradient(AppConstants.modeGeneral),
      title: 'Scan Anything',
      subtitle: 'Understand everyday objects',
      description:
          'Use General mode for objects, scenes, labels, tools, products, and anything that does not fit a specialized category.',
      featureIcons: [Icons.category, Icons.lightbulb, Icons.fact_check],
      featureLabels: ['Identify', 'Explain', 'Verify'],
    ),
    _OnboardingPage(
      icon: Icons.eco_rounded,
      iconGradient: LinearGradient(
        colors: [
          LenzoTheme.natureColor,
          LenzoTheme.natureColor.withValues(alpha: 0.7),
        ],
      ),
      title: 'Explore Nature',
      subtitle: 'Identify plants, animals & more',
      description:
          'Snap a photo of any plant, animal, insect, or mineral. LENZO will identify it with scientific names, habitats, and fun facts.',
      featureIcons: [Icons.local_florist, Icons.pets, Icons.bug_report],
      featureLabels: ['Plants', 'Animals', 'Insects'],
    ),
    _OnboardingPage(
      icon: Icons.restaurant_menu_rounded,
      iconGradient: LenzoTheme.scanModeGradient(AppConstants.modeFood),
      title: 'Recognize Food',
      subtitle: 'Identify dishes & ingredients',
      description:
          'Scan meals, drinks, packaged food, or menus. LENZO can identify dishes, likely ingredients, nutrition clues, and dietary notes.',
      featureIcons: [Icons.restaurant, Icons.no_food, Icons.local_dining],
      featureLabels: ['Dishes', 'Allergens', 'Ideas'],
    ),
    _OnboardingPage(
      icon: Icons.auto_stories_rounded,
      iconGradient: LinearGradient(
        colors: [
          LenzoTheme.booksColor,
          LenzoTheme.booksColor.withValues(alpha: 0.7),
        ],
      ),
      title: 'Discover Books',
      subtitle: 'Scan covers & pages instantly',
      description:
          'Photograph any book cover or page. Get the title, author, summary, ratings, and personalized recommendations.',
      featureIcons: [Icons.book, Icons.star, Icons.recommend],
      featureLabels: ['Identify', 'Rate', 'Recommend'],
    ),
    _OnboardingPage(
      icon: Icons.sticky_note_2_rounded,
      iconGradient: LinearGradient(
        colors: [
          LenzoTheme.notesColor,
          LenzoTheme.notesColor.withValues(alpha: 0.7),
        ],
      ),
      title: 'Smart Notes',
      subtitle: 'Extract & organize text',
      description:
          'Capture handwritten notes, whiteboards, or documents. LENZO extracts the text and provides smart summaries with key takeaways.',
      featureIcons: [Icons.text_fields, Icons.summarize, Icons.tag],
      featureLabels: ['Extract', 'Summarize', 'Tag'],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _bgAnimController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
    _bgAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _bgAnimController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _bgAnimController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefOnboardingComplete, true);
    if (mounted) {
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.of(context).size;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: Stack(
          children: [
            // ── Animated background ──
            AnimatedBuilder(
              animation: _bgAnim,
              builder: (context, child) {
                return Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(
                        -0.5 + _bgAnim.value * 1.0,
                        -0.8 + _bgAnim.value * 0.6,
                      ),
                      radius: 1.8,
                      colors: isDark
                          ? [
                              _getPageColor(
                                _currentPage,
                              ).withValues(alpha: 0.06),
                              LenzoTheme.darkBg,
                            ]
                          : [
                              _getPageColor(
                                _currentPage,
                              ).withValues(alpha: 0.08),
                              LenzoTheme.lightBg,
                            ],
                    ),
                  ),
                );
              },
            ),

            // ── Content ──
            SafeArea(
              child: Column(
                children: [
                  // Skip button
                  Align(
                    alignment: Alignment.topRight,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: TextButton(
                        onPressed: _completeOnboarding,
                        child: Text(
                          'Skip',
                          style: LenzoTheme.labelMedium.copyWith(
                            color: isDark
                                ? LenzoTheme.darkTextSecondary
                                : LenzoTheme.lightTextSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Page view
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      onPageChanged: (i) => setState(() => _currentPage = i),
                      itemCount: _pages.length,
                      itemBuilder: (context, index) {
                        return _buildPage(_pages[index], isDark, size);
                      },
                    ),
                  ),

                  // ── Page indicators ──
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        _pages.length,
                        (i) => AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: _currentPage == i ? 32 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            gradient: _currentPage == i
                                ? LenzoTheme.primaryGradient
                                : null,
                            color: _currentPage != i
                                ? (isDark
                                      ? LenzoTheme.darkBorder
                                      : LenzoTheme.lightBorder)
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // ── Next / Get Started button ──
                  Padding(
                    padding: const EdgeInsets.fromLTRB(28, 0, 28, 32),
                    child: SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(
                            LenzoTheme.radiusRound,
                          ),
                          gradient: LenzoTheme.primaryGradient,
                          boxShadow: [
                            BoxShadow(
                              color: LenzoTheme.primaryCyan.withValues(
                                alpha: 0.3,
                              ),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: () {
                            if (_currentPage < _pages.length - 1) {
                              _pageController.nextPage(
                                duration: const Duration(milliseconds: 400),
                                curve: Curves.easeInOut,
                              );
                            } else {
                              _completeOnboarding();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                LenzoTheme.radiusRound,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _currentPage < _pages.length - 1
                                    ? 'Next'
                                    : 'Get Started',
                                style: LenzoTheme.buttonText.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                _currentPage < _pages.length - 1
                                    ? Icons.arrow_forward_rounded
                                    : Icons.rocket_launch_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ],
                          ),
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

  Widget _buildPage(_OnboardingPage page, bool isDark, Size size) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // ── Icon ──
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: page.iconGradient,
              boxShadow: [
                BoxShadow(
                  color: _getPageColor(_currentPage).withValues(alpha: 0.3),
                  blurRadius: 24,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Icon(page.icon, size: 48, color: Colors.white),
          ),
          const SizedBox(height: 40),

          // ── Title ──
          Text(
            page.title,
            textAlign: TextAlign.center,
            style: LenzoTheme.headingLarge.copyWith(
              color: isDark
                  ? LenzoTheme.darkTextPrimary
                  : LenzoTheme.lightTextPrimary,
              fontSize: 28,
            ),
          ),
          const SizedBox(height: 8),

          // ── Subtitle ──
          ShaderMask(
            shaderCallback: (bounds) => page.iconGradient.createShader(bounds),
            child: Text(
              page.subtitle,
              textAlign: TextAlign.center,
              style: LenzoTheme.headingSmall.copyWith(color: Colors.white),
            ),
          ),
          const SizedBox(height: 20),

          // ── Description ──
          Text(
            page.description,
            textAlign: TextAlign.center,
            style: LenzoTheme.bodyMedium.copyWith(
              color: isDark
                  ? LenzoTheme.darkTextSecondary
                  : LenzoTheme.lightTextSecondary,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 36),

          // ── Feature chips ──
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              page.featureIcons.length,
              (i) => Container(
                margin: const EdgeInsets.symmetric(horizontal: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(LenzoTheme.radiusRound),
                  color: _getPageColor(_currentPage).withValues(alpha: 0.1),
                  border: Border.all(
                    color: _getPageColor(_currentPage).withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      page.featureIcons[i],
                      size: 16,
                      color: _getPageColor(_currentPage),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      page.featureLabels[i],
                      style: LenzoTheme.bodySmall.copyWith(
                        color: _getPageColor(_currentPage),
                        fontWeight: FontWeight.w600,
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

  Color _getPageColor(int page) {
    switch (page) {
      case 0:
        return LenzoTheme.primaryCyan;
      case 1:
        return LenzoTheme.generalColor;
      case 2:
        return LenzoTheme.natureColor;
      case 3:
        return LenzoTheme.foodColor;
      case 4:
        return LenzoTheme.booksColor;
      case 5:
        return LenzoTheme.notesColor;
      default:
        return LenzoTheme.primaryCyan;
    }
  }
}

class _OnboardingPage {
  final IconData icon;
  final Gradient iconGradient;
  final String title;
  final String subtitle;
  final String description;
  final List<IconData> featureIcons;
  final List<String> featureLabels;

  _OnboardingPage({
    required this.icon,
    required this.iconGradient,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.featureIcons,
    required this.featureLabels,
  });
}
