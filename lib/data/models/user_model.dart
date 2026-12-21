class AppUser {
  final String uid;
  final String name;
  final String email;
  final String role; // 'student', 'client', or 'admin'
  final String university;
  final String skills;
  final String resumeUrl;
  final String accountStatus; // 'Active' or 'Suspended'
  final String subscriptionStatus; // 'Free', 'Pro Pending', 'Pro Active', 'Expired'

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.university = '',
    this.skills = '',
    this.resumeUrl = '',
    this.accountStatus = 'Active',
    this.subscriptionStatus = 'Free',
  });

  bool get isClient => role.trim().toLowerCase() == 'client';
  bool get isStudent => role.trim().toLowerCase() == 'student';
  bool get isAdmin => role.trim().toLowerCase() == 'admin';

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'role': role.trim().toLowerCase(),
      'university': university.trim(),
      'skills': skills.trim(),
      'resumeUrl': resumeUrl.trim(),
      'accountStatus': accountStatus,
      'subscriptionStatus': subscriptionStatus,
    };
  }

  factory AppUser.fromMap(Map<dynamic, dynamic> map, String uid) {
    return AppUser(
      uid: uid,
      name: map['name']?.toString().trim() ?? '',
      email: map['email']?.toString().trim() ?? '',
      role: (map['role']?.toString() ?? 'student').trim().toLowerCase(),
      university: map['university']?.toString().trim() ?? '',
      skills: map['skills']?.toString().trim() ?? '',
      resumeUrl: map['resumeUrl']?.toString().trim() ?? '',
      accountStatus: map['accountStatus']?.toString() ?? 'Active',
      subscriptionStatus: map['subscriptionStatus']?.toString() ?? 'Free',
    );
  }
}