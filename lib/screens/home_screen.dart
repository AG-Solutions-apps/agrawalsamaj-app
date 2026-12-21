import 'package:flutter/material.dart';

import '../models/event_model.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_components.dart';

class HomeScreen extends StatefulWidget {
  final SessionData session;
  final ApiService apiService;
  final Future<void> Function(int eventId) onEventRegistered;
  final VoidCallback onSessionExpired;

  const HomeScreen({
    super.key,
    required this.session,
    required this.apiService,
    required this.onEventRegistered,
    required this.onSessionExpired,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  EventsResponse? _eventsResponse;
  bool _isLoading = true;
  String? _errorMessage;
  final Set<int> _submittingEventIds = <int>{};

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await widget.apiService.fetchUpcomingEvents(
        widget.session.token,
      );
      if (!mounted) return;
      setState(() => _eventsResponse = result);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        widget.onSessionExpired();
        return;
      }
      setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleEventAction(EventModel event) async {
    if (_submittingEventIds.contains(event.id) ||
        widget.session.user.hasEventEntry(event.id)) {
      return;
    }

    setState(() => _submittingEventIds.add(event.id));

    try {
      final message = await widget.apiService.createEventEntry(
        token: widget.session.token,
        eventId: event.id,
      );
      await widget.onEventRegistered(event.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: AppColors.success,
          ),
        );
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        widget.onSessionExpired();
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: AppColors.error,
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _submittingEventIds.remove(event.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.session.user;
    final company = widget.session.company;
    final avatarUrl = widget.session.memberImageUrls.resolve(user.agrawalImage);
    final hasCustomAvatar = avatarUrl != null &&
        avatarUrl.isNotEmpty &&
        avatarUrl != widget.session.memberImageUrls.noImageUrl;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          company?.companyShort != null
              ? '${company!.companyShort} • Home'
              : (company?.companyName ?? 'Home'),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Events',
            onPressed: _isLoading ? null : _loadEvents,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadEvents,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            _WelcomeBanner(
              userName: user.name,
              photoUrl: hasCustomAvatar ? avatarUrl : null,
              memberId: user.userMid ?? user.numid?.toString(),
              verifyStatus: user.verifyStatus,
              area: user.area,
            ),
            const SizedBox(height: 24),
            SectionHeader(
              title: 'Upcoming Events',
              countLabel: _eventsResponse != null
                  ? '${_eventsResponse!.events.length} ${_eventsResponse!.events.length == 1 ? 'Event' : 'Events'}'
                  : null,
            ),
            const SizedBox(height: 14),
            if (_isLoading && _eventsResponse == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (_errorMessage != null && _eventsResponse == null)
              AppErrorState(
                message: _errorMessage!,
                onRetry: _loadEvents,
              )
            else if (_eventsResponse == null || _eventsResponse!.events.isEmpty)
              const AppEmptyState(
                icon: Icons.event_note_rounded,
                title: 'No upcoming events right now',
                subtitle: 'Pull down to refresh and check for new community events.',
              )
            else
              ..._eventsResponse!.events.map((event) {
                final imageUrl =
                    _eventsResponse!.imageUrls.resolve(event.eventImage);
                final isRegistered = user.hasEventEntry(event.id);
                final isSubmitting = _submittingEventIds.contains(event.id);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: _EventCard(
                    event: event,
                    imageUrl: imageUrl,
                    fallbackImageUrl: _eventsResponse!.imageUrls.noImageUrl,
                    isRegistered: isRegistered,
                    isSubmitting: isSubmitting,
                    onActionPressed: () => _handleEventAction(event),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _WelcomeBanner extends StatelessWidget {
  final String userName;
  final String? photoUrl;
  final String? memberId;
  final String? verifyStatus;
  final String? area;

  const _WelcomeBanner({
    required this.userName,
    this.photoUrl,
    this.memberId,
    this.verifyStatus,
    this.area,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryDark, AppColors.primary],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.14),
              border: Border.all(color: AppColors.accentLight, width: 2),
            ),
            child: ClipOval(
              child: photoUrl != null
                  ? Image.network(
                      photoUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _initialsText(),
                    )
                  : _initialsText(),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'NAMASTE',
                  style: AppTypography.body(
                    color: AppColors.accentLight,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  userName,
                  style: AppTypography.display(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                if (memberId != null || verifyStatus != null || area != null) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (memberId != null)
                        _BannerPill(label: 'MID: $memberId'),
                      if (verifyStatus != null)
                        _BannerPill(
                          label: verifyStatus!,
                          icon: Icons.verified_rounded,
                        ),
                      if (area != null)
                        _BannerPill(
                          label: area!,
                          icon: Icons.location_on_outlined,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _initialsText() {
    final parts = userName.trim().split(RegExp(r'\s+'));
    final initials = parts.length >= 2
        ? '${parts.first[0]}${parts.last[0]}'.toUpperCase()
        : (parts.isNotEmpty && parts.first.isNotEmpty
            ? parts.first[0].toUpperCase()
            : 'A');
    return Center(
      child: Text(
        initials,
        style: AppTypography.body(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _BannerPill extends StatelessWidget {
  final String label;
  final IconData? icon;

  const _BannerPill({required this.label, this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11.5, color: AppColors.accentLight),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTypography.body(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  final EventModel event;
  final String? imageUrl;
  final String? fallbackImageUrl;
  final bool isRegistered;
  final bool isSubmitting;
  final VoidCallback onActionPressed;

  const _EventCard({
    required this.event,
    this.imageUrl,
    this.fallbackImageUrl,
    required this.isRegistered,
    required this.isSubmitting,
    required this.onActionPressed,
  });

  @override
  Widget build(BuildContext context) {
    final buttonText = event.eventButtonText;
    final hasButtonText = buttonText != null && buttonText.isNotEmpty;
    final isDisabled = isRegistered || isSubmitting || !hasButtonText;

    return ElevatedSurfaceCard(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _EventImageBanner(
            imageUrl: imageUrl,
            fallbackImageUrl: fallbackImageUrl,
            eventTypes: event.eventTypesList,
            isRegistered: isRegistered,
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.eventName,
                  style: AppTypography.display(
                    fontSize: 19.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    height: 1.25,
                  ),
                ),
                if (event.eventDes != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    event.eventDes!,
                    style: AppTypography.body(
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
                if (event.eventDate != null ||
                    event.eventTime != null ||
                    event.eventAddress != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceTinted,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        if (event.eventDate != null || event.eventTime != null)
                          _EventMetaRow(
                            icon: Icons.calendar_month_rounded,
                            text: _formatDateTime(
                              event.eventDate,
                              event.eventTime,
                            ),
                          ),
                        if ((event.eventDate != null ||
                                event.eventTime != null) &&
                            event.eventAddress != null)
                          const Divider(height: 16),
                        if (event.eventAddress != null)
                          _EventMetaRow(
                            icon: Icons.location_on_outlined,
                            text: event.eventAddress!,
                          ),
                      ],
                    ),
                  ),
                ],
                if (hasButtonText) ...[
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    key: Key('event_action_${event.id}'),
                    onPressed: isDisabled ? null : onActionPressed,
                    icon: isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Icon(
                            isRegistered
                                ? Icons.check_circle_rounded
                                : Icons.arrow_forward_rounded,
                            size: 18,
                          ),
                    label: Text(
                      isRegistered ? '$buttonText • Registered' : buttonText,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(String? rawDate, String? rawTime) {
    final parts = <String>[];
    if (rawDate != null && rawDate.isNotEmpty) {
      parts.add(_formatDate(rawDate));
    }
    if (rawTime != null && rawTime.isNotEmpty) {
      parts.add(_formatTime(rawTime));
    }
    return parts.join('  •  ');
  }

  String _formatDate(String raw) {
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
  }

  String _formatTime(String raw) {
    final pieces = raw.split(':');
    if (pieces.length < 2) return raw;
    final hour24 = int.tryParse(pieces[0]);
    final minute = int.tryParse(pieces[1]);
    if (hour24 == null || minute == null) return raw;
    final suffix = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    return '$hour12:${minute.toString().padLeft(2, '0')} $suffix';
  }
}

class _EventImageBanner extends StatelessWidget {
  final String? imageUrl;
  final String? fallbackImageUrl;
  final List<String> eventTypes;
  final bool isRegistered;

  const _EventImageBanner({
    this.imageUrl,
    this.fallbackImageUrl,
    required this.eventTypes,
    required this.isRegistered,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 188,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (imageUrl != null && imageUrl!.isNotEmpty)
            Image.network(
              imageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _fallbackOrPlaceholder(),
            )
          else
            _fallbackOrPlaceholder(),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.35),
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.28),
                ],
              ),
            ),
          ),
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Wrap(
                  spacing: 6,
                  children: eventTypes
                      .map(
                        (type) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Text(
                            type.toUpperCase(),
                            style: AppTypography.body(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                if (isRegistered)
                  const StatusPill(
                    label: 'REGISTERED',
                    icon: Icons.check_circle_rounded,
                    background: AppColors.success,
                    foreground: Colors.white,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallbackOrPlaceholder() {
    if (fallbackImageUrl != null &&
        fallbackImageUrl!.isNotEmpty &&
        fallbackImageUrl != imageUrl) {
      return Image.network(
        fallbackImageUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _styledPlaceholder(),
      );
    }
    return _styledPlaceholder();
  }

  Widget _styledPlaceholder() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryLight, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Center(
        child: Icon(
          Icons.event_available_rounded,
          color: Colors.white70,
          size: 54,
        ),
      ),
    );
  }
}

class _EventMetaRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _EventMetaRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: AppTypography.body(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}
