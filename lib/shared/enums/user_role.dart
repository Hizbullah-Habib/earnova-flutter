enum UserRole {
  student('student'),
  client('client'),
  admin('admin');

  final String value;
  const UserRole(this.value);

  static UserRole fromString(String? role) {
    switch (role?.trim().toLowerCase()) {
      case 'client':
        return UserRole.client;
      case 'admin':
        return UserRole.admin;
      default:
        return UserRole.student;
    }
  }
}