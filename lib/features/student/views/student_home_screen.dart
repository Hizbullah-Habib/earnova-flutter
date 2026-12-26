import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/skill_matcher.dart';
import '../../../core/utils/snackbar_helper.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/payment_model.dart';
import '../../../data/models/project_model.dart';
import '../../../data/models/user_model.dart';
import '../../../shared/widgets/custom_widgets.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../auth/views/auth_screen.dart';
import '../viewmodels/student_viewmodel.dart';

class StudentHomeScreen extends StatefulWidget {
  final AppUser user;
  const StudentHomeScreen({super.key, required this.user});

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StudentViewModel>().initForStudent(widget.user);
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _displayName(AppUser user) {
    if (user.name.trim().isNotEmpty) return user.name.trim();
    final prefix = user.email.split('@').first;
    return prefix.isEmpty ? 'Student' : prefix;
  }

  Future<void> _logout() async {
    await context.read<AuthViewModel>().signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const AuthScreen()),
          (route) => false,
    );
  }

  Future<void> _onBackAttempt() async {
    final vm = context.read<StudentViewModel>();
    if (vm.navIndex != 0) {
      vm.setNavIndex(0);
      return;
    }
    if (vm.selectedFilter != 'All' || _searchCtrl.text.isNotEmpty) {
      vm.setFilter('All');
      _searchCtrl.clear();
      vm.setSearchQuery('');
      return;
    }

    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Exit Earnova?'),
        content: const Text(
          'Do you want to exit the app or switch accounts?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx, false);
              _logout();
            },
            child: const Text('Switch Account'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(84, 38),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Exit'),
          ),
        ],
      ),
    );

    if (shouldExit == true && mounted) {
      SystemNavigator.pop();
    }
  }

  void _openProUpgradeSheet() {
    if (!kDebugMode) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pro subscriptions are paused pending Google Play Billing setup.')),
      );
      return;
    }
    final vm = context.read<StudentViewModel>();
    final formKey = GlobalKey<FormState>();
    String selectedGateway = 'JazzCash';
    final phoneCtrl = TextEditingController();
    final tidCtrl = TextEditingController();
    bool submitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Upgrade to Earnova Pro',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '${AppConstants.proMonthlyPrice} â€¢ Unlimited Proposals & Priority Badge',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('JazzCash')),
                          selected: selectedGateway == 'JazzCash',
                          selectedColor: AppColors.primaryGreen,
                          labelStyle: TextStyle(
                            color: selectedGateway == 'JazzCash'
                                ? Colors.white
                                : AppColors.textDark,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) =>
                              setModalState(() => selectedGateway = 'JazzCash'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('EasyPaisa')),
                          selected: selectedGateway == 'EasyPaisa',
                          selectedColor: AppColors.primaryGreen,
                          labelStyle: TextStyle(
                            color: selectedGateway == 'EasyPaisa'
                                ? Colors.white
                                : AppColors.textDark,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) => setModalState(
                                () => selectedGateway = 'EasyPaisa',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.mintLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      selectedGateway == 'JazzCash'
                          ? 'Send ${AppConstants.proMonthlyPrice} to JazzCash: ${AppConstants.jazzCashAccount}'
                          : 'Send ${AppConstants.proMonthlyPrice} to EasyPaisa: ${AppConstants.easyPaisaAccount}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Your $selectedGateway Number *',
                      hintText: '03XXXXXXXXX',
                    ),
                    validator: AppValidators.pakistaniPhone,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: tidCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Transaction ID / Reference *',
                      hintText: 'e.g. EP-778899',
                    ),
                    validator: AppValidators.transactionId,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: submitting
                        ? null
                        : () async {
                      if (!formKey.currentState!.validate()) return;
                      setModalState(() => submitting = true);
                      final ok = await vm.requestProUpgrade(
                        method: selectedGateway,
                        senderNumber: phoneCtrl.text,
                        transactionRef: tidCtrl.text,
                      );
                      if (ctx.mounted) {
                        if (ok) {
                          Navigator.pop(ctx);
                        } else {
                          setModalState(() => submitting = false);
                        }
                      }
                      if (!mounted) return;
                      if (ok) {
                        SnackbarHelper.showSuccess(
                          context,
                          'Pro request submitted! Admin will activate shortly.',
                        );
                      } else if (vm.errorMessage != null) {
                        SnackbarHelper.showError(
                          context,
                          vm.errorMessage!,
                        );
                      }
                    },
                    child: submitting
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Text('Submit Pro Upgrade Request'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openEditProfileSheet(AppUser user) {
    final vm = context.read<StudentViewModel>();
    final nameCtrl = TextEditingController(text: user.name);
    final uniCtrl = TextEditingController(text: user.university);
    final skillsCtrl = TextEditingController(text: user.skills);
    final resumeCtrl = TextEditingController(text: user.resumeUrl);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Edit Student Profile',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Full Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: uniCtrl,
                decoration:
                const InputDecoration(labelText: 'University & Program'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: skillsCtrl,
                decoration: const InputDecoration(
                  labelText: 'Skills (e.g. Flutter, Dart, Firebase)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: resumeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Resume / Portfolio Link (Optional)',
                  hintText: 'https://drive.google.com/... or GitHub',
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  final resumeText = resumeCtrl.text.trim();
                  if (resumeText.isNotEmpty) {
                    final urlErr = AppValidators.validUrl(resumeText);
                    if (urlErr != null) {
                      SnackbarHelper.showError(context, urlErr);
                      return;
                    }
                  }
                  final ok = await vm.updateProfile(
                    name: nameCtrl.text,
                    university: uniCtrl.text,
                    skills: skillsCtrl.text,
                    resumeUrl: resumeText,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted && ok) {
                    SnackbarHelper.showSuccess(context, 'Profile updated!');
                  }
                },
                child: const Text('Save Profile'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openProjectSheet(ProjectModel project) {
    final vm = context.read<StudentViewModel>();
    final activeUser = vm.currentUser ?? widget.user;
    final bidCtrl = TextEditingController(text: project.budget);
    final daysCtrl = TextEditingController(text: '5 Days');
    final coverCtrl = TextEditingController();
    final linkCtrl = TextEditingController(text: project.submissionLink);

    final isAssignedToMe = project.assignedStudentId == activeUser.uid;
    final alreadyApplied = vm.appliedProjectIds.contains(project.id);
    final canSubmitWork = isAssignedToMe &&
        (project.status == AppConstants.statusInProgress ||
            project.status == AppConstants.statusRevision);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        project.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    StatusBadge(status: project.status),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Client: ${project.clientName} â€¢ Budget: ${project.budget}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 10),
                Text(project.description),
                if (project.revisionNote.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Revision Note: ${project.revisionNote}',
                      style: const TextStyle(color: Color(0xFFB91C1C)),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (project.status == AppConstants.statusOpen &&
                    !alreadyApplied) ...[
                  if (!vm.canSubmitMoreProposals) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Free Proposal Limit Reached (3/3)',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF92400E),
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Upgrade to Earnova Pro for unlimited proposals.',
                            style: TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _openProUpgradeSheet();
                            },
                            child: const Text('Upgrade to Pro'),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    const Text(
                      'Submit Your Proposal',
                      style:
                      TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: bidCtrl,
                      decoration: const InputDecoration(labelText: 'Your Bid'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: daysCtrl,
                      decoration:
                      const InputDecoration(labelText: 'Delivery Time'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: coverCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Why are you a good fit?',
                      ),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      onPressed: () async {
                        if (coverCtrl.text.trim().isEmpty) {
                          SnackbarHelper.showError(
                            context,
                            'Please write a short cover note.',
                          );
                          return;
                        }
                        final ok = await vm.submitProposal(
                          studentId: activeUser.uid,
                          projectId: project.id,
                          studentName: _displayName(activeUser),
                          bidAmount: bidCtrl.text,
                          deliveryDays: daysCtrl.text,
                          coverLetter: coverCtrl.text,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (!mounted) return;
                        if (ok) {
                          SnackbarHelper.showSuccess(
                            context,
                            'Proposal submitted! Applied jobs: ${vm.appliedCount}',
                          );
                        } else if (vm.errorMessage != null) {
                          SnackbarHelper.showError(context, vm.errorMessage!);
                        }
                      },
                      child: const Text('Send Proposal'),
                    ),
                  ],
                ] else if (alreadyApplied &&
                    project.status == AppConstants.statusOpen) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.mintLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.check_circle, color: AppColors.primaryGreen),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Applied â€” Your proposal has been submitted for this listing.',
                            style: TextStyle(
                              color: AppColors.primaryGreen,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (canSubmitWork) ...[
                  const Text(
                    'Submit Completed Work',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: linkCtrl,
                    decoration: const InputDecoration(
                      labelText: 'GitHub / Demo / Drive Link',
                      hintText: 'https://github.com/...',
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: () async {
                      final urlErr = AppValidators.validUrl(linkCtrl.text);
                      if (urlErr != null) {
                        SnackbarHelper.showError(context, urlErr);
                        return;
                      }
                      final ok = await vm.submitWork(
                        projectId: project.id,
                        submissionLink: linkCtrl.text,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted && ok) {
                        SnackbarHelper.showSuccess(
                          context,
                          'Work submitted for client review!',
                        );
                      }
                    },
                    child: const Text('Submit Deliverable'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildJobCardWithFooter(
      StudentViewModel vm,
      ProjectModel item,
      AppUser activeUser,
      ) {
    final isApplied = vm.appliedProjectIds.contains(item.id);
    final matchScore = SkillMatcher.calculateMatchPercentage(
      studentSkillsRaw: activeUser.skills,
      projectSkills: item.skills,
    );

    final Color matchColor = matchScore >= 70
        ? AppColors.primaryGreen
        : matchScore >= 40
        ? const Color(0xFFB45309)
        : AppColors.textMuted;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProjectCard(
          project: item,
          onTap: () => _openProjectSheet(item),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 12, left: 4, right: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isApplied
                    ? 'Offer sent to client'
                    : 'Tap card to view details & apply',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
              Row(
                children: [
                  if (matchScore > 0)
                    Container(
                      margin: EdgeInsets.only(right: isApplied ? 6 : 0),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: matchColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: matchColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        '$matchScore% Match',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: matchColor,
                        ),
                      ),
                    ),
                  if (isApplied)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.mintLight,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Applied',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildExploreTab(StudentViewModel vm, AppUser activeUser) {
    const filters = ['All', 'Recommended', 'Short Project', 'Job', 'My Activity'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!vm.isPro)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: vm.isProPending
                  ? const Color(0xFFEDE9FE)
                  : AppColors.mintLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Row(
              children: [
                Icon(
                  vm.isProPending
                      ? Icons.hourglass_top_rounded
                      : Icons.workspace_premium_outlined,
                  color: AppColors.primaryGreen,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    vm.isProPending
                        ? 'Pro Upgrade Pending Admin Approval'
                        : 'Free Plan: ${vm.remainingFreeProposals}/${AppConstants.freeMonthlyProposalLimit} proposals left',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (!vm.isProPending)
                  TextButton(
                    onPressed: _openProUpgradeSheet,
                    child: const Text('Upgrade'),
                  ),
              ],
            ),
          ),
        TextField(
          controller: _searchCtrl,
          onChanged: vm.setSearchQuery,
          decoration: InputDecoration(
            hintText: 'Search jobs, projects, or skills...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchCtrl.text.isEmpty
                ? null
                : IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                _searchCtrl.clear();
                vm.setSearchQuery('');
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: filters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final f = filters[index];
              final selected = vm.selectedFilter == f;
              final label = f == 'My Activity' && vm.appliedCount > 0
                  ? 'My Activity (${vm.appliedCount})'
                  : f;
              return ChoiceChip(
                label: Text(label),
                selected: selected,
                selectedColor: AppColors.primaryGreen,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : AppColors.textDark,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) => vm.setFilter(f),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: StreamBuilder<List<ProjectModel>>(
            stream: vm.projectsStream,
            builder: (context, snapshot) {
              final query = vm.searchQuery.trim().toLowerCase();
              final projects = (snapshot.data ?? []).where((p) {
                if (vm.selectedFilter == 'Short Project' &&
                    p.type != 'Short Project') {
                  return false;
                }
                if (vm.selectedFilter == 'Job' && p.type != 'Job') {
                  return false;
                }
                if (vm.selectedFilter == 'My Activity') {
                  final isAssigned = p.assignedStudentId == activeUser.uid;
                  final isApplied = vm.appliedProjectIds.contains(p.id);
                  if (!isAssigned && !isApplied) return false;
                }
                if (query.isEmpty) return true;
                final inTitle = p.title.toLowerCase().contains(query);
                final inDesc = p.description.toLowerCase().contains(query);
                final inSkills = p.skills.any(
                      (s) => s.toLowerCase().contains(query),
                );
                return inTitle || inDesc || inSkills;
              }).toList();

              if (vm.selectedFilter == 'Recommended') {
                projects.sort((a, b) {
                  final scoreB = SkillMatcher.calculateMatchPercentage(
                    studentSkillsRaw: activeUser.skills,
                    projectSkills: b.skills,
                  );
                  final scoreA = SkillMatcher.calculateMatchPercentage(
                    studentSkillsRaw: activeUser.skills,
                    projectSkills: a.skills,
                  );
                  return scoreB.compareTo(scoreA);
                });
              }

              if (projects.isEmpty) {
                return const Center(
                  child: Text(
                    'No matching opportunities found.',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: vm.refreshStudentData,
                child: ListView.builder(
                  itemCount: projects.length,
                  itemBuilder: (context, index) =>
                      _buildJobCardWithFooter(vm, projects[index], activeUser),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEarningsTab(StudentViewModel vm) {
    final heldCount = vm.payments
        .where((p) => p.status == AppConstants.payHeld)
        .length;
    final releasedCount = vm.payments
        .where((p) => p.status == AppConstants.payReleased)
        .length;

    return RefreshIndicator(
      onRefresh: vm.refreshStudentData,
      child: ListView(
        children: [
          Row(
            children: [
              Expanded(
                child: _miniStat(
                  'Held in Escrow',
                  '$heldCount',
                  const Color(0xFFB45309),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _miniStat(
                  'Released',
                  '$releasedCount',
                  AppColors.primaryGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Escrow Payment History',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (vm.payments.isEmpty)
            const Card(
              elevation: 0,
              color: AppColors.surfaceWhite,
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No escrow payments recorded yet. Complete projects to see your payouts here.',
                  style: TextStyle(color: AppColors.textMuted),
                ),
              ),
            )
          else
            ...vm.payments.map((PaymentModel pay) {
              return Card(
                elevation: 0,
                color: AppColors.surfaceWhite,
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AppColors.borderLight),
                ),
                child: ListTile(
                  title: Text(
                    pay.projectTitle,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text('${pay.amount} â€¢ ${pay.method}'),
                  trailing: StatusBadge(status: pay.status),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileTab(StudentViewModel vm, AppUser activeUser) {
    return ListView(
      children: [
        Card(
          elevation: 0,
          color: AppColors.surfaceWhite,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.borderLight),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        _displayName(activeUser),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    StatusBadge(status: activeUser.subscriptionStatus),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  activeUser.email,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
                if (activeUser.university.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('University: ${activeUser.university}'),
                ],
                if (activeUser.skills.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text('Skills: ${activeUser.skills}'),
                ],
                if (activeUser.resumeUrl.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Portfolio: ${activeUser.resumeUrl}',
                    style: const TextStyle(
                      color: AppColors.primaryGreen,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => _openEditProfileSheet(activeUser),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit Profile'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (!vm.isPro && !vm.isProPending)
          ElevatedButton.icon(
            onPressed: _openProUpgradeSheet,
            icon: const Icon(Icons.workspace_premium_outlined),
            label: const Text('Upgrade to Pro (${AppConstants.proMonthlyPrice})'),
          ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFB91C1C),
          ),
          onPressed: _logout,
          icon: const Icon(Icons.logout),
          label: const Text('Sign Out'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<StudentViewModel>();
    final activeUser = vm.currentUser ?? widget.user;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBackAttempt();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hi, ${_displayName(activeUser)}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${activeUser.subscriptionStatus} â€¢ Applied: ${vm.appliedCount}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh),
              onPressed: vm.refreshStudentData,
            ),
            IconButton(
              tooltip: 'Sign Out',
              icon: const Icon(Icons.logout),
              onPressed: _logout,
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: vm.navIndex,
          onDestinationSelected: vm.setNavIndex,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore),
              label: 'Explore',
            ),
            NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: Icon(Icons.account_balance_wallet),
              label: 'Earnings',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: vm.navIndex == 0
              ? _buildExploreTab(vm, activeUser)
              : vm.navIndex == 1
              ? _buildEarningsTab(vm)
              : _buildProfileTab(vm, activeUser),
        ),
      ),
    );
  }
}
