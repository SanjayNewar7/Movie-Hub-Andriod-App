import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:movie_hub/presentation/providers/onboarding_provider.dart';
import 'package:movie_hub/core/constants/app_colors.dart';
import 'package:movie_hub/presentation/screens/main_navigation_screen.dart';

class OnboardingQuestion {
  final String title;
  final List<String> options;

  const OnboardingQuestion({
    required this.title,
    required this.options,
  });
}

class OnboardingConfig {
  static final List<OnboardingQuestion> questions = [
    OnboardingQuestion(
      title: 'Pick your favorite genres',
      options: [
        'Sci-Fi', 'Comedy', 'Documentary', 'South Indian',
        'Nepali', 'Action', 'Drama', 'Romance', 'Horror',
        'Thriller', 'Animation', 'Anime', 'Adventure', 'Fantasy',
        'Mystery', 'Crime', 'Biography', 'History', 'War',
        'Western', 'Musical', 'Family', 'Sport', 'Film-Noir',
        'Short', 'Talk-Show', 'Game-Show',
        'News', 'Adult', 'Lifestyle'
      ].take(30).toList(),
    ),
  ];
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.lightPrimary.withOpacity(0.1),
              AppColors.lightPrimary.withOpacity(0.05),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (index) {
                    setState(() {
                      _currentPage = index;
                    });
                  },
                  itemCount: OnboardingConfig.questions.length,
                  itemBuilder: (context, index) {
                    return _buildQuestionPage(
                      OnboardingConfig.questions[index],
                      index,
                    );
                  },
                ),
              ),
              _buildBottomNavigation(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        children: [
          // Slightly lighter than lightPrimary, slightly darker than lightSecondary
          const Text(
            'Discover Your Next',
            style: TextStyle(
              fontFamily: 'DarkGrotesque',
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Color(0xFF388E3C), // one shade lighter than #2E7D32
            ),
          ),
          // Deepest green — the anchor/accent line
          Text(
            'Favorite Movie',
            style: TextStyle(
              fontFamily: 'DarkGrotesque',
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: AppColors.lightPrimary, // #2E7D32 — darkest
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionPage(OnboardingQuestion question, int pageIndex) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question.title,
            style: const TextStyle(
              fontFamily: 'DarkGrotesque',
              fontSize: 24,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Choose at least 3 to get started',
            style: TextStyle(
              fontFamily: 'DarkGrotesque',
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: Consumer<OnboardingProvider>(
              builder: (context, provider, child) {
                return GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 1.5,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: question.options.length,
                  itemBuilder: (context, index) {
                    final option = question.options[index];
                    final isSelected = provider.isGenreSelected(option);

                    return _buildGenreCard(
                      option,
                      isSelected,
                          () => provider.toggleGenre(option),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGenreCard(String genre, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isSelected
                ? [AppColors.lightPrimary, AppColors.lightSecondary]
                : [Colors.grey.shade200, Colors.grey.shade100],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: isSelected
              ? [
            BoxShadow(
              color: AppColors.lightPrimary.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ]
              : null,
          border: Border.all(
            color: isSelected ? Colors.transparent : Colors.grey.shade300,
            width: 1,
          ),
        ),
        child: Center(
          child: Text(
            genre,
            style: TextStyle(
              fontFamily: 'DarkGrotesque',
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigation() {
    return Consumer<OnboardingProvider>(
      builder: (context, provider, child) {
        final count = provider.selectedGenres.length;
        final ready = count >= 3;

        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Progress bar ──────────────────────────────────────────
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: (count / 10).clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: Colors.grey.shade200,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppColors.lightPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // ── Count chip ────────────────────────────────────────────
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  // Always has a solid fill so text never disappears
                  color: ready
                      ? AppColors.lightPrimary.withOpacity(0.1)
                      : const Color(0xFFE8E8E8),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: ready
                        ? AppColors.lightPrimary.withOpacity(0.4)
                        : const Color(0xFFCCCCCC),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      ready
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 14,
                      color: ready
                          ? AppColors.lightPrimary
                          : const Color(0xFF666666),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      count == 0
                          ? 'Pick at least 3 genres to start'
                          : ready
                          ? '$count genres selected  ✓'
                          : '$count selected — ${3 - count} more needed',
                      style: TextStyle(
                        fontFamily: 'DarkGrotesque',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        // Always #333 or darker — never grey-on-white
                        color: ready
                            ? AppColors.lightPrimary
                            : const Color(0xFF333333),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ── CTA button — two distinct states via AnimatedSwitcher ─
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, anim) =>
                    FadeTransition(opacity: anim, child: child),
                child: ready
                // ENABLED — filled green ──────────────────────────
                    ? SizedBox(
                  key: const ValueKey('enabled'),
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: provider.isLoading
                        ? null
                        : () async {
                      await provider.completeOnboarding();
                      if (context.mounted) {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                            const MainNavigationScreen(),
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.lightPrimary,
                      foregroundColor: Colors.white,
                      elevation: 4,
                      shadowColor:
                      AppColors.lightPrimary.withOpacity(0.35),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: provider.isLoading
                        ? const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor:
                        AlwaysStoppedAnimation<Color>(
                            Colors.white),
                      ),
                    )
                        : const Row(
                      mainAxisAlignment:
                      MainAxisAlignment.center,
                      children: [
                        Text(
                          'Start Exploring',
                          style: TextStyle(
                            fontFamily: 'DarkGrotesque',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded,
                            size: 20),
                      ],
                    ),
                  ),
                )
                // DISABLED — solid grey, always readable ──────────
                    : SizedBox(
                  key: const ValueKey('disabled'),
                  width: double.infinity,
                  height: 56,
                  child: DecoratedBox(
                    // Use DecoratedBox so we full-control the fill
                    // colour without fighting Flutter's disabled
                    // colour theming on OutlinedButton.
                    decoration: BoxDecoration(
                      color: const Color(0xFFDEDEDE),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFBBBBBB),
                        width: 1.5,
                      ),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: null, // intentionally disabled
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.lock_outline_rounded,
                              size: 18,
                              color: Color(0xFF444444),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              count == 0
                                  ? 'Select 3 genres to continue'
                                  : 'Select ${3 - count} more to continue',
                              style: const TextStyle(
                                fontFamily: 'DarkGrotesque',
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                // Hard dark — 0xFFDEDEDE bg = WCAG pass
                                color: Color(0xFF333333),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}