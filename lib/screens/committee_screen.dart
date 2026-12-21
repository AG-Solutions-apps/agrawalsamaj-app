import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/committee_model.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_components.dart';

class CommitteeScreen extends StatelessWidget {
  final ApiService apiService;
  final String token;

  const CommitteeScreen({
    super.key,
    required this.apiService,
    required this.token,
  });

  static const _tabs = [
    (label: 'Main', type: 'main'),
    (label: 'Yuva', type: 'yuva'),
    (label: 'Mahila', type: 'mahila'),
  ];

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Committee'),
          bottom: TabBar(
            indicatorColor: AppColors.accentLight,
            indicatorWeight: 3,
            indicatorSize: TabBarIndicatorSize.label,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            labelStyle: AppTypography.body(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
            unselectedLabelStyle: AppTypography.body(
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
            tabs: _tabs.map((tab) => Tab(text: tab.label)).toList(),
          ),
        ),
        body: TabBarView(
          children: _tabs
              .map(
                (tab) => _CommitteeTabView(
                  type: tab.type,
                  apiService: apiService,
                  token: token,
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

class _CommitteeTabView extends StatefulWidget {
  final String type;
  final ApiService apiService;
  final String token;

  const _CommitteeTabView({
    required this.type,
    required this.apiService,
    required this.token,
  });

  @override
  State<_CommitteeTabView> createState() => _CommitteeTabViewState();
}

class _CommitteeTabViewState extends State<_CommitteeTabView>
    with AutomaticKeepAliveClientMixin {
  CommitteeResponse? _response;
  bool _isLoading = true;
  String? _errorMessage;
  String _searchQuery = '';

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadCommittee();
  }

  Future<void> _loadCommittee() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await widget.apiService.fetchCommitteeByType(
        widget.type,
        token: widget.token,
      );
      if (!mounted) return;
      setState(() => _response = result);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (_isLoading && _response == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_errorMessage != null && _response == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: AppErrorState(
            message: _errorMessage!,
            onRetry: _loadCommittee,
          ),
        ),
      );
    }

    final response = _response;
    if (response == null || response.groups.isEmpty) {
      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadCommittee,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: const [
            SizedBox(height: 60),
            AppEmptyState(
              icon: Icons.groups_outlined,
              title: 'No Committee Members',
              subtitle: 'Pull down to refresh committee directory.',
            ),
          ],
        ),
      );
    }

    final query = _searchQuery.trim().toLowerCase();
    final filteredGroups = response.groups
        .map((group) {
          if (query.isEmpty) return group;
          final matches = group.members.where((m) {
            return m.name.toLowerCase().contains(query) ||
                (m.position?.toLowerCase().contains(query) ?? false) ||
                (m.mobile?.toLowerCase().contains(query) ?? false);
          }).toList();
          return CommitteeGroup(title: group.title, members: matches);
        })
        .where((group) => group.members.isNotEmpty)
        .toList();

    return Column(
      children: [
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search ${widget.type} committee by name or role...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      onPressed: () => setState(() => _searchQuery = ''),
                      icon: const Icon(Icons.close_rounded),
                    )
                  : null,
            ),
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: _loadCommittee,
            child: filteredGroups.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(20),
                    children: const [
                      SizedBox(height: 48),
                      AppEmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'No matching members',
                        subtitle: 'Try searching by another name, role, or number.',
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                    itemCount: filteredGroups.length,
                    itemBuilder: (context, groupIndex) {
                      final group = filteredGroups[groupIndex];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (groupIndex > 0) const SizedBox(height: 12),
                          SectionHeader(
                            title: group.title,
                            countLabel: '${group.members.length}',
                          ),
                          const SizedBox(height: 12),
                          ...group.members.map((member) {
                            final photoUrl =
                                response.imageUrls.resolve(member.memberImages);
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _CommitteeMemberCard(
                                member: member,
                                photoUrl: photoUrl,
                                noImageUrl: response.imageUrls.noImageUrl,
                              ),
                            );
                          }),
                        ],
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _CommitteeMemberCard extends StatelessWidget {
  final CommitteeMember member;
  final String? photoUrl;
  final String? noImageUrl;

  const _CommitteeMemberCard({
    required this.member,
    this.photoUrl,
    this.noImageUrl,
  });

  @override
  Widget build(BuildContext context) {
    final hasCustomPhoto = photoUrl != null &&
        photoUrl!.isNotEmpty &&
        photoUrl != noImageUrl;
    final isLeader = !member.isGeneralMember;

    return ElevatedSurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          MonogramAvatar(
            name: member.name,
            photoUrl: hasCustomPhoto ? photoUrl : null,
            size: 50,
            highlighted: isLeader,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.name,
                  style: AppTypography.body(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (member.position != null) ...[
                  const SizedBox(height: 5),
                  StatusPill(
                    label: member.position!,
                    background: isLeader
                        ? AppColors.accentSoft
                        : AppColors.background,
                    foreground: isLeader
                        ? AppColors.accent
                        : AppColors.textSecondary,
                    borderColor: isLeader
                        ? AppColors.accent.withValues(alpha: 0.25)
                        : AppColors.border,
                  ),
                ],
                if (member.mobile != null) ...[
                  const SizedBox(height: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () async {
                      await Clipboard.setData(
                        ClipboardData(text: member.mobile!),
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text('Copied ${member.mobile}'),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.phone_outlined,
                            size: 13.5,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            member.mobile!,
                            style: AppTypography.body(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.copy_rounded,
                            size: 12,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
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
}
