import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/company_model.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_components.dart';

class AboutScreen extends StatelessWidget {
  final CompanyModel? company;

  const AboutScreen({super.key, this.company});

  @override
  Widget build(BuildContext context) {
    final details = company;

    return Scaffold(
      appBar: AppBar(
        title: const Text('About Us'),
      ),
      body: details == null
          ? const Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child: AppEmptyState(
                  icon: Icons.apartment_rounded,
                  title: 'Organization Details Unavailable',
                  subtitle: 'Organization information will appear after sign-in.',
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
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
                  child: Column(
                    children: [
                      if (details.companyShort != null) ...[
                        Container(
                          width: 78,
                          height: 78,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.accent, width: 2.5),
                          ),
                          child: Center(
                            child: Text(
                              details.companyShort!,
                              style: AppTypography.body(
                                color: AppColors.primary,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      Text(
                        details.companyName,
                        textAlign: TextAlign.center,
                        style: AppTypography.display(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                      if (details.companyShort != null ||
                          details.companyStatus != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.18),
                            ),
                          ),
                          child: Text(
                            [
                              if (details.companyShort != null)
                                details.companyShort!,
                              if (details.companyStatus != null)
                                details.companyStatus!,
                            ].join('  •  '),
                            style: AppTypography.body(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const SectionHeader(title: 'Contact & Office Directory'),
                const SizedBox(height: 12),
                ElevatedSurfaceCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      if (details.companyMobileNo != null)
                        _AboutContactTile(
                          icon: Icons.phone_rounded,
                          label: 'Phone',
                          value: details.companyMobileNo!,
                        ),
                      if (details.companyEmail != null)
                        _AboutContactTile(
                          icon: Icons.email_outlined,
                          label: 'Email',
                          value: details.companyEmail!,
                        ),
                      if (details.companySupportEmail != null &&
                          details.companySupportEmail != details.companyEmail)
                        _AboutContactTile(
                          icon: Icons.support_agent_rounded,
                          label: 'Support Email',
                          value: details.companySupportEmail!,
                        ),
                      if (details.companyAddress != null)
                        _AboutContactTile(
                          icon: Icons.location_on_outlined,
                          label: 'Office Address',
                          value: details.companyAddress!,
                        ),
                      if (details.companyGst != null)
                        _AboutContactTile(
                          icon: Icons.receipt_long_outlined,
                          label: 'GST No.',
                          value: details.companyGst!,
                        ),
                      if (details.companyPanNo != null)
                        _AboutContactTile(
                          icon: Icons.badge_outlined,
                          label: 'PAN No.',
                          value: details.companyPanNo!,
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _AboutContactTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _AboutContactTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        await Clipboard.setData(ClipboardData(text: value));
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('$label copied'),
              duration: const Duration(seconds: 2),
            ),
          );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: AppColors.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label.toUpperCase(),
                    style: AppTypography.body(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    value,
                    style: AppTypography.body(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Icon(
                Icons.copy_rounded,
                size: 16,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
