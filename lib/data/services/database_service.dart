import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import '../../core/constants/app_constants.dart';
import '../../core/constants/db_paths.dart';
import '../../firebase_options.dart';
import '../models/payment_model.dart';
import '../models/project_model.dart';
import '../models/proposal_model.dart';
import '../models/user_model.dart';

class DatabaseService {
  static const String _baseUrl = DbPaths.baseUrl;

  DatabaseReference get _db {
    if (kIsWeb) {
      return FirebaseDatabase.instance.ref();
    }
    return FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL: DefaultFirebaseOptions.currentPlatform.databaseURL ?? _baseUrl,
    ).ref();
  }

  DatabaseReference get _projectsRef => _db.child(DbPaths.projects);
  DatabaseReference get _proposalsRef => _db.child(DbPaths.proposals);

  /// Appends the current Firebase Auth ID token so locked RTDB rules authorize the request.
  Future<Uri> _authUri(String path) async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    final cleanPath = path.startsWith('/') ? path.substring(1) : path;
    if (token != null && token.isNotEmpty) {
      return Uri.parse('$_baseUrl/$cleanPath.json?auth=$token');
    }
    return Uri.parse('$_baseUrl/$cleanPath.json');
  }

  Future<void> _ensureSuccess(http.Response res, String action) async {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      if (res.statusCode == 401 || res.statusCode == 403) {
        throw Exception('$action unauthorized. Please sign in again.');
      }
      throw Exception('$action failed (HTTP ${res.statusCode})');
    }
  }

  // ==================== USERS & SUBSCRIPTIONS ====================

  Future<void> saveUser(AppUser user) async {
    final url = await _authUri('${DbPaths.users}/${user.uid}');
    final res = await http
        .put(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(user.toMap()),
    )
        .timeout(const Duration(seconds: 10));
    await _ensureSuccess(res, 'Save user');
  }

  Future<AppUser?> getUser(String uid) async {
    final url = await _authUri('${DbPaths.users}/$uid');
    final res = await http.get(url).timeout(const Duration(seconds: 10));
    if (res.statusCode == 200 && res.body != 'null') {
      final decoded = jsonDecode(res.body);
      if (decoded is Map) {
        return AppUser.fromMap(decoded, uid);
      }
    }
    return null;
  }

  Future<List<AppUser>> fetchAllUsers() async {
    final url = await _authUri(DbPaths.users);
    final res = await http.get(url).timeout(const Duration(seconds: 10));
    final list = <AppUser>[];
    if (res.statusCode == 200 && res.body != 'null') {
      final decoded = jsonDecode(res.body);
      if (decoded is Map) {
        decoded.forEach((key, value) {
          if (value is Map) {
            list.add(AppUser.fromMap(value, key.toString()));
          }
        });
      }
    }
    return list;
  }

  Future<void> updateUserByAdmin({
    required String uid,
    required String name,
    required String role,
    required String accountStatus,
    required String subscriptionStatus,
  }) async {
    final url = await _authUri('${DbPaths.users}/$uid');
    final res = await http
        .patch(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name.trim(),
        'role': role.trim().toLowerCase(),
        'accountStatus': accountStatus,
        'subscriptionStatus': subscriptionStatus,
      }),
    )
        .timeout(const Duration(seconds: 10));
    await _ensureSuccess(res, 'Update user');
  }

  Future<void> updateStudentProfile({
    required String uid,
    required String name,
    required String university,
    required String skills,
    String resumeUrl = '',
  }) async {
    final url = await _authUri('${DbPaths.users}/$uid');
    final res = await http
        .patch(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name.trim(),
        'university': university.trim(),
        'skills': skills.trim(),
        'resumeUrl': resumeUrl.trim(),
      }),
    )
        .timeout(const Duration(seconds: 10));
    await _ensureSuccess(res, 'Update profile');
  }

  /// Google Play Mandatory: Permanently deletes user profile, proposals, and open projects.
  Future<void> deleteUser(String uid) async {
    // 1. Delete user profile record
    final userUrl = await _authUri('${DbPaths.users}/$uid');
    final res = await http.delete(userUrl).timeout(const Duration(seconds: 10));
    await _ensureSuccess(res, 'Delete user profile');

    // 2. Best-effort cleanup of student's proposals
    try {
      final proposalsUrl = await _authUri(DbPaths.proposals);
      final propRes =
      await http.get(proposalsUrl).timeout(const Duration(seconds: 10));
      if (propRes.statusCode == 200 && propRes.body != 'null') {
        final decoded = jsonDecode(propRes.body);
        if (decoded is Map) {
          for (final entry in decoded.entries) {
            final projectId = entry.key.toString();
            final studentMap = entry.value;
            if (studentMap is Map && studentMap.containsKey(uid)) {
              final delPropUrl =
              await _authUri('${DbPaths.proposals}/$projectId/$uid');
              await http.delete(delPropUrl).timeout(const Duration(seconds: 8));
            }
          }
        }
      }
    } catch (_) {}

    // 3. Best-effort cleanup of client's open projects
    try {
      final projects = await fetchProjectsOnce();
      for (final p in projects) {
        if (p.clientId == uid && p.status == AppConstants.statusOpen) {
          final delProjUrl = await _authUri('${DbPaths.projects}/${p.id}');
          await http.delete(delProjUrl).timeout(const Duration(seconds: 8));
        }
      }
    } catch (_) {}
  }

  Future<void> requestProSubscription({
    required String uid,
    required String method,
    required String senderNumber,
    required String transactionRef,
  }) async {
    final url = await _authUri('${DbPaths.users}/$uid');
    final res = await http
        .patch(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'subscriptionStatus': AppConstants.subProPending,
        'proPaymentMethod': method,
        'proSenderNumber': senderNumber.trim(),
        'proTransactionRef': transactionRef.trim(),
      }),
    )
        .timeout(const Duration(seconds: 10));
    await _ensureSuccess(res, 'Request Pro subscription');
  }

  Future<void> approveProSubscription(String uid) async {
    final url = await _authUri('${DbPaths.users}/$uid');
    final res = await http
        .patch(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'subscriptionStatus': AppConstants.subProActive,
      }),
    )
        .timeout(const Duration(seconds: 10));
    await _ensureSuccess(res, 'Approve Pro subscription');
  }

  Future<void> rejectProSubscription(String uid) async {
    final url = await _authUri('${DbPaths.users}/$uid');
    final res = await http
        .patch(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'subscriptionStatus': AppConstants.subFree,
      }),
    )
        .timeout(const Duration(seconds: 10));
    await _ensureSuccess(res, 'Reject Pro subscription');
  }

  // ==================== PROJECTS ====================

  Future<void> createProject({
    required String clientId,
    required String clientName,
    required String type,
    required String title,
    required String description,
    required String budget,
    required String deadline,
    required List<String> skills,
  }) async {
    final projectId = 'proj_${DateTime.now().millisecondsSinceEpoch}';
    final project = ProjectModel(
      id: projectId,
      clientId: clientId,
      clientName:
      clientName.trim().isEmpty ? 'Verified Client' : clientName.trim(),
      type: type,
      title: title.trim(),
      description: description.trim(),
      budget: budget.trim(),
      deadline: deadline.trim(),
      skills: skills,
      status: AppConstants.statusOpen,
    );

    final url = await _authUri('${DbPaths.projects}/$projectId');
    final res = await http
        .put(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(project.toMap()),
    )
        .timeout(const Duration(seconds: 10));
    await _ensureSuccess(res, 'Publish project');
  }

  Future<List<ProjectModel>> fetchProjectsOnce() async {
    final url = await _authUri(DbPaths.projects);
    final res = await http.get(url).timeout(const Duration(seconds: 10));
    final list = <ProjectModel>[];
    if (res.statusCode == 200 && res.body != 'null') {
      final decoded = jsonDecode(res.body);
      if (decoded is Map) {
        decoded.forEach((key, value) {
          if (value is Map) {
            list.add(ProjectModel.fromMap(value, key.toString()));
          }
        });
      }
    }
    return list.reversed.toList();
  }

  Stream<List<ProjectModel>> streamProjects() async* {
    try {
      final initial = await fetchProjectsOnce();
      yield initial;
    } catch (_) {}

    if (kIsWeb) return;
    yield* _projectsRef.onValue.map((event) {
      final list = <ProjectModel>[];
      final val = event.snapshot.value;
      if (val is Map) {
        val.forEach((key, value) {
          if (value is Map) {
            list.add(ProjectModel.fromMap(value, key.toString()));
          }
        });
      }
      return list.reversed.toList();
    }).handleError((_) {});
  }

  Future<void> seedDemoProjects({
    required String clientId,
    required String clientName,
  }) async {
    final demos = [
      {
        'type': 'Short Project',
        'title': 'E-Commerce Mobile App UI in Flutter',
        'description':
        'Build 4 clean screens (Home, Product Detail, Cart, Checkout) with responsive layout and Firebase sync.',
        'budget': '18,000 PKR',
        'deadline': '2026-12-18',
        'skills': ['Flutter', 'Dart', 'UI/UX', 'Firebase'],
      },
      {
        'type': 'Job',
        'title': 'Junior Flutter & Realtime DB Developer',
        'description':
        'Part-time role for students to implement clean state management, REST integrations, and CRUD modules.',
        'budget': '35,000 PKR / mo',
        'deadline': '2026-12-30',
        'skills': ['Flutter', 'Dart', 'REST API', 'Git'],
      },
      {
        'type': 'Short Project',
        'title': 'University Event & Registration Portal',
        'description':
        'Clean responsive web interface for student competitions, schedules, and announcements.',
        'budget': '12,000 PKR',
        'deadline': '2026-12-15',
        'skills': ['HTML', 'CSS', 'UI Design'],
      },
      {
        'type': 'Short Project',
        'title': 'Python Data Cleaning & Executive Dashboard',
        'description':
        'Clean raw CSV records, generate summary metrics, and present clear KPI visual insights.',
        'budget': '22,000 PKR',
        'deadline': '2026-12-22',
        'skills': ['Python', 'Data Analytics', 'SQL'],
      },
    ];

    for (var i = 0; i < demos.length; i++) {
      final d = demos[i];
      await createProject(
        clientId: clientId,
        clientName: clientName,
        type: d['type'] as String,
        title: d['title'] as String,
        description: d['description'] as String,
        budget: d['budget'] as String,
        deadline: d['deadline'] as String,
        skills: List<String>.from(d['skills'] as List),
      );
      await Future.delayed(const Duration(milliseconds: 60));
    }
  }

  Future<void> updateProjectByAdmin({
    required String projectId,
    required String title,
    required String description,
    required String budget,
    required String deadline,
    required String status,
  }) async {
    final url = await _authUri('${DbPaths.projects}/$projectId');
    final res = await http
        .patch(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'title': title.trim(),
        'description': description.trim(),
        'budget': budget.trim(),
        'deadline': deadline.trim(),
        'status': status,
      }),
    )
        .timeout(const Duration(seconds: 10));
    await _ensureSuccess(res, 'Update project');
  }

  Future<void> deleteProjectByAdmin(String projectId) async {
    final url = await _authUri('${DbPaths.projects}/$projectId');
    final res = await http.delete(url).timeout(const Duration(seconds: 10));
    await _ensureSuccess(res, 'Delete project');
  }

  // ==================== PROPOSALS & WORKFLOW ====================

  Future<void> submitProposal(ProposalModel proposal) async {
    final url = await _authUri(
      '${DbPaths.proposals}/${proposal.projectId}/${proposal.studentId}',
    );
    final res = await http
        .put(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(proposal.toMap()),
    )
        .timeout(const Duration(seconds: 10));
    await _ensureSuccess(res, 'Submit proposal');
  }

  Future<Map<String, int>> fetchAllProposalCounts() async {
    final url = await _authUri(DbPaths.proposals);
    final res = await http.get(url).timeout(const Duration(seconds: 10));
    final Map<String, int> counts = {};
    if (res.statusCode == 200 && res.body != 'null') {
      final decoded = jsonDecode(res.body);
      if (decoded is Map) {
        decoded.forEach((projectId, studentMap) {
          if (studentMap is Map) {
            counts[projectId.toString()] = studentMap.length;
          }
        });
      }
    }
    return counts;
  }

  Future<Set<String>> fetchAppliedProjectIdsForStudent(String studentId) async {
    final url = await _authUri(DbPaths.proposals);
    final res = await http.get(url).timeout(const Duration(seconds: 10));
    final Set<String> appliedIds = {};
    if (res.statusCode == 200 && res.body != 'null') {
      final decoded = jsonDecode(res.body);
      if (decoded is Map) {
        decoded.forEach((projectId, studentMap) {
          if (studentMap is Map && studentMap.containsKey(studentId)) {
            appliedIds.add(projectId.toString());
          }
        });
      }
    }
    return appliedIds;
  }

  Stream<List<ProposalModel>> streamProjectProposals(String projectId) async* {
    try {
      final url = await _authUri('${DbPaths.proposals}/$projectId');
      final res = await http.get(url).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200 && res.body != 'null') {
        final decoded = jsonDecode(res.body);
        final list = <ProposalModel>[];
        if (decoded is Map) {
          decoded.forEach((studentKey, value) {
            if (value is Map) {
              list.add(
                ProposalModel.fromMap(value, studentKey.toString(), projectId),
              );
            }
          });
        }
        yield list;
      }
    } catch (_) {}

    if (kIsWeb) return;
    yield* _proposalsRef.child(projectId).onValue.map((event) {
      final list = <ProposalModel>[];
      final val = event.snapshot.value;
      if (val is Map) {
        val.forEach((studentKey, value) {
          if (value is Map) {
            list.add(
              ProposalModel.fromMap(value, studentKey.toString(), projectId),
            );
          }
        });
      }
      return list;
    }).handleError((_) {});
  }

  Future<void> acceptProposal({
    required String projectId,
    required String studentId,
  }) async {
    final url1 = await _authUri('${DbPaths.proposals}/$projectId/$studentId');
    final r1 = await http
        .patch(
      url1,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'status': 'Accepted'}),
    )
        .timeout(const Duration(seconds: 10));
    await _ensureSuccess(r1, 'Accept proposal');

    final url2 = await _authUri('${DbPaths.projects}/$projectId');
    final r2 = await http
        .patch(
      url2,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'status': AppConstants.statusInProgress,
        'assignedStudentId': studentId,
      }),
    )
        .timeout(const Duration(seconds: 10));
    await _ensureSuccess(r2, 'Assign project');
  }

  Future<void> submitWork({
    required String projectId,
    required String submissionLink,
  }) async {
    final url = await _authUri('${DbPaths.projects}/$projectId');
    final res = await http
        .patch(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'status': AppConstants.statusSubmitted,
        'submissionLink': submissionLink.trim(),
      }),
    )
        .timeout(const Duration(seconds: 10));
    await _ensureSuccess(res, 'Submit work');
  }

  Future<void> requestRevision({
    required String projectId,
    required String revisionNote,
  }) async {
    final url = await _authUri('${DbPaths.projects}/$projectId');
    final res = await http
        .patch(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'status': AppConstants.statusRevision,
        'revisionNote': revisionNote.trim(),
      }),
    )
        .timeout(const Duration(seconds: 10));
    await _ensureSuccess(res, 'Request revision');
  }

  Future<void> markCompleted(String projectId) async {
    final url = await _authUri('${DbPaths.projects}/$projectId');
    final res = await http
        .patch(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'status': AppConstants.statusCompleted}),
    )
        .timeout(const Duration(seconds: 10));
    await _ensureSuccess(res, 'Complete project');
  }

  // ==================== ESCROW PAYMENTS ====================

  Future<bool> hasEscrowPaymentForProject(String projectId) async {
    final payments = await fetchAllPayments();
    return payments.any(
          (p) =>
      p.projectId == projectId &&
          p.status.toLowerCase() != AppConstants.payRefunded.toLowerCase(),
    );
  }

  Future<void> createEscrowPayment({
    required String projectId,
    required String projectTitle,
    required String clientName,
    required String studentName,
    required String amount,
    required String method,
    required String transactionRef,
  }) async {
    final alreadyFunded = await hasEscrowPaymentForProject(projectId);
    if (alreadyFunded) {
      throw Exception('Escrow is already funded for this project.');
    }

    final paymentId = 'pay_${DateTime.now().millisecondsSinceEpoch}';
    final payment = PaymentModel(
      id: paymentId,
      projectId: projectId,
      projectTitle: projectTitle,
      clientName: clientName,
      studentName: studentName,
      amount: amount,
      method: '$method (TID: ${transactionRef.trim()})',
      status: AppConstants.payHeld,
    );

    final url = await _authUri('${DbPaths.payments}/$paymentId');
    final res = await http
        .put(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payment.toMap()),
    )
        .timeout(const Duration(seconds: 10));
    await _ensureSuccess(res, 'Create escrow payment');
  }

  Future<List<PaymentModel>> fetchAllPayments() async {
    final url = await _authUri(DbPaths.payments);
    final res = await http.get(url).timeout(const Duration(seconds: 10));
    final list = <PaymentModel>[];
    if (res.statusCode == 200 && res.body != 'null') {
      final decoded = jsonDecode(res.body);
      if (decoded is Map) {
        decoded.forEach((key, value) {
          if (value is Map) {
            list.add(PaymentModel.fromMap(value, key.toString()));
          }
        });
      }
    }
    return list.reversed.toList();
  }

  Future<List<PaymentModel>> fetchPaymentsForStudent(String studentName) async {
    final all = await fetchAllPayments();
    final target = studentName.trim().toLowerCase();
    return all
        .where((p) => p.studentName.trim().toLowerCase() == target)
        .toList();
  }

  Future<void> updatePaymentStatus({
    required String paymentId,
    required String status,
  }) async {
    final url = await _authUri('${DbPaths.payments}/$paymentId');
    final res = await http
        .patch(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'status': status}),
    )
        .timeout(const Duration(seconds: 10));
    await _ensureSuccess(res, 'Update payment status');
  }

  Future<void> releaseEscrowPayment(String paymentId) async {
    await updatePaymentStatus(
      paymentId: paymentId,
      status: AppConstants.payReleased,
    );
  }

  Future<void> refundEscrowPayment(String paymentId) async {
    await updatePaymentStatus(
      paymentId: paymentId,
      status: AppConstants.payRefunded,
    );
  }

  Future<void> seedDemoPayments() async {
    const samples = [
      PaymentModel(
        id: 'pay_101',
        projectId: 'proj_1',
        projectTitle: 'E-Commerce Mobile App UI in Flutter',
        clientName: 'Usman Tariq',
        studentName: 'Ali Raza',
        amount: '18,000 PKR',
        method: 'JazzCash',
        status: AppConstants.payHeld,
      ),
      PaymentModel(
        id: 'pay_102',
        projectId: 'proj_2',
        projectTitle: 'Python Data Cleaning & Executive Dashboard',
        clientName: 'Usman Tariq',
        studentName: 'Sara Khan',
        amount: '22,000 PKR',
        method: 'EasyPaisa',
        status: AppConstants.payPending,
      ),
      PaymentModel(
        id: 'pay_103',
        projectId: 'proj_3',
        projectTitle: 'University Event & Registration Portal',
        clientName: 'Usman Tariq',
        studentName: 'Bilal Ahmed',
        amount: '12,000 PKR',
        method: 'JazzCash',
        status: AppConstants.payReleased,
      ),
    ];

    for (final p in samples) {
      final url = await _authUri('${DbPaths.payments}/${p.id}');
      final res = await http
          .put(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(p.toMap()),
      )
          .timeout(const Duration(seconds: 10));
      await _ensureSuccess(res, 'Seed payment ${p.id}');
    }
  }
}
