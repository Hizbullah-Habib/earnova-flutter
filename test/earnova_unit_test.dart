import 'package:flutter_test/flutter_test.dart';
import 'package:earnova/core/utils/skill_matcher.dart';
import 'package:earnova/core/utils/validators.dart';
import 'package:earnova/data/models/user_model.dart';

void main() {
  group('SkillMatcher Unit Tests', () {
    test('returns 100% when all project skills match student skills', () {
      final score = SkillMatcher.calculateMatchPercentage(
        studentSkillsRaw: 'Flutter, Dart, Firebase, UI Design',
        projectSkills: ['Flutter', 'Firebase'],
      );
      expect(score, 100);
    });

    test('returns 50% when half of the project skills match', () {
      final score = SkillMatcher.calculateMatchPercentage(
        studentSkillsRaw: 'Flutter, Python',
        projectSkills: ['Flutter', 'Node.js'],
      );
      expect(score, 50);
    });

    test('is case-insensitive and handles extra whitespace', () {
      final score = SkillMatcher.calculateMatchPercentage(
        studentSkillsRaw: '  flutter ,  DART  ',
        projectSkills: ['FLUTTER', 'dart'],
      );
      expect(score, 100);
    });

    test('returns 0% when student skills or project skills are empty', () {
      expect(
        SkillMatcher.calculateMatchPercentage(
          studentSkillsRaw: '',
          projectSkills: ['Flutter'],
        ),
        0,
      );
      expect(
        SkillMatcher.calculateMatchPercentage(
          studentSkillsRaw: 'Flutter, Dart',
          projectSkills: [],
        ),
        0,
      );
    });
  });

  group('AppValidators Unit Tests', () {
    test('accepts valid Pakistani mobile numbers (03XXXXXXXXX)', () {
      expect(AppValidators.pakistaniPhone('03001234567'), isNull);
      expect(AppValidators.pakistaniPhone('03455550192'), isNull);
    });

    test('rejects invalid mobile numbers', () {
      expect(AppValidators.pakistaniPhone(''), isNotNull);
      expect(AppValidators.pakistaniPhone('12345'), isNotNull);
      expect(AppValidators.pakistaniPhone('02001234567'), isNotNull);
    });

    test('validates Transaction IDs properly', () {
      expect(AppValidators.transactionId('JC-984312'), isNull);
      expect(AppValidators.transactionId('EP778899'), isNull);
      expect(AppValidators.transactionId(''), isNotNull);
      expect(AppValidators.transactionId('12'), isNotNull);
    });

    test('validates deliverable URLs properly', () {
      expect(
        AppValidators.validUrl('https://github.com/hizbullah/earnova'),
        isNull,
      );
      expect(AppValidators.validUrl(''), isNotNull);
      expect(AppValidators.validUrl('not-a-url'), isNotNull);
    });
  });

  group('AppUser Model & Subscription Rules Tests', () {
    test('new AppUser defaults to Free subscription and Active status', () {
      const user = AppUser(
        uid: 'u_001',
        name: 'Ali Raza',
        email: 'ali@case.edu.pk',
        role: 'student',
      );
      expect(user.subscriptionStatus, 'Free');
      expect(user.accountStatus, 'Active');
      expect(user.isStudent, isTrue);
      expect(user.isClient, isFalse);
      expect(user.isAdmin, isFalse);
    });

    test('fromMap defaults missing subscriptionStatus to Free', () {
      final user = AppUser.fromMap({
        'name': 'Sara Khan',
        'email': 'sara@example.com',
        'role': 'client',
      }, 'u_002');
      expect(user.subscriptionStatus, 'Free');
      expect(user.isClient, isTrue);
    });

    test('toMap and fromMap preserve all fields accurately', () {
      const original = AppUser(
        uid: 'u_003',
        name: 'Hizb Ullah',
        email: 'hizb@earnova.pk',
        role: 'admin',
        university: 'SS-CASE-IT',
        skills: 'Flutter, Dart, Firebase',
        accountStatus: 'Active',
        subscriptionStatus: 'Pro Active',
      );
      final restored = AppUser.fromMap(original.toMap(), original.uid);
      expect(restored.name, original.name);
      expect(restored.role, 'admin');
      expect(restored.isAdmin, isTrue);
      expect(restored.subscriptionStatus, 'Pro Active');
    });
  });
}