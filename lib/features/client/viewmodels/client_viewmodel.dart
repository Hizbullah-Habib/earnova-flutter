import 'package:flutter/foundation.dart';
import '../../../data/models/project_model.dart';
import '../../../data/models/proposal_model.dart';
import '../../../data/services/database_service.dart';

class ClientViewModel extends ChangeNotifier {
  final DatabaseService _db;

  ClientViewModel({DatabaseService? db}) : _db = db ?? DatabaseService();

  int _navIndex = 0;
  bool _seeding = false;
  Map<String, int> _proposalCounts = {};
  String? _errorMessage;

  int get navIndex => _navIndex;
  bool get seeding => _seeding;
  Map<String, int> get proposalCounts => _proposalCounts;
  String? get errorMessage => _errorMessage;

  Stream<List<ProjectModel>> get projectsStream => _db.streamProjects();

  Stream<List<ProposalModel>> streamProjectProposals(String projectId) {
    return _db.streamProjectProposals(projectId);
  }

  void setNavIndex(int index) {
    if (_navIndex == index) return;
    _navIndex = index;
    notifyListeners();
  }

  Future<void> loadProposalCounts() async {
    try {
      _proposalCounts = await _db.fetchAllProposalCounts();
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> seedDemoData({
    required String clientId,
    required String clientName,
  }) async {
    _seeding = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _db.seedDemoProjects(
        clientId: clientId,
        clientName: clientName,
      );
      await loadProposalCounts();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _seeding = false;
      notifyListeners();
    }
  }

  Future<bool> createProject({
    required String clientId,
    required String clientName,
    required String type,
    required String title,
    required String description,
    required String budget,
    required String deadline,
    required List<String> skills,
  }) async {
    _errorMessage = null;
    try {
      await _db.createProject(
        clientId: clientId,
        clientName: clientName,
        type: type,
        title: title,
        description: description,
        budget: budget,
        deadline: deadline.trim().isEmpty ? 'Flexible' : deadline.trim(),
        skills: skills,
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> fundEscrow({
    required String projectId,
    required String projectTitle,
    required String clientName,
    required String studentName,
    required String amount,
    required String method,
    required String transactionRef,
  }) async {
    _errorMessage = null;
    try {
      await _db.createEscrowPayment(
        projectId: projectId,
        projectTitle: projectTitle,
        clientName: clientName,
        studentName: studentName,
        amount: amount,
        method: method,
        transactionRef: transactionRef,
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> acceptProposal({
    required String projectId,
    required String studentId,
  }) async {
    _errorMessage = null;
    try {
      await _db.acceptProposal(projectId: projectId, studentId: studentId);
      await loadProposalCounts();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> requestRevision({
    required String projectId,
    required String revisionNote,
  }) async {
    _errorMessage = null;
    try {
      await _db.requestRevision(
        projectId: projectId,
        revisionNote: revisionNote.trim().isEmpty
            ? 'Please revise according to requirements.'
            : revisionNote.trim(),
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> markCompleted(String projectId) async {
    _errorMessage = null;
    try {
      await _db.markCompleted(projectId);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }
}