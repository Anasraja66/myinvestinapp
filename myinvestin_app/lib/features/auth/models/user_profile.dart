class UserProfile {
  final String id;
  final String email;
  final String name;
  final String phone;
  final String role;
  final String companyName;
  final String agencyName;
  final String agencyWebsite;
  final String agentLicenseNo;
  final String agentBio;
  final String subscriptionStatus;
  final String subscriptionPlan;

  const UserProfile({
    required this.id,
    required this.email,
    required this.name,
    this.phone = '',
    this.role = 'buyer',
    this.companyName = '',
    this.agencyName = '',
    this.agencyWebsite = '',
    this.agentLicenseNo = '',
    this.agentBio = '',
    this.subscriptionStatus = 'free',
    this.subscriptionPlan = 'starter',
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: '${json['id'] ?? ''}',
      email: '${json['email'] ?? ''}',
      name: '${json['name'] ?? 'Investor'}',
      phone: '${json['phone'] ?? ''}',
      role: '${json['role'] ?? 'buyer'}',
      companyName: '${json['company_name'] ?? ''}',
      agencyName: '${json['agency_name'] ?? ''}',
      agencyWebsite: '${json['agency_website'] ?? ''}',
      agentLicenseNo: '${json['agent_license_no'] ?? ''}',
      agentBio: '${json['agent_bio'] ?? ''}',
      subscriptionStatus: '${json['subscription_status'] ?? 'free'}',
      subscriptionPlan: '${json['subscription_plan'] ?? 'starter'}',
    );
  }
}
