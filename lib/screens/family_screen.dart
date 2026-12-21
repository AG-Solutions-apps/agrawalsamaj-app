import 'package:flutter/material.dart';

import '../models/family_member_model.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_components.dart';

class FamilyScreen extends StatefulWidget {
  final String token;
  final UserModel user;
  final ApiService apiService;
  final Future<void> Function(int newNoOfFamily) onFamilyCountUpdated;
  final VoidCallback onSessionExpired;

  const FamilyScreen({
    super.key,
    required this.token,
    required this.user,
    required this.apiService,
    required this.onFamilyCountUpdated,
    required this.onSessionExpired,
  });

  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen> {
  List<FamilyMemberModel> _members = const [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadFamilyMembers();
  }

  Future<void> _loadFamilyMembers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final members = await widget.apiService.fetchFamilyMembers(widget.token);
      if (!mounted) return;
      setState(() => _members = members);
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

  Future<void> _openAddMembersSheet() async {
    final baseFamilyCount = widget.user.noOfFamily ?? _members.length;
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _AddFamilyMembersSheet(
        token: widget.token,
        baseFamilyCount: baseFamilyCount,
        apiService: widget.apiService,
        onFamilyCountUpdated: widget.onFamilyCountUpdated,
        onSessionExpired: widget.onSessionExpired,
      ),
    );

    if (added == true) {
      await _loadFamilyMembers();
    }
  }

  Future<void> _openEditMemberSheet(FamilyMemberModel member) async {
    final updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _EditFamilyMemberSheet(
        token: widget.token,
        member: member,
        apiService: widget.apiService,
        onSessionExpired: widget.onSessionExpired,
      ),
    );

    if (updated == true) {
      await _loadFamilyMembers();
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileCount = widget.user.noOfFamily;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Family Members'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _isLoading ? null : _loadFamilyMembers,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_family_fab'),
        onPressed: _openAddMembersSheet,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 3,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(
          'Add Member',
          style: AppTypography.body(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadFamilyMembers,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            _FamilySummaryCard(
              profileFamilyCount: profileCount ?? _members.length,
              listedCount: _members.length,
              onAddPressed: _openAddMembersSheet,
            ),
            const SizedBox(height: 22),
            SectionHeader(
              title: 'Family Directory',
              countLabel: '${_members.length}',
            ),
            const SizedBox(height: 12),
            if (_isLoading && _members.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (_errorMessage != null && _members.isEmpty)
              AppErrorState(
                message: _errorMessage!,
                onRetry: _loadFamilyMembers,
              )
            else if (_members.isEmpty)
              const AppEmptyState(
                icon: Icons.family_restroom_rounded,
                title: 'No family members added yet',
                subtitle: 'Tap "Add Member" below to register your family members.',
              )
            else
              ..._members.map(
                (member) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _FamilyMemberCard(
                    member: member,
                    onEdit: () => _openEditMemberSheet(member),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FamilySummaryCard extends StatelessWidget {
  final int profileFamilyCount;
  final int listedCount;
  final VoidCallback onAddPressed;

  const _FamilySummaryCard({
    required this.profileFamilyCount,
    required this.listedCount,
    required this.onAddPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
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
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.accentLight.withValues(alpha: 0.5),
              ),
            ),
            child: const Icon(
              Icons.family_restroom_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'REGISTERED FAMILY',
                  style: AppTypography.body(
                    color: AppColors.accentLight,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$listedCount ${listedCount == 1 ? 'Member' : 'Members'} Listed',
                  style: AppTypography.display(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Profile Family Count: $profileFamilyCount',
                  style: AppTypography.body(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Add Family Member',
            onPressed: onAddPressed,
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.18),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(10),
            ),
            icon: const Icon(Icons.add_rounded, size: 22),
          ),
        ],
      ),
    );
  }
}

class _FamilyMemberCard extends StatelessWidget {
  final FamilyMemberModel member;
  final VoidCallback onEdit;

  const _FamilyMemberCard({
    required this.member,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final hasDetails = member.dob != null ||
        member.qualification != null ||
        member.occupation != null;

    return ElevatedSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MonogramAvatar(name: member.name, size: 48),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      member.name,
                      style: AppTypography.body(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (member.relation != null)
                          StatusPill(
                            label: member.relation!,
                            background: AppColors.accentSoft,
                            foreground: AppColors.accent,
                            borderColor: AppColors.accent.withValues(alpha: 0.25),
                          ),
                        if (member.gender != null)
                          StatusPill(
                            label: member.gender!,
                            background: AppColors.background,
                            foreground: AppColors.textSecondary,
                            borderColor: AppColors.border,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                key: Key('edit_family_${member.id}'),
                tooltip: 'Edit Member',
                onPressed: onEdit,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                  foregroundColor: AppColors.primary,
                ),
                icon: const Icon(Icons.edit_outlined, size: 19),
              ),
            ],
          ),
          if (hasDetails) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceTinted,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  if (member.dob != null)
                    _MiniInfo(icon: Icons.cake_outlined, text: member.dob!),
                  if (member.qualification != null)
                    _MiniInfo(
                      icon: Icons.school_outlined,
                      text: member.qualification!,
                    ),
                  if (member.occupation != null)
                    _MiniInfo(
                      icon: Icons.work_outline_rounded,
                      text: member.occupation!,
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniInfo extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MiniInfo({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.primary),
        const SizedBox(width: 6),
        Text(
          text,
          style: AppTypography.body(
            fontSize: 12.5,
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _FamilyFormDraft {
  final TextEditingController nameController;
  final TextEditingController dobController;
  final TextEditingController relationController;
  final TextEditingController qualificationController;
  final TextEditingController occupationController;
  String gender;

  _FamilyFormDraft({
    String name = '',
    String gender = 'Male',
    String dob = '',
    String relation = '',
    String qualification = '',
    String occupation = '',
  })  : nameController = TextEditingController(text: name),
        dobController = TextEditingController(text: dob),
        relationController = TextEditingController(text: relation),
        qualificationController = TextEditingController(text: qualification),
        occupationController = TextEditingController(text: occupation),
        gender = _normalizeGender(gender);

  static String _normalizeGender(String value) {
    final lower = value.trim().toLowerCase();
    if (lower == 'female' || lower == 'f') return 'Female';
    if (lower == 'other' || lower == 'o') return 'Other';
    return 'Male';
  }

  FamilyMemberInput toInput() => FamilyMemberInput(
        name: nameController.text,
        gender: gender,
        dob: dobController.text,
        relation: relationController.text,
        qualification: qualificationController.text,
        occupation: occupationController.text,
      );

  void dispose() {
    nameController.dispose();
    dobController.dispose();
    relationController.dispose();
    qualificationController.dispose();
    occupationController.dispose();
  }
}

class _AddFamilyMembersSheet extends StatefulWidget {
  final String token;
  final int baseFamilyCount;
  final ApiService apiService;
  final Future<void> Function(int newNoOfFamily) onFamilyCountUpdated;
  final VoidCallback onSessionExpired;

  const _AddFamilyMembersSheet({
    required this.token,
    required this.baseFamilyCount,
    required this.apiService,
    required this.onFamilyCountUpdated,
    required this.onSessionExpired,
  });

  @override
  State<_AddFamilyMembersSheet> createState() => _AddFamilyMembersSheetState();
}

class _AddFamilyMembersSheetState extends State<_AddFamilyMembersSheet> {
  final _formKey = GlobalKey<FormState>();
  final List<_FamilyFormDraft> _drafts = [_FamilyFormDraft()];
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    for (final draft in _drafts) {
      draft.dispose();
    }
    super.dispose();
  }

  void _addAnotherMember() {
    setState(() {
      _drafts.add(_FamilyFormDraft());
    });
  }

  void _removeDraft(int index) {
    if (_drafts.length <= 1) return;
    final removed = _drafts.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final newCount = _drafts.length;
    final totalCount = widget.baseFamilyCount + newCount;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final message = await widget.apiService.createFamilyMembers(
        token: widget.token,
        noOfFamily: totalCount,
        noOfNewFamily: newCount,
        members: _drafts.map((d) => d.toInput()).toList(),
      );

      await widget.onFamilyCountUpdated(totalCount);

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: AppColors.success,
          ),
        );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        Navigator.of(context).pop(false);
        widget.onSessionExpired();
        return;
      }
      setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final newCount = _drafts.length;
    final newTotal = widget.baseFamilyCount + newCount;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Add Family Members',
                    style: AppTypography.display(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => Navigator.of(context).pop(false),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.accent.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                'Current Family: ${widget.baseFamilyCount}  •  Adding: $newCount  •  Updated Total: $newTotal',
                textAlign: TextAlign.center,
                style: AppTypography.body(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Flexible(
            child: Form(
              key: _formKey,
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                children: [
                  ..._drafts.asMap().entries.map((entry) {
                    final index = entry.key;
                    final draft = entry.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _FamilyMemberFieldsCard(
                        title: 'New Member ${index + 1}',
                        index: index,
                        draft: draft,
                        enabled: !_isSubmitting,
                        onRemove: _drafts.length > 1
                            ? () => _removeDraft(index)
                            : null,
                        onGenderChanged: (value) {
                          setState(() => draft.gender = value);
                        },
                      ),
                    );
                  }),
                  OutlinedButton.icon(
                    key: const Key('add_another_family_btn'),
                    onPressed: _isSubmitting ? null : _addAnotherMember,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary, width: 1.3),
                    ),
                    icon: const Icon(Icons.add_circle_outline_rounded),
                    label: const Text('Add Another Family Member'),
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.errorSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        _errorMessage!,
                        style: AppTypography.body(
                          color: AppColors.error,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  ElevatedButton(
                    key: const Key('submit_family_btn'),
                    onPressed: _isSubmitting ? null : _submit,
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Text(
                            newCount == 1
                                ? 'Save Family Member'
                                : 'Save $newCount Family Members',
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditFamilyMemberSheet extends StatefulWidget {
  final String token;
  final FamilyMemberModel member;
  final ApiService apiService;
  final VoidCallback onSessionExpired;

  const _EditFamilyMemberSheet({
    required this.token,
    required this.member,
    required this.apiService,
    required this.onSessionExpired,
  });

  @override
  State<_EditFamilyMemberSheet> createState() => _EditFamilyMemberSheetState();
}

class _EditFamilyMemberSheetState extends State<_EditFamilyMemberSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _FamilyFormDraft _draft;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _draft = _FamilyFormDraft(
      name: widget.member.name,
      gender: widget.member.gender ?? 'Male',
      dob: widget.member.dob ?? '',
      relation: widget.member.relation ?? '',
      qualification: widget.member.qualification ?? '',
      occupation: widget.member.occupation ?? '',
    );
  }

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final message = await widget.apiService.updateFamilyMember(
        token: widget.token,
        id: widget.member.id,
        member: _draft.toInput(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: AppColors.success,
          ),
        );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        Navigator.of(context).pop(false);
        widget.onSessionExpired();
        return;
      }
      setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Edit Family Member',
                    style: AppTypography.display(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => Navigator.of(context).pop(false),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Flexible(
            child: Form(
              key: _formKey,
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                children: [
                  _FamilyMemberFieldsCard(
                    title: 'Member Details',
                    index: 0,
                    draft: _draft,
                    enabled: !_isSubmitting,
                    onGenderChanged: (value) {
                      setState(() => _draft.gender = value);
                    },
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.errorSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        _errorMessage!,
                        style: AppTypography.body(
                          color: AppColors.error,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  ElevatedButton(
                    key: const Key('update_family_btn'),
                    onPressed: _isSubmitting ? null : _submit,
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Text('Update Family Member'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FamilyMemberFieldsCard extends StatelessWidget {
  final String title;
  final int index;
  final _FamilyFormDraft draft;
  final bool enabled;
  final VoidCallback? onRemove;
  final ValueChanged<String> onGenderChanged;

  const _FamilyMemberFieldsCard({
    required this.title,
    required this.index,
    required this.draft,
    required this.enabled,
    this.onRemove,
    required this.onGenderChanged,
  });

  Future<void> _pickDate(BuildContext context) async {
    final initial = DateTime.tryParse(draft.dobController.text.trim()) ??
        DateTime(2000, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      final y = picked.year.toString().padLeft(4, '0');
      final m = picked.month.toString().padLeft(2, '0');
      final d = picked.day.toString().padLeft(2, '0');
      draft.dobController.text = '$y-$m-$d';
    }
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 16,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.body(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              if (onRemove != null)
                IconButton(
                  tooltip: 'Remove',
                  onPressed: enabled ? onRemove : null,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.error,
                    size: 20,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: Key('family_name_$index'),
            controller: draft.nameController,
            enabled: enabled,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Full Name *',
              hintText: 'Enter member name',
            ),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Name is required' : null,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: Key('family_gender_$index'),
                  initialValue: draft.gender,
                  decoration: const InputDecoration(labelText: 'Gender'),
                  items: const [
                    DropdownMenuItem(value: 'Male', child: Text('Male')),
                    DropdownMenuItem(value: 'Female', child: Text('Female')),
                    DropdownMenuItem(value: 'Other', child: Text('Other')),
                  ],
                  onChanged: enabled
                      ? (val) {
                          if (val != null) onGenderChanged(val);
                        }
                      : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  key: Key('family_dob_$index'),
                  controller: draft.dobController,
                  enabled: enabled,
                  decoration: InputDecoration(
                    labelText: 'DOB (YYYY-MM-DD)',
                    hintText: '2000-01-15',
                    suffixIcon: IconButton(
                      onPressed: enabled ? () => _pickDate(context) : null,
                      icon: const Icon(Icons.calendar_today_rounded, size: 18),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: Key('family_relation_$index'),
            controller: draft.relationController,
            enabled: enabled,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Relation *',
              hintText: 'e.g. Spouse, Son, Daughter, Father-In-Law',
            ),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Relation is required'
                : null,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  key: Key('family_qualification_$index'),
                  controller: draft.qualificationController,
                  enabled: enabled,
                  decoration: const InputDecoration(
                    labelText: 'Qualification',
                    hintText: 'e.g. B.Com',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  key: Key('family_occupation_$index'),
                  controller: draft.occupationController,
                  enabled: enabled,
                  decoration: const InputDecoration(
                    labelText: 'Occupation',
                    hintText: 'e.g. Business, Student',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
