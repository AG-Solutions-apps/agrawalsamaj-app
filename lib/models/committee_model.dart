import 'image_url_helper.dart';

class CommitteeMember {
  final String name;
  final String? mobile;
  final String? memberImages;
  final String? committesType;
  final String? position;

  const CommitteeMember({
    required this.name,
    this.mobile,
    this.memberImages,
    this.committesType,
    this.position,
  });

  bool get isGeneralMember {
    final pos = position?.trim().toUpperCase() ?? '';
    return pos.isEmpty || pos == 'COMMUNITY MEMBERS' || pos == 'COMMUNITY MEMBER';
  }

  factory CommitteeMember.fromJson(Map<String, dynamic> json) {
    return CommitteeMember(
      name: _cleanStr(json['name']) ?? 'Member',
      mobile: _cleanStr(json['mobile']),
      memberImages: _cleanStr(json['member_images']),
      committesType: _cleanStr(json['committes_type']),
      position: _cleanStr(json['position']),
    );
  }
}

class CommitteeGroup {
  final String title;
  final List<CommitteeMember> members;

  const CommitteeGroup({
    required this.title,
    required this.members,
  });
}

class CommitteeResponse {
  final List<CommitteeGroup> groups;
  final ImageUrlSet imageUrls;

  const CommitteeResponse({
    required this.groups,
    required this.imageUrls,
  });

  int get totalCount =>
      groups.fold<int>(0, (sum, group) => sum + group.members.length);

  /// Dynamically reads all `committes*` arrays (`committes1`..`committes7`, etc.)
  /// and groups members cleanly by Leadership vs sub-sections.
  factory CommitteeResponse.fromJson(Map<String, dynamic> json) {
    final committeeKeys = json.keys
        .where((key) => key.startsWith('committes') && json[key] is List)
        .toList()
      ..sort((a, b) => _extractTrailingIndex(a).compareTo(_extractTrailingIndex(b)));

    final groups = <CommitteeGroup>[];

    for (final key in committeeKeys) {
      final rawList = json[key] as List;
      if (rawList.isEmpty) continue;

      final members = rawList
          .whereType<Map>()
          .map((item) => CommitteeMember.fromJson(Map<String, dynamic>.from(item)))
          .toList();

      if (members.isEmpty) continue;

      // Split committes1 into Office Bearers vs Community Members when mixed,
      // and keep dedicated buckets (e.g. Advisory, Convenor EWNS, Youth Soldiers) grouped cleanly.
      final officeBearers = members.where((m) => !m.isGeneralMember).toList();
      final generalMembers = members.where((m) => m.isGeneralMember).toList();

      if (key == 'committes1' && officeBearers.isNotEmpty && generalMembers.isNotEmpty) {
        groups.add(CommitteeGroup(title: 'Office Bearers', members: officeBearers));
        groups.add(CommitteeGroup(title: 'Community Members', members: generalMembers));
      } else {
        final derivedTitle = _deriveSectionTitle(members);
        groups.add(CommitteeGroup(title: derivedTitle, members: members));
      }
    }

    return CommitteeResponse(
      groups: groups,
      imageUrls: ImageUrlSet.fromApiList(
        json['image_url'],
        targetKey: 'Committee',
      ),
    );
  }
}

int _extractTrailingIndex(String key) {
  final match = RegExp(r'(\d+)$').firstMatch(key);
  return match != null ? (int.tryParse(match.group(1)!) ?? 999) : 999;
}

String _deriveSectionTitle(List<CommitteeMember> members) {
  final positions = members
      .map((m) => m.position?.trim())
      .whereType<String>()
      .where((p) => p.isNotEmpty)
      .toSet();

  if (positions.length == 1) {
    return _toTitleCase(positions.first);
  }
  final firstType = members.first.committesType?.trim();
  if (firstType != null && firstType.isNotEmpty) {
    return _toTitleCase(firstType);
  }
  return 'Committee Members';
}

String _toTitleCase(String input) {
  return input
      .split(RegExp(r'\s+'))
      .map((word) {
        if (word.isEmpty) return word;
        if (word.length <= 4 && word == word.toUpperCase() && !RegExp(r'[AEIOU]').hasMatch(word)) {
          return word;
        }
        return word[0].toUpperCase() + word.substring(1).toLowerCase();
      })
      .join(' ');
}

String? _cleanStr(dynamic value) {
  if (value == null) return null;
  final s = value.toString().trim();
  return s.isEmpty ? null : s;
}
