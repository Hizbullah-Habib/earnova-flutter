import 'package:flutter/foundation.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/models/payment_model.dart';
import '../../../data/models/project_model.dart';
import '../../../data/models/proposal_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/services/database_service.dart';

class StudentViewModel extends ChangeNotifier {
  final DatabaseService _db;

  StudentViewModel({DatabaseService? db}) : _db = db ?? DatabaseService();

  int _navIndex = 0;
  String _selectedFilter = 'All';
  String _searchQuery = '';
  Set<String> _appliedProjectIds = {};
  List<PaymentModel> _payments = [];
  AppUser? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  int get navIndex => _navIndex;
  String get selectedFilter => _selectedFilter;
  String get searchQuery => _searchQuery;
  Set<String> get appliedProjectIds => _appliedProjectIds;
  int get appliedCount => _appliedProjectIds.length;
  List<PaymentModel> get payments => _payments;
  AppUser? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Stream<List<ProjectModel>> get projectsStream => _db.streamProjects();

  bool get isPro =>
      (_currentUser?.subscriptionStatus ?? '').toLowerCase() ==
          AppConstants.subProActive.toLowerCase();

  bool get isProPending =>
      (_currentUser?.subscriptionStatus ?? '').toLowerCase() ==
          AppConstants.subProPending.toLowerCase();

  bool get canSubmitMoreProposals =>
      isPro || appliedCount < AppConstants.freeMonthlyProposalLimit;

  int get remainingFreeProposals {
    final left = AppConstants.freeMonthlyProposalLimit - appliedCount;
    return left < 0 ? 0 : left;
  }

  void setNavIndex(int index) {
    if (_navIndex == index) return;
    _navIndex = index;
    notifyListeners();
  }

  void setFilter(String filter) {
    if (_selectedFilter == filter) return;
    _selectedFilter = filter;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<void> initForStudent(AppUser initialUser) async {
    _currentUser = initialUser;
    await refreshStudentData();
  }

  Future<void> refreshStudentData() async {
    final uid = _currentUser?.uid;
    if (uid == null) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final freshUser = await _db.getUser(uid);
      if (freshUser != null) {
        _currentUser = freshUser;
      }

      _appliedProjectIds = await _db.fetchAppliedProjectIdsForStudent(uid);

      final studentName = (_currentUser?.name.trim().isNotEmpty ?? false)
          ? _currentUser!.name.trim()
          : (_currentUser?.email.split('@').first ?? '');
      _payments = await _db.fetchPaymentsForStudent(studentName);
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> submitProposal({
    required String studentId,
    required String projectId,
    required String studentName,
    required String bidAmount,
    required String deliveryDays,
    required String coverLetter,
  }) async {
    _errorMessage = null;

    if (!canSubmitMoreProposals) {
      _errorMessage =
      'Free limit reached (${AppConstants.freeMonthlyProposalLimit} proposals). Upgrade to Pro for unlimited proposals.';
      notifyListeners();
      return false;
    }

    try {
      await _db.submitProposal(
        ProposalModel(
          studentId: studentId,
          projectId: projectId,
          studentName: studentName,
          bidAmount: bidAmount.trim(),
          deliveryDays: deliveryDays.trim(),
          coverLetter: coverLetter.trim(),
        ),
      );
      _appliedProjectIds = {..._appliedProjectIds, projectId};
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> submitWork({
    required String projectId,
    required String submissionLink,
  }) async {
    _errorMessage = null;
    try {
      await _db.submitWork(
        projectId: projectId,
        submissionLink: submissionLink,
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> requestProUpgrade({
    required String method,
    required String senderNumber,
    required String transactionRef,
  }) async {
    final uid = _currentUser?.uid;
    if (uid == null) return false;

    _errorMessage = null;
    try {
      await _db.requestProSubscription(
        uid: uid,
        method: method,
        senderNumber: senderNumber,
        transactionRef: transactionRef,
      );
      await refreshStudentData();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProfile({
    required String name,
    required String university,
    required String skills,
    String resumeUrl = '',
  }) async {
    final uid = _currentUser?.uid;
    if (uid == null) return false;

    _errorMessage = null;
    try {
      await _db.updateStudentProfile(
        uid: uid,
        name: name,
        university: university,
        skills: skills,
        resumeUrl: resumeUrl,
      );
      await refreshStudentData();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }
}