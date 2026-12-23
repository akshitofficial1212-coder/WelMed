import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../services/notification_service.dart';

/// Maps each [WelMedNotificationType] to its corresponding [IconData].
IconData _iconForType(WelMedNotificationType type) {
  return switch (type) {
    WelMedNotificationType.doseReminderUpcoming => Icons.alarm,
    WelMedNotificationType.doseReminderDue => Icons.medication,
    WelMedNotificationType.lateDoseEscalation => Icons.warning_amber_rounded,
    WelMedNotificationType.feelingCheckIn => Icons.mood,
    WelMedNotificationType.dailySummary => Icons.summarize,
    WelMedNotificationType.weeklySummary => Icons.analytics,
    WelMedNotificationType.streakMilestone => Icons.emoji_events,
    WelMedNotificationType.courseRefillAlert => Icons.local_pharmacy,
    WelMedNotificationType.googleReviewPrompt => Icons.star,
    WelMedNotificationType.reengagementInactivity => Icons.waving_hand,
  };
}

/// Returns the banner background colour for the given [type].
Color _backgroundForType(WelMedNotificationType type) {
  return switch (type) {
    WelMedNotificationType.doseReminderDue ||
    WelMedNotificationType.lateDoseEscalation =>
      WelMedTheme.statusLate,
    WelMedNotificationType.streakMilestone => WelMedTheme.statusTaken,
    WelMedNotificationType.dailySummary ||
    WelMedNotificationType.weeklySummary =>
      WelMedTheme.tertiaryTeal,
    _ => WelMedTheme.primaryMaroon,
  };
}

/// Manages the lifecycle of in-app notification banners shown as overlay
/// entries that float above all other content.
class NotificationBannerManager {
  NotificationBannerManager._();

  static OverlayEntry? _currentEntry;
  static _NotificationBannerOverlayState? _currentState;

  /// Shows a notification banner that slides down from the top of the screen.
  ///
  /// Any previously visible banner is dismissed before the new one appears.
  static void show(
    BuildContext context, {
    required String title,
    required String message,
    required WelMedNotificationType type,
    VoidCallback? onView,
    Duration autoDismiss = const Duration(seconds: 6),
  }) {
    dismiss();

    final overlay = Overlay.of(context);
    late final OverlayEntry entry;

    entry = OverlayEntry(
      builder: (context) => _NotificationBannerOverlay(
        title: title,
        message: message,
        type: type,
        onView: onView,
        autoDismissDuration: autoDismiss,
        onDismissed: () {
          _removeEntry(entry);
        },
        onStateCreated: (state) {
          _currentState = state;
        },
      ),
    );

    _currentEntry = entry;
    overlay.insert(entry);
  }

  /// Dismisses any currently visible banner with a fade-out animation.
  static void dismiss() {
    _currentState?.animateDismiss();
    _currentState = null;
  }

  static void _removeEntry(OverlayEntry entry) {
    if (_currentEntry == entry) {
      _currentEntry = null;
      _currentState = null;
    }
    entry.remove();
  }
}

// ---------------------------------------------------------------------------
// Internal overlay widget
// ---------------------------------------------------------------------------

class _NotificationBannerOverlay extends StatefulWidget {
  const _NotificationBannerOverlay({
    required this.title,
    required this.message,
    required this.type,
    required this.autoDismissDuration,
    required this.onDismissed,
    required this.onStateCreated,
    this.onView,
  });

  final String title;
  final String message;
  final WelMedNotificationType type;
  final VoidCallback? onView;
  final Duration autoDismissDuration;
  final VoidCallback onDismissed;
  final ValueChanged<_NotificationBannerOverlayState> onStateCreated;

  @override
  State<_NotificationBannerOverlay> createState() =>
      _NotificationBannerOverlayState();
}

class _NotificationBannerOverlayState
    extends State<_NotificationBannerOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _slideController;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;

  bool _expanded = false;
  bool _dismissed = false;
  Timer? _autoDismissTimer;
  Duration _remainingAutoDismiss = Duration.zero;

  @override
  void initState() {
    super.initState();

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeIn),
    );

    _slideController.forward();
    _startAutoDismiss(widget.autoDismissDuration);

    widget.onStateCreated(this);
  }

  @override
  void dispose() {
    _autoDismissTimer?.cancel();
    _slideController.dispose();
    super.dispose();
  }

  // ---- Auto-dismiss timer management ----

  void _startAutoDismiss(Duration duration) {
    _remainingAutoDismiss = duration;
    _autoDismissTimer?.cancel();
    _autoDismissTimer = Timer(duration, animateDismiss);
  }

  void _pauseAutoDismiss() {
    _autoDismissTimer?.cancel();
    _autoDismissTimer = null;
    // _remainingAutoDismiss retains whatever was left when the timer was
    // started; a more precise implementation could track elapsed time, but
    // for a 6-second window this is sufficient.
  }

  void _resumeAutoDismiss() {
    _startAutoDismiss(_remainingAutoDismiss);
  }

  // ---- Public dismiss entry-point ----

  /// Triggers the reverse (slide-out + fade) animation and then removes the
  /// overlay entry via the [onDismissed] callback.
  void animateDismiss() {
    if (_dismissed) return;
    _dismissed = true;
    _autoDismissTimer?.cancel();
    _slideController.reverse().then((_) {
      if (mounted) widget.onDismissed();
    });
  }

  // ---- Expand / collapse ----

  void _toggleExpanded() {
    setState(() {
      _expanded = !_expanded;
      if (_expanded) {
        _pauseAutoDismiss();
      } else {
        _resumeAutoDismiss();
      }
    });
  }

  // ---- Build ----

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final backgroundColor = _backgroundForType(widget.type);
    final icon = _iconForType(widget.type);

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Padding(
            padding: EdgeInsets.only(top: topPadding),
            child: Material(
              color: Colors.transparent,
              child: Container(
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 8,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Left accent stripe
                    Container(
                      width: 4,
                      constraints: const BoxConstraints(minHeight: 64),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.4),
                        borderRadius: const BorderRadius.only(
                          bottomLeft: Radius.circular(16),
                        ),
                      ),
                    ),
                    // Icon
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 12,
                        top: 14,
                        bottom: 14,
                      ),
                      child: Icon(icon, color: Colors.white, size: 28),
                    ),
                    // Title + body
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            AnimatedSize(
                              duration: const Duration(milliseconds: 200),
                              alignment: Alignment.topCenter,
                              curve: Curves.easeInOut,
                              child: Text(
                                widget.message,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 13,
                                  height: 1.3,
                                ),
                                maxLines: _expanded ? null : 1,
                                overflow: _expanded
                                    ? TextOverflow.visible
                                    : TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Action buttons column
                    Padding(
                      padding: const EdgeInsets.only(right: 4, top: 4),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Close button
                          _BannerIconButton(
                            icon: Icons.close,
                            onPressed: animateDismiss,
                            tooltip: 'Dismiss',
                          ),
                          // Expand / collapse chevron
                          _BannerIconButton(
                            icon: _expanded
                                ? Icons.expand_less
                                : Icons.expand_more,
                            onPressed: _toggleExpanded,
                            tooltip:
                                _expanded ? 'Show less' : 'Show more',
                          ),
                          // VIEW button
                          if (widget.onView != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: TextButton(
                                onPressed: () {
                                  animateDismiss();
                                  widget.onView?.call();
                                },
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 0,
                                  ),
                                  minimumSize: const Size(48, 32),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  textStyle: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                child: const Text('VIEW'),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Small helper icon button used inside the banner
// ---------------------------------------------------------------------------

class _BannerIconButton extends StatelessWidget {
  const _BannerIconButton({
    required this.icon,
    required this.onPressed,
    required this.tooltip,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, color: Colors.white, size: 20),
      onPressed: onPressed,
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      splashRadius: 18,
    );
  }
}
