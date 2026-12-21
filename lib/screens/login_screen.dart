import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/company_model.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_components.dart';
import 'main_navigation_screen.dart';

class LoginScreen extends StatefulWidget {
  final ApiService apiService;
  final SessionService sessionService;

  const LoginScreen({
    super.key,
    required this.apiService,
    required this.sessionService,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _mobileController = TextEditingController();
  final _otpController = TextEditingController();

  bool _otpSent = false;
  bool _isLoading = false;
  bool _acceptedPolicies = false;
  String? _errorMessage;
  String? _infoMessage;
  String _expectedOtp = '';
  String _passwordData = '';
  CompanyModel? _company;

  late final TapGestureRecognizer _privacyTapRecognizer;
  late final TapGestureRecognizer _termsTapRecognizer;

  @override
  void initState() {
    super.initState();
    _privacyTapRecognizer = TapGestureRecognizer()
      ..onTap = () => _showPolicySheet(
            title: 'Privacy Policy',
            content:
                'Your mobile number, profile, family details, and event registrations are used solely to provide community portal services and verify your membership. Data is transmitted securely to our authorized server and never sold to third parties.',
          );
    _termsTapRecognizer = TapGestureRecognizer()
      ..onTap = () => _showPolicySheet(
            title: 'Terms & Conditions',
            content:
                'By signing in, you confirm that your registered membership details are accurate and agree to use community directories, committee contacts, and event registration features responsibly for authorized community purposes.',
          );
  }

  @override
  void dispose() {
    _mobileController.dispose();
    _otpController.dispose();
    _privacyTapRecognizer.dispose();
    _termsTapRecognizer.dispose();
    super.dispose();
  }

  void _showPolicySheet({required String title, required String content}) {
    final orgLabel = _company?.companyName ?? 'Community Portal';
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: AppTypography.display(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                orgLabel,
                style: AppTypography.body(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                content,
                style: AppTypography.body(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _sendOtp() async {
    if (!_acceptedPolicies) {
      setState(() {
        _errorMessage =
            'Please accept the Privacy Policy and Terms & Conditions to continue.';
        _infoMessage = null;
      });
      return;
    }

    final mobile = _mobileController.text.trim();
    if (!RegExp(r'^\d{10}$').hasMatch(mobile)) {
      setState(() {
        _errorMessage = 'Please enter a valid 10-digit mobile number.';
        _infoMessage = null;
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _infoMessage = null;
    });

    try {
      final result = await widget.apiService.checkMobile(mobile);
      if (!mounted) return;

      if (result.otp.isEmpty || result.passwordData.isEmpty) {
        setState(() {
          _errorMessage = 'Unable to verify mobile credentials. Please try again.';
        });
        return;
      }

      setState(() {
        _otpSent = true;
        _expectedOtp = result.otp;
        _passwordData = result.passwordData;
        _company = result.company;
        _infoMessage = result.message;
        _otpController.clear();
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _verifyOtpAndLogin() async {
    if (!_acceptedPolicies) {
      setState(() {
        _errorMessage =
            'Please accept the Privacy Policy and Terms & Conditions to continue.';
      });
      return;
    }

    final enteredOtp = _otpController.text.trim();
    if (enteredOtp.isEmpty) {
      setState(() => _errorMessage = 'Please enter the OTP sent to your mobile.');
      return;
    }

    if (enteredOtp != _expectedOtp) {
      setState(() => _errorMessage = 'Incorrect OTP. Please verify and try again.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final deviceId = await widget.sessionService.getDeviceId();
      final loginResult = await widget.apiService.login(
        mobile: _mobileController.text.trim(),
        password: _passwordData,
        deviceId: deviceId,
      );

      final session = SessionData(
        token: loginResult.token,
        user: loginResult.user,
        company: loginResult.company ?? _company,
        memberImageUrls: loginResult.memberImageUrls,
      );
      await widget.sessionService.saveSession(session);

      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => MainNavigationScreen(
            initialSession: session,
            apiService: widget.apiService,
            sessionService: widget.sessionService,
          ),
        ),
        (route) => false,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _resetMobileStep() {
    setState(() {
      _otpSent = false;
      _expectedOtp = '';
      _passwordData = '';
      _errorMessage = null;
      _infoMessage = null;
      _otpController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final orgName = _company?.companyName;
    final orgShort = _company?.companyShort;

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: EdgeInsets.fromLTRB(
                24,
                MediaQuery.of(context).padding.top + 18,
                24,
                24,
              ),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primaryDark, AppColors.primary],
                ),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.accent, width: 2.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.22),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Center(
                      child: orgShort != null && orgShort.isNotEmpty
                          ? Text(
                              orgShort,
                              style: AppTypography.body(
                                color: AppColors.primary,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                              ),
                            )
                          : const Icon(
                              Icons.temple_hindu_rounded,
                              color: AppColors.primary,
                              size: 32,
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    orgName ?? 'Member Portal',
                    textAlign: TextAlign.center,
                    style: AppTypography.display(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _otpSent
                        ? 'Enter the verification code sent to +91 ${_mobileController.text.trim()}'
                        : 'Sign in with your registered mobile number',
                    textAlign: TextAlign.center,
                    style: AppTypography.body(
                      fontSize: 13,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ElevatedSurfaceCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _otpSent ? 'Verify OTP' : 'Member Login',
                          style: AppTypography.body(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _otpSent
                              ? 'Verify the 4-digit OTP code to access your account'
                              : 'We will send a one-time verification code',
                          style: AppTypography.body(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          key: const Key('mobile_input'),
                          controller: _mobileController,
                          enabled: !_otpSent && !_isLoading,
                          keyboardType: TextInputType.phone,
                          maxLength: 10,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          style: AppTypography.body(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.6,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Mobile Number',
                            hintText: 'Enter 10-digit mobile number',
                            counterText: '',
                            prefixIcon: const Icon(Icons.phone_android_rounded),
                            prefixText: '+91  ',
                            suffixIcon: _otpSent
                                ? TextButton(
                                    onPressed:
                                        _isLoading ? null : _resetMobileStep,
                                    child: const Text('Change'),
                                  )
                                : null,
                          ),
                          onSubmitted: (_) {
                            if (!_otpSent && !_isLoading) _sendOtp();
                          },
                        ),
                        if (_otpSent) ...[
                          const SizedBox(height: 16),
                          TextField(
                            key: const Key('otp_input'),
                            controller: _otpController,
                            enabled: !_isLoading,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            autofocus: true,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            style: AppTypography.body(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 4,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'OTP Code',
                              hintText: 'Enter OTP',
                              counterText: '',
                              prefixIcon: Icon(Icons.lock_outline_rounded),
                            ),
                            onSubmitted: (_) {
                              if (!_isLoading) _verifyOtpAndLogin();
                            },
                          ),
                        ],
                        if (_infoMessage != null) ...[
                          const SizedBox(height: 16),
                          _AlertBanner(
                            message: _infoMessage!,
                            icon: Icons.check_circle_outline_rounded,
                            background: AppColors.successSoft,
                            foreground: AppColors.success,
                          ),
                        ],
                        if (_errorMessage != null) ...[
                          const SizedBox(height: 16),
                          _AlertBanner(
                            message: _errorMessage!,
                            icon: Icons.error_outline_rounded,
                            background: AppColors.errorSoft,
                            foreground: AppColors.error,
                          ),
                        ],
                        const SizedBox(height: 16),
                        InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: _isLoading
                              ? null
                              : () {
                                  setState(() {
                                    _acceptedPolicies = !_acceptedPolicies;
                                    if (_acceptedPolicies) {
                                      _errorMessage = null;
                                    }
                                  });
                                },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: Checkbox(
                                    key: const Key('accept_policies_checkbox'),
                                    value: _acceptedPolicies,
                                    activeColor: AppColors.primary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    onChanged: _isLoading
                                        ? null
                                        : (val) {
                                            setState(() {
                                              _acceptedPolicies = val ?? false;
                                              if (_acceptedPolicies) {
                                                _errorMessage = null;
                                              }
                                            });
                                          },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text.rich(
                                    TextSpan(
                                      style: AppTypography.body(
                                        fontSize: 12.5,
                                        color: AppColors.textSecondary,
                                        height: 1.4,
                                      ),
                                      children: [
                                        const TextSpan(text: 'I accept the '),
                                        TextSpan(
                                          text: 'Privacy Policy',
                                          recognizer: _privacyTapRecognizer,
                                          style: AppTypography.body(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primary,
                                          ).copyWith(
                                            decoration: TextDecoration.underline,
                                          ),
                                        ),
                                        const TextSpan(text: ' and '),
                                        TextSpan(
                                          text: 'Terms & Conditions',
                                          recognizer: _termsTapRecognizer,
                                          style: AppTypography.body(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primary,
                                          ).copyWith(
                                            decoration: TextDecoration.underline,
                                          ),
                                        ),
                                        const TextSpan(text: '.'),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        ElevatedButton(
                          key: Key(
                            _otpSent ? 'verify_login_button' : 'send_otp_button',
                          ),
                          onPressed: _isLoading
                              ? null
                              : (_otpSent ? _verifyOtpAndLogin : _sendOtp),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      _otpSent ? 'Verify & Login' : 'Send OTP',
                                    ),
                                    const SizedBox(width: 8),
                                    Icon(
                                      _otpSent
                                          ? Icons.verified_user_outlined
                                          : Icons.arrow_forward_rounded,
                                      size: 18,
                                    ),
                                  ],
                                ),
                        ),
                        if (_otpSent) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: _isLoading ? null : _sendOtp,
                              icon: const Icon(Icons.refresh_rounded, size: 17),
                              label: const Text('Resend OTP'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (_company?.companyAddress != null ||
                      _company?.companyMobileNo != null) ...[
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.accentSoft,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        children: [
                          if (_company?.companyMobileNo != null ||
                              _company?.companyEmail != null)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.support_agent_rounded,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    [
                                      if (_company?.companyMobileNo != null)
                                        'Helpdesk: ${_company!.companyMobileNo}',
                                      if (_company?.companyEmail != null)
                                        _company!.companyEmail!,
                                    ].join(' • '),
                                    textAlign: TextAlign.center,
                                    style: AppTypography.body(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          if (_company?.companyAddress != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              _company!.companyAddress!,
                              textAlign: TextAlign.center,
                              style: AppTypography.body(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlertBanner extends StatelessWidget {
  final String message;
  final IconData icon;
  final Color background;
  final Color foreground;

  const _AlertBanner({
    required this.message,
    required this.icon,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: foreground.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, color: foreground, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTypography.body(
                color: foreground,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
