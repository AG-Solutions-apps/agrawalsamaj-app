class EventEntryModel {
  final int? id;
  final int eventId;
  final int? userId;

  const EventEntryModel({
    this.id,
    required this.eventId,
    this.userId,
  });

  factory EventEntryModel.fromJson(Map<String, dynamic> json) {
    return EventEntryModel(
      id: _toInt(json['id']),
      eventId: _toInt(json['event_id']) ?? 0,
      userId: _toInt(json['user_id']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'event_id': eventId,
        'user_id': userId,
      };
}

class UserModel {
  final int id;
  final String? agrawalImage;
  final String? userPaystatus;
  final String? userMid;
  final int? numid;
  final String? userGender;
  final String name;
  final String? userMobileNumber;
  final String? email;
  final String? userDob;
  final String? userBlood;
  final String? fatherName;
  final String? fatherMobile;
  final String? fatherDob;
  final String? spouseName;
  final String? spouseMobile;
  final String? spouseDob;
  final String? spouseBloodGroup;
  final String? userQualification;
  final String? spouseQualification;
  final String? gotra;
  final String? nativePlace;
  final String? state;
  final String? userPanNo;
  final String? userProofIdentification;
  final String? fMannidate;
  final String? officeAdd;
  final String? officeLandmark;
  final String? officeCity;
  final String? officePin;
  final String? officePhone;
  final String? residentialAdd;
  final String? residentialLandmark;
  final String? residentialCity;
  final String? residentialPin;
  final String? mailaddress;
  final String? userResidentToBangSince;
  final String? verifyStatus;
  final String? donateBlood;
  final String? married;
  final String? orgName;
  final String? orgType;
  final String? orgProduct;
  final String? whatsApp;
  final int? noOfFamily;
  final String? userType;
  final String? validity;
  final String? status;
  final String? deviceId;
  final String? memberType;
  final String? area;
  final String? lastLogin;
  final String? profileUpdate;
  final String? remarks;
  final List<EventEntryModel> eventEntries;

  const UserModel({
    required this.id,
    this.agrawalImage,
    this.userPaystatus,
    this.userMid,
    this.numid,
    this.userGender,
    required this.name,
    this.userMobileNumber,
    this.email,
    this.userDob,
    this.userBlood,
    this.fatherName,
    this.fatherMobile,
    this.fatherDob,
    this.spouseName,
    this.spouseMobile,
    this.spouseDob,
    this.spouseBloodGroup,
    this.userQualification,
    this.spouseQualification,
    this.gotra,
    this.nativePlace,
    this.state,
    this.userPanNo,
    this.userProofIdentification,
    this.fMannidate,
    this.officeAdd,
    this.officeLandmark,
    this.officeCity,
    this.officePin,
    this.officePhone,
    this.residentialAdd,
    this.residentialLandmark,
    this.residentialCity,
    this.residentialPin,
    this.mailaddress,
    this.userResidentToBangSince,
    this.verifyStatus,
    this.donateBlood,
    this.married,
    this.orgName,
    this.orgType,
    this.orgProduct,
    this.whatsApp,
    this.noOfFamily,
    this.userType,
    this.validity,
    this.status,
    this.deviceId,
    this.memberType,
    this.area,
    this.lastLogin,
    this.profileUpdate,
    this.remarks,
    this.eventEntries = const [],
  });

  bool hasEventEntry(int eventId) =>
      eventEntries.any((entry) => entry.eventId == eventId);

  UserModel withAddedEventEntry(int eventId) {
    if (hasEventEntry(eventId)) return this;
    return _copyWith(
      eventEntries: [
        ...eventEntries,
        EventEntryModel(eventId: eventId, userId: id),
      ],
    );
  }

  /// Merges freshly fetched profile fields while preserving existing event entries
  /// when the profile endpoint omits `event_entries`.
  UserModel mergeWithProfile(UserModel fetched) {
    return fetched._copyWith(
      eventEntries: fetched.eventEntries.isNotEmpty
          ? fetched.eventEntries
          : eventEntries,
    );
  }

  UserModel withNoOfFamily(int count) => _copyWith(noOfFamily: count);

  UserModel _copyWith({
    int? noOfFamily,
    List<EventEntryModel>? eventEntries,
  }) {
    return UserModel(
      id: id,
      agrawalImage: agrawalImage,
      userPaystatus: userPaystatus,
      userMid: userMid,
      numid: numid,
      userGender: userGender,
      name: name,
      userMobileNumber: userMobileNumber,
      email: email,
      userDob: userDob,
      userBlood: userBlood,
      fatherName: fatherName,
      fatherMobile: fatherMobile,
      fatherDob: fatherDob,
      spouseName: spouseName,
      spouseMobile: spouseMobile,
      spouseDob: spouseDob,
      spouseBloodGroup: spouseBloodGroup,
      userQualification: userQualification,
      spouseQualification: spouseQualification,
      gotra: gotra,
      nativePlace: nativePlace,
      state: state,
      userPanNo: userPanNo,
      userProofIdentification: userProofIdentification,
      fMannidate: fMannidate,
      officeAdd: officeAdd,
      officeLandmark: officeLandmark,
      officeCity: officeCity,
      officePin: officePin,
      officePhone: officePhone,
      residentialAdd: residentialAdd,
      residentialLandmark: residentialLandmark,
      residentialCity: residentialCity,
      residentialPin: residentialPin,
      mailaddress: mailaddress,
      userResidentToBangSince: userResidentToBangSince,
      verifyStatus: verifyStatus,
      donateBlood: donateBlood,
      married: married,
      orgName: orgName,
      orgType: orgType,
      orgProduct: orgProduct,
      whatsApp: whatsApp,
      noOfFamily: noOfFamily ?? this.noOfFamily,
      userType: userType,
      validity: validity,
      status: status,
      deviceId: deviceId,
      memberType: memberType,
      area: area,
      lastLogin: lastLogin,
      profileUpdate: profileUpdate,
      remarks: remarks,
      eventEntries: eventEntries ?? this.eventEntries,
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rawEntries = json['event_entries'];
    final entries = <EventEntryModel>[];
    if (rawEntries is List) {
      for (final item in rawEntries) {
        if (item is Map<String, dynamic>) {
          entries.add(EventEntryModel.fromJson(item));
        } else if (item is Map) {
          entries.add(EventEntryModel.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    return UserModel(
      id: _toInt(json['id']) ?? 0,
      agrawalImage: _toStr(json['agrawal_image']),
      userPaystatus: _toStr(json['user_paystatus']),
      userMid: _toStr(json['user_mid']),
      numid: _toInt(json['numid']),
      userGender: _toStr(json['user_gender']),
      name: _toStr(json['name']) ?? '',
      userMobileNumber: _toStr(json['user_mobile_number']),
      email: _toStr(json['email']),
      userDob: _toStr(json['user_dob']),
      userBlood: _toStr(json['user_blood']),
      fatherName: _toStr(json['father_name']),
      fatherMobile: _toStr(json['father_mobile']),
      fatherDob: _toStr(json['father_dob']),
      spouseName: _toStr(json['spouse_name']),
      spouseMobile: _toStr(json['spouse_mobile']),
      spouseDob: _toStr(json['spouse_dob']),
      spouseBloodGroup: _toStr(json['spouse_blood_group']),
      userQualification: _toStr(json['user_qualification']),
      spouseQualification: _toStr(json['spouse_qualification']),
      gotra: _toStr(json['gotra']),
      nativePlace: _toStr(json['native_place']),
      state: _toStr(json['state']),
      userPanNo: _toStr(json['user_pan_no']),
      userProofIdentification: _toStr(json['user_proof_identification']),
      fMannidate: _toStr(json['f_mannidate']),
      officeAdd: _toStr(json['office_add']),
      officeLandmark: _toStr(json['office_landmark']),
      officeCity: _toStr(json['office_city']),
      officePin: _toStr(json['office_pin']),
      officePhone: _toStr(json['office_phone']),
      residentialAdd: _toStr(json['residential_add']),
      residentialLandmark: _toStr(json['residential_landmark']),
      residentialCity: _toStr(json['residential_city']),
      residentialPin: _toStr(json['residential_pin']),
      mailaddress: _toStr(json['mailaddress']),
      userResidentToBangSince: _toStr(json['user_resident_to_bang_since']),
      verifyStatus: _toStr(json['verify_status']),
      donateBlood: _toStr(json['donate_blood']),
      married: _toStr(json['married']),
      orgName: _toStr(json['org_name']),
      orgType: _toStr(json['org_type']),
      orgProduct: _toStr(json['org_product']),
      whatsApp: _toStr(json['whats_app']),
      noOfFamily: _toInt(json['no_of_family']),
      userType: _toStr(json['user_type']),
      validity: _toStr(json['validity']),
      status: _toStr(json['status']),
      deviceId: _toStr(json['device_id']),
      memberType: _toStr(json['member_type']),
      area: _toStr(json['area']),
      lastLogin: _toStr(json['last_login']),
      profileUpdate: _toStr(json['profile_update']),
      remarks: _toStr(json['remarks']),
      eventEntries: entries,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'agrawal_image': agrawalImage,
        'user_paystatus': userPaystatus,
        'user_mid': userMid,
        'numid': numid,
        'user_gender': userGender,
        'name': name,
        'user_mobile_number': userMobileNumber,
        'email': email,
        'user_dob': userDob,
        'user_blood': userBlood,
        'father_name': fatherName,
        'father_mobile': fatherMobile,
        'father_dob': fatherDob,
        'spouse_name': spouseName,
        'spouse_mobile': spouseMobile,
        'spouse_dob': spouseDob,
        'spouse_blood_group': spouseBloodGroup,
        'user_qualification': userQualification,
        'spouse_qualification': spouseQualification,
        'gotra': gotra,
        'native_place': nativePlace,
        'state': state,
        'user_pan_no': userPanNo,
        'user_proof_identification': userProofIdentification,
        'f_mannidate': fMannidate,
        'office_add': officeAdd,
        'office_landmark': officeLandmark,
        'office_city': officeCity,
        'office_pin': officePin,
        'office_phone': officePhone,
        'residential_add': residentialAdd,
        'residential_landmark': residentialLandmark,
        'residential_city': residentialCity,
        'residential_pin': residentialPin,
        'mailaddress': mailaddress,
        'user_resident_to_bang_since': userResidentToBangSince,
        'verify_status': verifyStatus,
        'donate_blood': donateBlood,
        'married': married,
        'org_name': orgName,
        'org_type': orgType,
        'org_product': orgProduct,
        'whats_app': whatsApp,
        'no_of_family': noOfFamily,
        'user_type': userType,
        'validity': validity,
        'status': status,
        'device_id': deviceId,
        'member_type': memberType,
        'area': area,
        'last_login': lastLogin,
        'profile_update': profileUpdate,
        'remarks': remarks,
        'event_entries': eventEntries.map((e) => e.toJson()).toList(),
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
  final str = value.toString().trim();
  return str.isEmpty ? null : str;
}
