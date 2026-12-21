class CompanyModel {
  final int? id;
  final String companyName;
  final String? companyEmail;
  final String? companyShort;
  final String? companyGst;
  final String? companyPanNo;
  final String? companyMobileNo;
  final String? companyAddress;
  final String? companySupportEmail;
  final String? companyStatus;

  const CompanyModel({
    this.id,
    required this.companyName,
    this.companyEmail,
    this.companyShort,
    this.companyGst,
    this.companyPanNo,
    this.companyMobileNo,
    this.companyAddress,
    this.companySupportEmail,
    this.companyStatus,
  });

  factory CompanyModel.fromJson(Map<String, dynamic> json) {
    return CompanyModel(
      id: _asInt(json['id']),
      companyName: _asString(json['company_name']) ?? '',
      companyEmail: _asString(json['company_email']),
      companyShort: _asString(json['company_short']),
      companyGst: _asString(json['company_gst']),
      companyPanNo: _asString(json['company_pan_no']),
      companyMobileNo: _asString(json['company_mobile_no']),
      companyAddress: _asString(json['company_address']),
      companySupportEmail: _asString(json['company_support_email']),
      companyStatus: _asString(json['company_status']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'company_name': companyName,
        'company_email': companyEmail,
        'company_short': companyShort,
        'company_gst': companyGst,
        'company_pan_no': companyPanNo,
        'company_mobile_no': companyMobileNo,
        'company_address': companyAddress,
        'company_support_email': companySupportEmail,
        'company_status': companyStatus,
      };
}

int? _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

String? _asString(dynamic value) {
  if (value == null) return null;
  final str = value.toString().trim();
  return str.isEmpty ? null : str;
}
