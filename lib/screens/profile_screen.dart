import 'package:flutter/material.dart';

import '../models/image_url_helper.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_components.dart';

class ProfileScreen extends StatefulWidget {
  final String token;
  final UserModel user;
  final ImageUrlSet memberImageUrls;
  final ApiService apiService;
  final Future<void> Function(UserModel user, ImageUrlSet imageUrls)
      onProfileUpdated;
  final Future<void> Function() onLogout;
  final VoidCallback onSessionExpired;

  const ProfileScreen({
    super.key,
    required this.token,
    required this.user,
    required this.memberImageUrls,
    required this.apiService,
    required this.onProfileUpdated,
    required this.onLogout,
    required this.onSessionExpired,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isRefreshing = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    setState(() {
      _isRefreshing = true;
      _errorMessage = null;
    });

    try {
      final result = await widget.apiService.fetchUserProfile(widget.token);
      await widget.onProfileUpdated(result.user, result.memberImageUrls);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        widget.onSessionExpired();
        return;
      }
      setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final memberImageUrls = widget.memberImageUrls;
    final avatarUrl = memberImageUrls.resolve(user.agrawalImage);
    final hasCustomAvatar = avatarUrl != null &&
        avatarUrl.isNotEmpty &&
        avatarUrl != memberImageUrls.noImageUrl;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Refresh Profile',
            onPressed: _isRefreshing ? null : _fetchProfile,
            icon: _isRefreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: () => _confirmLogout(context),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _fetchProfile,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            if (_errorMessage != null) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.errorSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.error,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: AppTypography.body(
                          color: AppColors.error,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _fetchProfile,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ],
            ElevatedSurfaceCard(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Container(
                    height: 68,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.primaryDark, AppColors.primary],
                      ),
                    ),
                  ),
                  Transform.translate(
                    offset: const Offset(0, -40),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: MonogramAvatar(
                              name: user.name,
                              photoUrl: hasCustomAvatar ? avatarUrl : null,
                              size: 82,
                              highlighted: true,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            user.name,
                            textAlign: TextAlign.center,
                            style: AppTypography.display(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              if (user.userMid != null || user.numid != null)
                                StatusPill(
                                  label: 'MID: ${user.userMid ?? user.numid}',
                                  background: AppColors.accentSoft,
                                  foreground: AppColors.accent,
                                  borderColor:
                                      AppColors.accent.withValues(alpha: 0.28),
                                ),
                              if (user.verifyStatus != null)
                                StatusPill(
                                  label: user.verifyStatus!,
                                  icon: Icons.verified_rounded,
                                  background: AppColors.successSoft,
                                  foreground: AppColors.success,
                                ),
                              if (user.memberType != null)
                                StatusPill(
                                  label: 'Type: ${user.memberType!}',
                                  background:
                                      AppColors.primary.withValues(alpha: 0.09),
                                  foreground: AppColors.primary,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _ProfileSectionCard(
              title: 'Personal Details',
              icon: Icons.person_outline_rounded,
              rows: [
                _DetailRow('Gender', user.userGender),
                _DetailRow('Date of Birth', user.userDob),
                _DetailRow('Blood Group', user.userBlood),
                _DetailRow('Donate Blood', user.donateBlood),
                _DetailRow('Married', user.married),
                _DetailRow('Gotra', user.gotra),
                _DetailRow('Qualification', user.userQualification),
                _DetailRow('Father Name', user.fatherName),
                _DetailRow('Father Mobile', user.fatherMobile),
                _DetailRow('Father DOB', user.fatherDob),
                _DetailRow('Native Place', user.nativePlace),
                _DetailRow('State', user.state),
                _DetailRow('PAN No.', user.userPanNo),
                _DetailRow('ID Proof', user.userProofIdentification),
                _DetailRow('In Bengaluru Since', user.userResidentToBangSince),
                _DetailRow('Family Members', user.noOfFamily?.toString()),
                _DetailRow('Anniversary', user.fMannidate),
              ],
            ),
            _ProfileSectionCard(
              title: 'Spouse Details',
              icon: Icons.favorite_border_rounded,
              rows: [
                _DetailRow('Spouse Name', user.spouseName),
                _DetailRow('Spouse Mobile', user.spouseMobile),
                _DetailRow('Spouse DOB', user.spouseDob),
                _DetailRow('Blood Group', user.spouseBloodGroup),
                _DetailRow('Qualification', user.spouseQualification),
              ],
            ),
            _ProfileSectionCard(
              title: 'Business & Organization',
              icon: Icons.business_center_outlined,
              rows: [
                _DetailRow('Organization', user.orgName),
                _DetailRow('Business Type', user.orgType),
                _DetailRow('Products / Services', user.orgProduct),
                _DetailRow('Office Phone', user.officePhone),
              ],
            ),
            _ProfileSectionCard(
              title: 'Contact & Address',
              icon: Icons.location_on_outlined,
              rows: [
                _DetailRow('Mobile', user.userMobileNumber),
                _DetailRow('WhatsApp', user.whatsApp),
                _DetailRow('Email', user.email),
                _DetailRow('Area', user.area),
                _DetailRow('Mailing Preference', user.mailaddress),
                _DetailRow(
                  'Residential Address',
                  _joinAddress([
                    user.residentialAdd,
                    user.residentialLandmark,
                    user.residentialCity,
                  ], user.residentialPin),
                ),
                _DetailRow(
                  'Office Address',
                  _joinAddress([
                    user.officeAdd,
                    user.officeLandmark,
                    user.officeCity,
                  ], user.officePin),
                ),
              ],
            ),
            _ProfileSectionCard(
              title: 'Membership & Events',
              icon: Icons.card_membership_rounded,
              rows: [
                _DetailRow('User Type', user.userType),
                _DetailRow('Account Status', user.status?.toUpperCase()),
                _DetailRow('Validity', user.validity),
                _DetailRow('Payment Mode', user.userPaystatus),
                _DetailRow('Profile Update', user.profileUpdate),
                _DetailRow('Last Login', user.lastLogin),
                _DetailRow('Remarks', user.remarks),
                _DetailRow(
                  'Registered Events',
                  user.eventEntries.length.toString(),
                ),
              ],
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _confirmLogout(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: BorderSide(
                  color: AppColors.error.withValues(alpha: 0.55),
                ),
                backgroundColor: Colors.white,
              ),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Logout'),
            ),
          ],
        ),
      ),
    );
  }

  String? _joinAddress(List<String?> parts, String? pin) {
    final nonEmpty = parts
        .whereType<String>()
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (nonEmpty.isEmpty && pin == null) return null;
    final joined = nonEmpty.join(', ');
    if (pin == null || pin.trim().isEmpty) return joined;
    if (joined.isEmpty) return pin;
    return joined.contains(pin) ? joined : '$joined - $pin';
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Logout',
          style: AppTypography.display(
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Are you sure you want to sign out of your account?',
          style: AppTypography.body(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(96, 42),
              backgroundColor: AppColors.error,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await widget.onLogout();
    }
  }
}

class _DetailRow {
  final String label;
  final String? value;

  const _DetailRow(this.label, this.value);
}

class _ProfileSectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<_DetailRow> rows;

  const _ProfileSectionCard({
    required this.title,
    required this.icon,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    final visibleRows =
        rows.where((r) => r.value != null && r.value!.trim().isNotEmpty).toList();
    if (visibleRows.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: ElevatedSurfaceCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 17, color: AppColors.primary),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: AppTypography.body(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...visibleRows.asMap().entries.map((entry) {
              final idx = entry.key;
              final row = entry.value;
              return Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 130,
                        child: Text(
                          row.label,
                          style: AppTypography.body(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          row.value!,
                          style: AppTypography.body(
                            fontSize: 13.5,
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (idx < visibleRows.length - 1) const Divider(height: 20),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }
}
