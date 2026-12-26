import 'package:flutter/foundation.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/models/payment_model.dart';
import '../../../data/models/project_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/services/database_service.dart';
import '../../../shared/enums/payment_status.dart';

class AdminViewModel extends ChangeNotifier {
  final DatabaseService _db;

  AdminViewModel({DatabaseService? db}) : _db = db ?? DatabaseService();

  int _navIndex = 0;
  String _paymentFilter = 'All';
  List<AppUser> _users = [];
  List<PaymentModel> _payments = [];
  bool _isLoading = false;
  String? _errorMessage;

  int get navIndex => _navIndex;
  String get paymentFilter => _paymentFilter;
  List<AppUser> get users => _users;
  List<PaymentModel> get payments => _payments;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Stream<List<ProjectModel>> get projectsStream => _db.streamProjects();

  /// Bug fix: Sirf pending escrow actions filter karta hai
  List<PaymentModel> get pendingEscrowPayments => _payments
      .where((p) => PaymentStatus.fromString(p.status).isPendingAction)
      .toList();

  /// Jin students ne Pro upgrade ki request bheji hai
  List<AppUser> get pendingProUsers => _users
      .where(
        (u) =>
    u.subscriptionStatus.toLowerCase() ==
        AppConstants.subProPending.toLowerCase(),
  )
      .toList();

  List<PaymentModel> get filteredPayments {
    if (_paymentFilter == 'All') return _payments;
    return _payments.where((p) => p.status == _paymentFilter).toList();
  }

  void setNavIndex(int index) {
    if (_navIndex == index) return;
    _navIndex = index;
    notifyListeners();
  }

  void setPaymentFilter(String filter) {
    if (_paymentFilter == filter) return;
    _paymentFilter = filter;
    notifyListeners();
  }

  Future<void> refreshAdminData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetchedUsers = await _db.fetchAllUsers();
      var fetchedPayments = await _db.fetchAllPayments();
      if (kDebugMode && fetchedPayments.isEmpty) {
        await _db.seedDemoPayments();
        fetchedPayments = await _db.fetchAllPayments();
      }
      _users = fetchedUsers;
      _payments = fetchedPayments;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateProject({
    required String projectId,
    required String title,
    required String description,
    required String budget,
    required String deadline,
    required String status,
  }) async {
    try {
      await _db.updateProjectByAdmin(
        projectId: projectId,
        title: title,
        description: description,
        budget: budget,
        deadline: deadline,
        status: status,
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteProject(String projectId) async {
    try {
      await _db.deleteProjectByAdmin(projectId);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateUser({
    required String uid,
    required String name,
    required String role,
    required String accountStatus,
    required String subscriptionStatus,
  }) async {
    try {
      await _db.updateUserByAdmin(
        uid: uid,
        name: name,
        role: role,
        accountStatus: accountStatus,
        subscriptionStatus: subscriptionStatus,
      );
      await refreshAdminData();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> approvePro(String uid) async {
    try {
      await _db.approveProSubscription(uid);
      await refreshAdminData();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> rejectPro(String uid) async {
    try {
      await _db.rejectProSubscription(uid);
      await refreshAdminData();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> updatePaymentStatus({
    required String paymentId,
    required String status,
  }) async {
    try {
      await _db.updatePaymentStatus(paymentId: paymentId, status: status);
      await refreshAdminData();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }
}
