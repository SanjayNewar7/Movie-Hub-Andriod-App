import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:movie_hub/presentation/providers/theme_provider.dart';
import 'package:movie_hub/presentation/providers/favorite_provider.dart';
import 'package:movie_hub/data/services/local_storage_service.dart';
import 'package:movie_hub/data/services/movie_reminder_service.dart';
import 'package:movie_hub/data/services/device_inbox_service.dart';
import 'package:movie_hub/presentation/providers/movie_provider.dart';
import 'package:movie_hub/core/constants/app_colors.dart';
import 'package:movie_hub/presentation/screens/onboarding_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _contactEmail = 'sanjaynewar007@gmail.com';
  static const _playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.sanjaya.moviehub';
  static const _shareText =
      'Check out Movie Hub — the best way to discover and track movies! 🎬\n$_playStoreUrl';

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final primaryColor =
        isDarkMode ? AppColors.darkPrimary : AppColors.lightPrimary;

    return Scaffold(
      backgroundColor:
          isDarkMode ? const Color(0xFF0E0E0E) : const Color(0xFFF5F5F5),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 0,
            pinned: true,
            backgroundColor:
                isDarkMode ? const Color(0xFF0E0E0E) : const Color(0xFFF5F5F5),
            elevation: 0,
            title: Text(
              'Settings',
              style: TextStyle(
                fontFamily: 'DarkGrotesque',
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: isDarkMode ? Colors.white : Colors.black,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Column(
              children: [
                const SizedBox(height: 8),

                // ── Appearance ──────────────────────────────────────────────
                _SectionLabel(
                  label: 'APPEARANCE',
                  isDarkMode: isDarkMode,
                  alignLeft: true,
                ),
                _SettingsGroup(
                  isDarkMode: isDarkMode,
                  children: [
                    Consumer<ThemeProvider>(
                      builder: (context, themeProvider, _) {
                        return _SwitchTile(
                          icon: themeProvider.isDarkMode
                              ? Icons.dark_mode_rounded
                              : Icons.light_mode_rounded,
                          iconColor: themeProvider.isDarkMode
                              ? const Color(0xFF8B7CF6)
                              : const Color(0xFFF59E0B),
                          title: 'Dark Mode',
                          subtitle: themeProvider.isDarkMode
                              ? 'Dark theme is on'
                              : 'Light theme is on',
                          value: themeProvider.isDarkMode,
                          isDarkMode: isDarkMode,
                          primaryColor: primaryColor,
                          onChanged: (_) {
                            HapticFeedback.lightImpact();
                            themeProvider.toggleTheme();
                          },
                        );
                      },
                    ),
                    _Divider(),
                    ValueListenableBuilder<bool>(
                      valueListenable: MovieReminderService.instance.enabled,
                      builder: (context, remindersEnabled, _) => _SwitchTile(
                        icon: Icons.notifications_active_outlined,
                        iconColor: primaryColor,
                        title: 'Movie Reminders',
                        subtitle: 'A movie suggestion every 3 to 4 days',
                        value: remindersEnabled,
                        isDarkMode: isDarkMode,
                        primaryColor: primaryColor,
                        onChanged: (value) {
                          unawaited(MovieReminderService.instance.setEnabled(
                            value,
                            context.read<MovieProvider>().allMovies,
                          ));
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                _SectionLabel(
                  label: 'YOUR DEVICE',
                  isDarkMode: isDarkMode,
                  alignLeft: true,
                ),
                _SettingsGroup(
                  isDarkMode: isDarkMode,
                  children: [
                    ValueListenableBuilder<String?>(
                      valueListenable: DeviceInboxService.instance.username,
                      builder: (context, name, _) => _ActionTile(
                        icon: Icons.person_outline_rounded,
                        iconColor: primaryColor,
                        title: 'Your Movie Hub ID',
                        subtitle: name ?? 'Connecting to Movie Hub',
                        isDarkMode: isDarkMode,
                        onTap: null,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // ── Data Management ─────────────────────────────────────────
                _SectionLabel(
                  label: 'DATA MANAGEMENT',
                  isDarkMode: isDarkMode,
                  alignLeft: true,
                ),
                Consumer<FavoriteProvider>(
                  builder: (context, favProvider, _) {
                    final favCount = favProvider.favorites.length;
                    final watchCount = favProvider.watchlist.length;
                    return _SettingsGroup(
                      isDarkMode: isDarkMode,
                      children: [
                        _ActionTile(
                          icon: Icons.bookmark_remove_outlined,
                          iconColor: const Color(0xFFF97316),
                          title: 'Clear Watchlist',
                          subtitle: 'Remove all saved movies',
                          isDarkMode: isDarkMode,
                          onTap: watchCount == 0
                              ? null
                              : () => _showClearDialog(
                                    context,
                                    isDarkMode: isDarkMode,
                                    primaryColor: primaryColor,
                                    title: 'Clear Watchlist',
                                    message:
                                        'Remove all $watchCount movie${watchCount != 1 ? 's' : ''} from your watchlist?',
                                    confirmLabel: 'Clear',
                                    isDestructive: false,
                                    onConfirm: () {
                                      HapticFeedback.mediumImpact();
                                      favProvider.clearWatchlist();
                                      _showSnackbar(context,
                                          'Watchlist cleared', primaryColor);
                                    },
                                  ),
                        ),
                        _Divider(),
                        _ActionTile(
                          icon: Icons.heart_broken_outlined,
                          iconColor: const Color(0xFFEF4444),
                          title: 'Clear Favorites',
                          subtitle: 'Remove all liked movies',
                          isDarkMode: isDarkMode,
                          onTap: favCount == 0
                              ? null
                              : () => _showClearDialog(
                                    context,
                                    isDarkMode: isDarkMode,
                                    primaryColor: primaryColor,
                                    title: 'Clear Favorites',
                                    message:
                                        'Remove all $favCount movie${favCount != 1 ? 's' : ''} from your favorites?',
                                    confirmLabel: 'Clear',
                                    isDestructive: false,
                                    onConfirm: () {
                                      HapticFeedback.mediumImpact();
                                      favProvider.clearFavorites();
                                      _showSnackbar(context,
                                          'Favorites cleared', primaryColor);
                                    },
                                  ),
                        ),
                        _Divider(),
                        _ActionTile(
                          icon: Icons.delete_sweep_rounded,
                          iconColor: const Color(0xFFDC2626),
                          title: 'Clear All Data',
                          subtitle: 'Remove watchlist and favorites',
                          isDarkMode: isDarkMode,
                          onTap: (favCount + watchCount) == 0
                              ? null
                              : () => _showClearDialog(
                                    context,
                                    isDarkMode: isDarkMode,
                                    primaryColor: primaryColor,
                                    title: 'Clear All Data',
                                    message:
                                        'This will permanently remove all your saved movies. This action cannot be undone.',
                                    confirmLabel: 'Delete All',
                                    isDestructive: true,
                                    onConfirm: () {
                                      HapticFeedback.heavyImpact();
                                      favProvider.clearAll();
                                      _showSnackbar(context, 'All data cleared',
                                          primaryColor);
                                    },
                                  ),
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 24),

                // ── Information ─────────────────────────────────────────────
                _SectionLabel(
                  label: 'INFORMATION',
                  isDarkMode: isDarkMode,
                  alignLeft: true,
                ),
                _SettingsGroup(
                  isDarkMode: isDarkMode,
                  children: [
                    _ActionTile(
                      icon: Icons.quiz_outlined,
                      iconColor: const Color(0xFF3B82F6),
                      title: 'FAQ',
                      subtitle: 'Common questions answered',
                      isDarkMode: isDarkMode,
                      onTap: () =>
                          _showFAQSheet(context, isDarkMode, primaryColor),
                    ),
                    _Divider(),
                    _ActionTile(
                      icon: Icons.privacy_tip_outlined,
                      iconColor: const Color(0xFF8B5CF6),
                      title: 'Privacy Policy',
                      subtitle: 'How we handle your data',
                      isDarkMode: isDarkMode,
                      onTap: () =>
                          _showPrivacySheet(context, isDarkMode, primaryColor),
                    ),
                    _Divider(),
                    _ActionTile(
                      icon: Icons.info_outline_rounded,
                      iconColor: const Color(0xFF10B981),
                      title: 'About Movie Hub',
                      subtitle: 'Developer, licenses & credits',
                      isDarkMode: isDarkMode,
                      onTap: () =>
                          _showAboutSheet(context, isDarkMode, primaryColor),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // ── Share & Feedback ────────────────────────────────────────
                _SectionLabel(
                  label: 'SHARE & FEEDBACK',
                  isDarkMode: isDarkMode,
                  alignLeft: true,
                ),
                _SettingsGroup(
                  isDarkMode: isDarkMode,
                  children: [
                    _ActionTile(
                      icon: Icons.share_rounded,
                      iconColor: const Color(0xFF0EA5E9),
                      title: 'Share Movie Hub',
                      subtitle: 'Recommend to friends & family',
                      isDarkMode: isDarkMode,
                      onTap: () {
                        HapticFeedback.lightImpact();
                        Share.share(_shareText,
                            subject: 'Check out Movie Hub!');
                      },
                    ),
                    _Divider(),
                    _ActionTile(
                      icon: Icons.star_rounded,
                      iconColor: const Color(0xFFF59E0B),
                      title: 'Rate Our App',
                      subtitle: 'Enjoying the app? Leave a review',
                      isDarkMode: isDarkMode,
                      onTap: () async {
                        HapticFeedback.lightImpact();
                        final uri = Uri.parse(_playStoreUrl);
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(uri,
                              mode: LaunchMode.externalApplication);
                        } else {
                          if (context.mounted) {
                            _showSnackbar(context, 'Could not open Play Store',
                                primaryColor);
                          }
                        }
                      },
                    ),
                    _Divider(),
                    _ActionTile(
                      icon: Icons.mail_outline_rounded,
                      iconColor: const Color(0xFF10B981),
                      title: 'Contact Us',
                      subtitle: _contactEmail,
                      isDarkMode: isDarkMode,
                      onTap: () async {
                        HapticFeedback.lightImpact();
                        final uri = Uri(
                          scheme: 'mailto',
                          path: _contactEmail,
                          queryParameters: {'subject': 'Movie Hub — Feedback'},
                        );
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(uri);
                        } else {
                          await Clipboard.setData(
                              const ClipboardData(text: _contactEmail));
                          if (context.mounted) {
                            _showSnackbar(context, 'Email copied to clipboard',
                                primaryColor);
                          }
                        }
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // ── App Preferences ─────────────────────────────────────────
                _SectionLabel(
                  label: 'APP PREFERENCES',
                  isDarkMode: isDarkMode,
                  alignLeft: true,
                ),
                _SettingsGroup(
                  isDarkMode: isDarkMode,
                  children: [
                    _ActionTile(
                      icon: Icons.restart_alt_rounded,
                      iconColor: const Color(0xFF0EA5E9),
                      title: 'Reset Onboarding',
                      subtitle: 'View the welcome screens again',
                      isDarkMode: isDarkMode,
                      onTap: () => _showClearDialog(
                        context,
                        isDarkMode: isDarkMode,
                        primaryColor: primaryColor,
                        title: 'Reset Onboarding',
                        message:
                            'The onboarding screen will be shown the next time you open the app.',
                        confirmLabel: 'Reset',
                        isDestructive: false,
                        onConfirm: () async {
                          await LocalStorageService.setFirstTimeUser(true);
                          await LocalStorageService.setOnboardingComplete(
                              false);
                          if (context.mounted) {
                            Navigator.of(context).pushAndRemoveUntil(
                              MaterialPageRoute(
                                  builder: (_) => const OnboardingScreen()),
                              (route) => false,
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 40),

                _Footer(isDarkMode: isDarkMode),

                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Dialogs & Sheets ───────────────────────────────────────────────────────

  void _showClearDialog(
    BuildContext context, {
    required bool isDarkMode,
    required Color primaryColor,
    required String title,
    required String message,
    required String confirmLabel,
    required VoidCallback onConfirm,
    bool isDestructive = false,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDarkMode ? const Color(0xFF1C1C1E) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          title,
          style: TextStyle(
            fontFamily: 'DarkGrotesque',
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: isDarkMode ? Colors.white : Colors.black,
          ),
        ),
        content: Text(
          message,
          style: TextStyle(
            fontSize: 14,
            height: 1.5,
            color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    side: BorderSide(
                      color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!,
                    ),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                      color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    onConfirm();
                    Navigator.pop(ctx);
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    backgroundColor:
                        isDestructive ? const Color(0xFFEF4444) : primaryColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    confirmLabel,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showFAQSheet(
      BuildContext context, bool isDarkMode, Color primaryColor) {
    _showInfoSheet(
      context,
      isDarkMode: isDarkMode,
      primaryColor: primaryColor,
      title: 'Frequently Asked Questions',
      child: Column(
        children: [
          _FAQItem(
            q: 'How do I save movies to watchlist?',
            a: 'Tap the bookmark icon on any movie card or detail screen to add it to your watchlist.',
            isDarkMode: isDarkMode,
          ),
          _FAQItem(
            q: 'How do I add movies to favorites?',
            a: 'Tap the heart icon on any movie to mark it as a favorite.',
            isDarkMode: isDarkMode,
          ),
          _FAQItem(
            q: 'Can I watch movies offline?',
            a: 'Movies are streamed via YouTube and require an active internet connection.',
            isDarkMode: isDarkMode,
          ),
          _FAQItem(
            q: 'How does the rating system work?',
            a: 'Tap the stars on any movie card and select 1–5 stars. Ratings are aggregated anonymously from all users.',
            isDarkMode: isDarkMode,
          ),
          _FAQItem(
            q: 'How do I search for movies?',
            a: 'Use the search bar at the top of the home screen. You can also filter by genre or year using the filter button.',
            isDarkMode: isDarkMode,
          ),
          _FAQItem(
            q: 'Can I filter movies by genre?',
            a: 'Yes! Use the filter button on the home screen to browse movies by genre, year, or popularity.',
            isDarkMode: isDarkMode,
          ),
          _FAQItem(
            q: 'What does the 10-second skip do?',
            a: 'During video playback, double-tap the left side of the screen to rewind 10 seconds, or double-tap the right side to fast-forward 10 seconds.',
            isDarkMode: isDarkMode,
          ),
          _FAQItem(
            q: 'Can I change my selected genres?',
            a: 'You can reset onboarding in App Preferences to select new favorite genres.',
            isDarkMode: isDarkMode,
          ),
          _FAQItem(
            q: 'Is Movie Hub free?',
            a: 'Yes! Movie Hub is completely free. We don\'t have any paid features or subscriptions.',
            isDarkMode: isDarkMode,
          ),
          _FAQItem(
            q: 'How often are new movies added?',
            a: 'Our movie database is regularly updated with new releases and classic films.',
            isDarkMode: isDarkMode,
            isLast: true,
          ),
        ],
      ),
    );
  }

  void _showPrivacySheet(
      BuildContext context, bool isDarkMode, Color primaryColor) {
    _showInfoSheet(
      context,
      isDarkMode: isDarkMode,
      primaryColor: primaryColor,
      title: 'Privacy Policy',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Last updated: April 23, 2026',
            style: TextStyle(
              fontSize: 12,
              fontStyle: FontStyle.italic,
              color: isDarkMode ? Colors.grey[500] : Colors.grey[500],
            ),
          ),
          const SizedBox(height: 20),
          _PrivacySection(
            title: 'Introduction',
            body:
                'Movie Hub is committed to protecting your privacy. This policy explains how we handle your information.',
            isDarkMode: isDarkMode,
            primaryColor: primaryColor,
          ),
          _PrivacySection(
            title: 'Video Content',
            body:
                'All video content displayed in Movie Hub is embedded directly from official YouTube distributors using YouTube\'s official embedding API. We do not host, store, or redistribute any video content on our servers. All playback rights belong to the original content owners on YouTube. We fully comply with YouTube\'s Terms of Service and embedding policies.',
            isDarkMode: isDarkMode,
            primaryColor: primaryColor,
          ),
          _PrivacySection(
            title: 'Data We Store',
            body:
                'Movie Hub stores your genre preferences, watchlist, and watch history on your device. We assign a random Movie Hub username to this installation and send its app version, anonymous installation ID, activity duration, movie playback starts, and current favorites to our server. Movie issue reports and any details you type are also sent to our server. A private device token lets us deliver admin messages to your installation, and a private report receipt lets us notify only you when your report is resolved. We do not ask for your name, email, or phone number for analytics.',
            isDarkMode: isDarkMode,
            primaryColor: primaryColor,
          ),
          _PrivacySection(
            title: 'Third-Party Services',
            body:
                'We use YouTube API services to stream movie content. Please refer to YouTube\'s Terms of Service and Privacy Policy for details on how they handle data.',
            isDarkMode: isDarkMode,
            primaryColor: primaryColor,
          ),
          _PrivacySection(
            title: 'Ratings',
            body:
                'Star ratings you submit are anonymous — only the numerical value is stored. No user identity, device ID, or location is associated with your rating.',
            isDarkMode: isDarkMode,
            primaryColor: primaryColor,
          ),
          _PrivacySection(
            title: 'Data Sharing',
            body:
                'We do not sell or trade your data. The anonymous records described above are stored on our server to provide app analytics, support, and notifications.',
            isDarkMode: isDarkMode,
            primaryColor: primaryColor,
          ),
          _PrivacySection(
            title: 'Copyright & Content Ownership',
            body:
                'Movie Hub does not claim ownership of any video content. All movies and videos are the property of their respective copyright holders. We simply provide an organized interface to discover content that is publicly available on YouTube.',
            isDarkMode: isDarkMode,
            primaryColor: primaryColor,
          ),
          _PrivacySection(
            title: 'Children\'s Privacy',
            body:
                'Movie Hub does not knowingly collect any personal information from children under 13.',
            isDarkMode: isDarkMode,
            primaryColor: primaryColor,
          ),
          _PrivacySection(
            title: 'Your Rights',
            body:
                'You can clear all your data at any time from Settings > Data Management. This will permanently remove all locally stored preferences.',
            isDarkMode: isDarkMode,
            primaryColor: primaryColor,
          ),
          _PrivacySection(
            title: 'Changes to This Policy',
            body:
                'We may update this privacy policy from time to time. Any changes will be reflected in the app.',
            isDarkMode: isDarkMode,
            primaryColor: primaryColor,
          ),
          _PrivacySection(
            title: 'Contact',
            body:
                'For privacy concerns, reach out at sanjaynewar007@gmail.com.',
            isDarkMode: isDarkMode,
            primaryColor: primaryColor,
            isLast: true,
          ),
        ],
      ),
    );
  }

  void _showAboutSheet(
      BuildContext context, bool isDarkMode, Color primaryColor) {
    _showInfoSheet(
      context,
      isDarkMode: isDarkMode,
      primaryColor: primaryColor,
      title: 'About',
      child: Column(
        children: [
          // App Logo
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(24),
              border:
                  Border.all(color: primaryColor.withOpacity(0.25), width: 1),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset(
                'assets/icons/app_icon_white_color.png',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Icon(Icons.movie_rounded,
                      size: 45, color: primaryColor);
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Movie Hub',
            style: TextStyle(
              fontFamily: 'DarkGrotesque',
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: isDarkMode ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Your cinematic universe',
            style: TextStyle(
              fontFamily: 'DarkGrotesque',
              fontSize: 13,
              color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Version 1.0.8',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: primaryColor,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Container(
            decoration: BoxDecoration(
              color: isDarkMode
                  ? const Color(0xFF1C1C1E)
                  : const Color(0xFFF9F9F9),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDarkMode ? Colors.grey[800]! : Colors.grey[200]!,
                width: 0.5,
              ),
            ),
            child: Column(
              children: [
                _AboutRow(
                  label: 'Developer',
                  value: 'Sanjaya Rajbhandari',
                  isDarkMode: isDarkMode,
                ),
                Divider(
                    height: 1,
                    color: isDarkMode ? Colors.grey[800] : Colors.grey[200]),
                _AboutRow(
                  label: 'Contact',
                  value: 'sanjaynewar007@gmail.com',
                  isDarkMode: isDarkMode,
                  isEmail: true,
                  primaryColor: primaryColor,
                ),
                Divider(
                    height: 1,
                    color: isDarkMode ? Colors.grey[800] : Colors.grey[200]),
                _AboutRow(
                  label: 'License',
                  value: 'MIT License',
                  isDarkMode: isDarkMode,
                ),
                Divider(
                    height: 1,
                    color: isDarkMode ? Colors.grey[800] : Colors.grey[200]),
                _AboutRow(
                  label: 'Copyright',
                  value: '© 2026 Movie Hub',
                  isDarkMode: isDarkMode,
                ),
                Divider(
                    height: 1,
                    color: isDarkMode ? Colors.grey[800] : Colors.grey[200]),
                _AboutRow(
                  label: 'Content Source',
                  value: 'YouTube Embed API',
                  isDarkMode: isDarkMode,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'All video content is embedded from YouTube and remains the property of its respective owners.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: isDarkMode ? Colors.grey[500] : Colors.grey[500],
              height: 1.5,
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  void _showInfoSheet(
    BuildContext context, {
    required bool isDarkMode,
    required Color primaryColor,
    required String title,
    required Widget child,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.5,
        maxChildSize: 0.92,
        builder: (_, controller) => Container(
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF1C1C1E) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 4),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: isDarkMode ? Colors.grey[700] : Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontFamily: 'DarkGrotesque',
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: isDarkMode ? Colors.white : Colors.black,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color:
                              isDarkMode ? Colors.grey[800] : Colors.grey[100],
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color:
                              isDarkMode ? Colors.grey[300] : Colors.grey[700],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Divider(color: isDarkMode ? Colors.grey[800] : Colors.grey[200]),
              Expanded(
                child: ListView(
                  controller: controller,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: [child],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSnackbar(BuildContext context, String message, Color primaryColor) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text(message, style: const TextStyle(fontWeight: FontWeight.w500)),
        backgroundColor: primaryColor,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

// ── Reusable Widgets ───────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String label;
  final bool isDarkMode;
  final bool alignLeft;

  const _SectionLabel({
    required this.label,
    required this.isDarkMode,
    this.alignLeft = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Align(
        alignment: alignLeft ? Alignment.centerLeft : Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            color: isDarkMode ? Colors.grey[500] : Colors.grey[500],
          ),
        ),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  final bool isDarkMode;
  final List<Widget> children;
  const _SettingsGroup({required this.isDarkMode, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1C1C1E) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDarkMode ? 0.15 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(children: children),
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final bool isDarkMode;
  final Color primaryColor;
  final ValueChanged<bool> onChanged;

  const _SwitchTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.isDarkMode,
    required this.primaryColor,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: isDarkMode ? Colors.white : Colors.black87)),
                Text(subtitle,
                    style: TextStyle(
                        fontSize: 13,
                        color:
                            isDarkMode ? Colors.grey[500] : Colors.grey[500])),
              ],
            ),
          ),
          Switch.adaptive(
              value: value, onChanged: onChanged, activeColor: primaryColor),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool isDarkMode;
  final VoidCallback? onTap;

  const _ActionTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.isDarkMode,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDisabled = onTap == null;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Opacity(
          opacity: isDisabled ? 0.4 : 1.0,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: iconColor, size: 18),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color:
                                  isDarkMode ? Colors.white : Colors.black87)),
                      Text(subtitle,
                          style: TextStyle(
                              fontSize: 13,
                              color: isDarkMode
                                  ? Colors.grey[500]
                                  : Colors.grey[500])),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded,
                    size: 20,
                    color: isDarkMode ? Colors.grey[600] : Colors.grey[400]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, indent: 66, endIndent: 0);
}

class _FAQItem extends StatefulWidget {
  final String q;
  final String a;
  final bool isDarkMode;
  final bool isLast;

  const _FAQItem({
    required this.q,
    required this.a,
    required this.isDarkMode,
    this.isLast = false,
  });

  @override
  State<_FAQItem> createState() => _FAQItemState();
}

class _FAQItemState extends State<_FAQItem> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _expanded = !_expanded);
          },
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(widget.q,
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: widget.isDarkMode
                              ? Colors.white
                              : Colors.black87)),
                ),
                const SizedBox(width: 8),
                AnimatedRotation(
                  turns: _expanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(Icons.keyboard_arrow_down_rounded,
                      color: widget.isDarkMode
                          ? Colors.grey[500]
                          : Colors.grey[500]),
                ),
              ],
            ),
          ),
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox.shrink(),
          secondChild: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(widget.a,
                style: TextStyle(
                    fontSize: 14,
                    height: 1.6,
                    color: widget.isDarkMode
                        ? Colors.grey[400]
                        : Colors.grey[600])),
          ),
          crossFadeState:
              _expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 200),
        ),
        if (!widget.isLast)
          Divider(
              height: 1,
              color: widget.isDarkMode ? Colors.grey[800] : Colors.grey[200]),
      ],
    );
  }
}

class _PrivacySection extends StatelessWidget {
  final String title;
  final String body;
  final bool isDarkMode;
  final Color primaryColor;
  final bool isLast;

  const _PrivacySection({
    required this.title,
    required this.body,
    required this.isDarkMode,
    required this.primaryColor,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 3,
              height: 14,
              decoration: BoxDecoration(
                  color: primaryColor, borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(width: 8),
            Text(title,
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: isDarkMode ? Colors.white : Colors.black87)),
          ],
        ),
        const SizedBox(height: 8),
        Text(body,
            style: TextStyle(
                fontSize: 14,
                height: 1.65,
                color: isDarkMode ? Colors.grey[400] : Colors.grey[600])),
        if (!isLast) ...[
          const SizedBox(height: 20),
          Divider(color: isDarkMode ? Colors.grey[800] : Colors.grey[200]),
          const SizedBox(height: 20),
        ],
      ],
    );
  }
}

class _AboutRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isDarkMode;
  final bool isEmail;
  final Color? primaryColor;

  const _AboutRow({
    required this.label,
    required this.value,
    required this.isDarkMode,
    this.isEmail = false,
    this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 14,
                  color: isDarkMode ? Colors.grey[500] : Colors.grey[500])),
          Flexible(
            child: GestureDetector(
              onTap: isEmail
                  ? () async {
                      final uri = Uri(
                        scheme: 'mailto',
                        path: value,
                        queryParameters: {'subject': 'Movie Hub — Feedback'},
                      );
                      if (await canLaunchUrl(uri)) {
                        await launchUrl(uri);
                      } else {
                        await Clipboard.setData(ClipboardData(text: value));
                      }
                    }
                  : null,
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isEmail
                      ? (primaryColor ?? const Color(0xFF10B981))
                      : (isDarkMode ? Colors.white : Colors.black87),
                  decoration: isEmail ? TextDecoration.underline : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  final bool isDarkMode;
  const _Footer({required this.isDarkMode});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '© 2026 Movie Hub. All rights reserved.',
          style: TextStyle(
              fontSize: 13,
              color: isDarkMode ? Colors.grey[700] : Colors.grey[400]),
        ),
        const SizedBox(height: 4),
      ],
    );
  }
}
