import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:movie_hub/core/constants/app_colors.dart';
import 'package:movie_hub/data/models/movie_model.dart';
import 'package:movie_hub/data/services/movie_feedback_service.dart';

class ReportMovieDialog extends StatefulWidget {
  const ReportMovieDialog({super.key, required this.movie});

  final MovieModel movie;

  @override
  State<ReportMovieDialog> createState() => _ReportMovieDialogState();
}

class _ReportMovieDialogState extends State<ReportMovieDialog> {
  static const reasons = <String, String>{
    'title_mismatch': 'Title and movie are different',
    'not_playing': 'Movie is not playing',
    'lagging': 'Movie lagged',
    'wrong_thumbnail': 'Wrong poster or thumbnail',
    'other': 'Other',
  };

  final _detail = TextEditingController();
  String? _reason;
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    _detail.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_reason == null ||
        (_reason == 'other' && _detail.text.trim().isEmpty)) {
      setState(() => _error = _reason == null
          ? 'Choose a reason to continue.'
          : 'Please describe the issue.');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await MovieFeedbackService.sendReport(
        movieId: widget.movie.id,
        type: _reason!,
        detail: _reason == 'other' ? _detail.text : '',
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _sending = false;
          _error = 'Could not send your report. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = dark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final foreground = dark ? Colors.white : const Color(0xFF172019);
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 430),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              color: (dark ? const Color(0xFF15211B) : Colors.white)
                  .withValues(alpha: dark ? 0.87 : 0.92),
              border: Border.all(color: accent.withValues(alpha: 0.32)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: dark ? 0.35 : 0.12),
                  blurRadius: 30,
                )
              ],
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(Icons.flag_outlined, color: accent),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text('Report this movie',
                            style: TextStyle(
                                color: foreground,
                                fontSize: 20,
                                fontWeight: FontWeight.w700))),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: _sending ? null : () => Navigator.pop(context),
                      icon: Icon(Icons.close_rounded, color: foreground),
                    ),
                  ]),
                  const SizedBox(height: 7),
                  Text(widget.movie.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style:
                          TextStyle(color: foreground.withValues(alpha: 0.65))),
                  const SizedBox(height: 16),
                  ...reasons.entries.map((entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: Material(
                          color: _reason == entry.key
                              ? accent.withValues(alpha: 0.13)
                              : foreground.withValues(alpha: 0.045),
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: _sending
                                ? null
                                : () => setState(() {
                                      _reason = entry.key;
                                      _error = null;
                                    }),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 12),
                              child: Row(children: [
                                Icon(
                                    _reason == entry.key
                                        ? Icons.radio_button_checked
                                        : Icons.radio_button_off,
                                    size: 21,
                                    color: _reason == entry.key
                                        ? accent
                                        : foreground.withValues(alpha: 0.5)),
                                const SizedBox(width: 12),
                                Expanded(
                                    child: Text(entry.value,
                                        style: TextStyle(
                                            color: foreground,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500))),
                              ]),
                            ),
                          ),
                        ),
                      )),
                  if (_reason == 'other') ...[
                    const SizedBox(height: 5),
                    TextField(
                      controller: _detail,
                      enabled: !_sending,
                      maxLength: 500,
                      maxLines: 3,
                      style: TextStyle(color: foreground),
                      decoration: InputDecoration(
                        hintText: 'Describe what happened…',
                        filled: true,
                        fillColor: foreground.withValues(alpha: 0.05),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14)),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: accent),
                        ),
                      ),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!,
                        style: const TextStyle(
                            color: Colors.redAccent, fontSize: 13)),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _sending ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: dark ? Colors.black : Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: _sending
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Send report'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
