class FamilyMemberModel {
  final int id;
  final int? userId;
  final String name;
  final String? gender;
  final String? dob;
  final String? relation;
  final String? qualification;
  final String? occupation;

  const FamilyMemberModel({
    required this.id,
    this.userId,
    required this.name,
    this.gender,
    this.dob,
    this.relation,
    this.qualification,
    this.occupation,
  });

  factory FamilyMemberModel.fromJson(Map<String, dynamic> json) {
    return FamilyMemberModel(
      id: _toInt(json['id']) ?? 0,
      userId: _toInt(json['user_id']),
      name: _toStr(json['family_member_name']) ?? 'Family Member',
      gender: _toStr(json['family_member_gender']),
      dob: _toStr(json['family_member_dob']),
      relation: _toStr(json['family_member_relation']),
      qualification: _toStr(json['family_member_qualification']),
      occupation: _toStr(json['family_member_occupation']),
    );
  }
}

class FamilyMemberInput {
  final String name;
  final String gender;
  final String dob;
  final String relation;
  final String qualification;
  final String occupation;

  const FamilyMemberInput({
    required this.name,
    required this.gender,
    required this.dob,
    required this.relation,
    required this.qualification,
    required this.occupation,
  });

  Map<String, dynamic> toJson() => {
        'family_member_name': name.trim(),
        'family_member_gender': gender.trim(),
        'family_member_dob': dob.trim(),
        'family_member_relation': relation.trim(),
        'family_member_qualification': qualification.trim(),
        'family_member_occupation': occupation.trim(),
      };
}

int? _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

String? _toStr(dynamic value) {
  if (value == null) return null;
  final s = value.toString().trim();
  return s.isEmpty ? null : s;
}
