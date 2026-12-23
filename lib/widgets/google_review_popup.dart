import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/storage_service.dart';

/// Shows a Google Review prompt when the patient's doctor has provided
/// a review URL and the prompt has not been shown before.
class GoogleReviewPopup {
  /// Call after a successful dose log. Shows the review dialog once if
  /// all conditions are met (review URL present, not yet shown).
  static Future<void> checkAndShow(
      BuildContext context, StorageService storage) async {
    final reviewUrl = storage.patient.googleReviewUrl;
    if (reviewUrl.isEmpty) return;
    if (storage.reviewPromptShown) return;

    await storage.markReviewPromptShown();

    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => _GoogleReviewDialog(reviewUrl: reviewUrl),
    );
  }
}

class _GoogleReviewDialog extends StatelessWidget {
  final String reviewUrl;
  const _GoogleReviewDialog({required this.reviewUrl});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        'Enjoying WelMed?',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      content: const Text(
        'Help your doctor\'s clinic by leaving a quick Google review. '
        'It only takes 30 seconds and means a lot!',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Maybe Later'),
        ),
        FilledButton(
          onPressed: () async {
            Navigator.of(context).pop();
            final uri = Uri.tryParse(reviewUrl);
            if (uri != null && await canLaunchUrl(uri)) {
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            }
          },
          child: const Text('Leave a Review'),
        ),
      ],
    );
  }
}
