import 'package:flutter/material.dart';

import '../models/company_model.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';
import 'main_navigation_screen.dart';

class SplashScreen extends StatefulWidget {
  final ApiService apiService;
  final SessionService sessionService;
  final Duration splashDuration;

  const SplashScreen({
    super.key,
    required this.apiService,
    required this.sessionService,
    this.splashDuration = const Duration(milliseconds: 1600),
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  late final Animation<Offset> _slideAnimation;
  CompanyModel? _cachedCompany;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scaleAnimation = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _controller.forward();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final sessionFuture = widget.sessionService.loadSession().then((session) {
      if (mounted && session?.company != null) {
        setState(() => _cachedCompany = session!.company);
      }
      return session;
    });

    final results = await Future.wait<dynamic>([
      sessionFuture,
      Future<void>.delayed(widget.splashDuration),
    ]);

    if (!mounted) return;
    final session = results[0] as SessionData?;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => session != null
            ? MainNavigationScreen(
                initialSession: session,
                apiService: widget.apiService,
                sessionService: widget.sessionService,
              )
            : LoginScreen(
                apiService: widget.apiService,
                sessionService: widget.sessionService,
              ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shortName = _cachedCompany?.companyShort;
    final orgName = _cachedCompany?.companyName ?? 'Community Portal';

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.primaryDark,
              AppColors.primary,
              Color(0xFF8A2232),
            ],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -70,
              right: -70,
              child: _OrnamentalRing(size: 240, opacity: 0.08),
            ),
            Positioned(
              bottom: -90,
              left: -60,
              child: _OrnamentalRing(size: 260, opacity: 0.06),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  children: [
                    const Spacer(),
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: SlideTransition(
                        position: _slideAnimation,
                        child: ScaleTransition(
                          scale: _scaleAnimation,
                          child: Column(
                            children: [
                              Container(
                                width: 122,
                                height: 122,
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.accentLight.withValues(alpha: 0.45),
                                    width: 1.5,
                                  ),
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.accent,
                                      width: 2.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.28),
                                        blurRadius: 28,
                                        offset: const Offset(0, 12),
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: shortName != null && shortName.isNotEmpty
                                        ? Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.temple_hindu_rounded,
                                                color: AppColors.primary,
                                                size: 38,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                shortName,
                                                style: AppTypography.body(
                                                  color: AppColors.primary,
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 16,
                                                  letterSpacing: 1.6,
                                                ),
                                              ),
                                            ],
                                          )
                                        : const Icon(
                                            Icons.temple_hindu_rounded,
                                            color: AppColors.primary,
                                            size: 48,
                                          ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 28),
                              Text(
                                orgName,
                                textAlign: TextAlign.center,
                                style: AppTypography.display(
                                  color: Colors.white,
                                  fontSize: 25,
                                  fontWeight: FontWeight.w700,
                                  height: 1.25,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                width: 44,
                                height: 2.5,
                                decoration: BoxDecoration(
                                  color: AppColors.accentLight,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppColors.accentLight,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Preparing your portal',
                            style: AppTypography.body(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 36),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrnamentalRing extends StatelessWidget {
  final double size;
  final double opacity;

  const _OrnamentalRing({required this.size, required this.opacity});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.accentLight.withValues(alpha: opacity),
          width: 22,
        ),
      ),
    );
  }
}
