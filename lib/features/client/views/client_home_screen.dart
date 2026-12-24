import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/snackbar_helper.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/project_model.dart';
import '../../../data/models/proposal_model.dart';
import '../../../data/models/user_model.dart';
import '../../../shared/widgets/custom_widgets.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../auth/views/auth_screen.dart';
import '../viewmodels/client_viewmodel.dart';

import '../../../shared/widgets/delete_account_dialog.dart';
class ClientHomeScreen extends StatefulWidget {
  final AppUser user;
  const ClientHomeScreen({super.key, required this.user});

  @override
  State<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends State<ClientHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ClientViewModel>().loadProposalCounts();
    });
  }

  String get _displayName {
    if (widget.user.name.trim().isNotEmpty) return widget.user.name.trim();
    final prefix = widget.user.email.split('@').first;
    return prefix.isEmpty ? 'Client' : prefix;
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
  Future<void> _deleteAccount() async {
    await showDeleteAccountDialog(
      context: context,
      onDeleted: () {
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const AuthScreen()),
          (route) => false,
        );
      },
    );
  }

  Future<void> _onBackAttempt() async {
    final vm = context.read<ClientViewModel>();
    if (vm.navIndex != 0) {
      vm.setNavIndex(0);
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

  Future<void> _seedDemoData() async {
    final vm = context.read<ClientViewModel>();
    final ok = await vm.seedDemoData(
      clientId: widget.user.uid,
      clientName: _displayName,
    );
    if (!mounted) return;
    if (ok) {
      SnackbarHelper.showSuccess(
        context,
        '4 realistic projects added to database!',
      );
    } else if (vm.errorMessage != null) {
      SnackbarHelper.showError(context, vm.errorMessage!);
    }
  }

  void _openEscrowPaymentSheet(
      ProjectModel project, {
        String studentName = 'Assigned Student',
      }) {
    final vm = context.read<ClientViewModel>();
    final formKey = GlobalKey<FormState>();
    String selectedGateway = 'JazzCash';
    final walletCtrl = TextEditingController();
    final tidCtrl = TextEditingController();
    bool paying = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              'Fund Escrow Payment',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      Text(
                        '${project.title} • ${project.budget}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Select Payment Method',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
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
                              onSelected: (_) => setModalState(
                                    () => selectedGateway = 'JazzCash',
                              ),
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
                              ? 'JazzCash Escrow Account: ${AppConstants.jazzCashAccount} (${AppConstants.escrowAccountTitle})'
                              : 'EasyPaisa Escrow Account: ${AppConstants.easyPaisaAccount} (${AppConstants.escrowAccountTitle})',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: walletCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: 'Your $selectedGateway Mobile Number *',
                          hintText: '03XXXXXXXXX',
                        ),
                        validator: AppValidators.pakistaniPhone,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: tidCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Transaction ID / Reference *',
                          hintText: 'e.g. JC-984312',
                        ),
                        validator: AppValidators.transactionId,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: paying
                            ? null
                            : () async {
                          if (!formKey.currentState!.validate()) return;
                          setModalState(() => paying = true);
                          final ok = await vm.fundEscrow(
                            projectId: project.id,
                            projectTitle: project.title,
                            clientName: _displayName,
                            studentName: studentName,
                            amount: project.budget,
                            method:
                            '$selectedGateway (${walletCtrl.text.trim()})',
                            transactionRef: tidCtrl.text,
                          );
                          if (ctx.mounted) {
                            if (ok) {
                              Navigator.pop(ctx);
                            } else {
                              setModalState(() => paying = false);
                            }
                          }
                          if (!mounted) return;
                          if (ok) {
                            SnackbarHelper.showSuccess(
                              context,
                              'Escrow funded via $selectedGateway! Sent to Admin review.',
                            );
                          } else if (vm.errorMessage != null) {
                            SnackbarHelper.showError(
                              context,
                              vm.errorMessage!,
                            );
                          }
                        },
                        child: paying
                            ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                            : Text('Confirm $selectedGateway Escrow'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openPostProjectSheet() {
    final vm = context.read<ClientViewModel>();
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final budgetCtrl = TextEditingController();
    final deadlineCtrl = TextEditingController();
    final skillsCtrl = TextEditingController();
    String selectedType = 'Short Project';
    bool submitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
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
                        const Text(
                          'Post a Job or Short Project',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: selectedType,
                      items: const [
                        DropdownMenuItem(
                          value: 'Short Project',
                          child: Text('Short Project'),
                        ),
                        DropdownMenuItem(
                          value: 'Job',
                          child: Text('Job'),
                        ),
                      ],
                      onChanged: (val) =>
                          setModalState(() => selectedType = val!),
                      decoration: const InputDecoration(
                        labelText: 'Opportunity Type',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Project Title *',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Description *',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: budgetCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Budget (e.g. 15,000 PKR) *',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: deadlineCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Deadline (e.g. 2026-12-20)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: skillsCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Required Skills (comma separated)',
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: submitting
                          ? null
                          : () async {
                        if (titleCtrl.text.trim().isEmpty ||
                            budgetCtrl.text.trim().isEmpty) {
                          SnackbarHelper.showError(
                            context,
                            'Title and Budget are required.',
                          );
                          return;
                        }
                        setModalState(() => submitting = true);
                        final skills = skillsCtrl.text
                            .split(',')
                            .map((e) => e.trim())
                            .where((e) => e.isNotEmpty)
                            .toList();

                        final ok = await vm.createProject(
                          clientId: widget.user.uid,
                          clientName: _displayName,
                          type: selectedType,
                          title: titleCtrl.text,
                          description: descCtrl.text,
                          budget: budgetCtrl.text,
                          deadline: deadlineCtrl.text,
                          skills: skills,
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
                            'Project published successfully!',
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
                          : const Text('Publish Listing'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openManageProjectSheet(ProjectModel project) {
    final vm = context.read<ClientViewModel>();
    final revisionCtrl = TextEditingController(text: project.revisionNote);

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
                const SizedBox(height: 8),
                Text(
                  project.description,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
                if (project.status == AppConstants.statusInProgress ||
                    project.status == AppConstants.statusSubmitted) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openEscrowPaymentSheet(project);
                      },
                      icon: const Icon(Icons.account_balance_wallet_outlined),
                      label: const Text(
                        'Fund Escrow (JazzCash / EasyPaisa)',
                      ),
                    ),
                  ),
                ],
                if (project.submissionLink.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.mintLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('Submitted Work: ${project.submissionLink}'),
                  ),
                ],
                if (project.status == AppConstants.statusSubmitted) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: revisionCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Revision Note (if needed)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final ok = await vm.requestRevision(
                              projectId: project.id,
                              revisionNote: revisionCtrl.text,
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted && ok) {
                              SnackbarHelper.showInfo(
                                context,
                                'Revision requested.',
                              );
                            }
                          },
                          child: const Text('Request Revision'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            final ok = await vm.markCompleted(project.id);
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted && ok) {
                              SnackbarHelper.showSuccess(
                                context,
                                'Project marked as Completed!',
                              );
                            }
                          },
                          child: const Text('Approve & Complete'),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                const Text(
                  'Student Proposals',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                StreamBuilder<List<ProposalModel>>(
                  stream: vm.streamProjectProposals(project.id),
                  builder: (context, snap) {
                    final proposals = snap.data ?? [];
                    if (proposals.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text('No proposals received yet.'),
                      );
                    }
                    return Column(
                      children: proposals.map((prop) {
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            title: Text(
                              '${prop.studentName} • ${prop.bidAmount}',
                            ),
                            subtitle: Text(
                              '${prop.deliveryDays}\n${prop.coverLetter}',
                            ),
                            isThreeLine: true,
                            trailing: prop.status == 'Pending' &&
                                project.status == AppConstants.statusOpen
                                ? ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(80, 36),
                              ),
                              onPressed: () async {
                                final ok = await vm.acceptProposal(
                                  projectId: project.id,
                                  studentId: prop.studentId,
                                );
                                if (ctx.mounted) Navigator.pop(ctx);
                                if (mounted && ok) {
                                  _openEscrowPaymentSheet(
                                    project,
                                    studentName: prop.studentName,
                                  );
                                }
                              },
                              child: const Text('Accept'),
                            )
                                : StatusBadge(status: prop.status),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _statCard(String label, String count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Text(
              count,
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
      ),
    );
  }

  Widget _buildClientProjectTile(ClientViewModel vm, ProjectModel item) {
    final count = vm.proposalCounts[item.id] ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProjectCard(
          project: item,
          onTap: () => _openManageProjectSheet(item),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 12, left: 4, right: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                count > 0
                    ? '$count student proposal${count == 1 ? '' : 's'} received'
                    : 'No proposals yet',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: count > 0 ? FontWeight.w600 : FontWeight.normal,
                  color: count > 0
                      ? AppColors.primaryGreen
                      : AppColors.textMuted,
                ),
              ),
              const Text(
                'Tap to manage',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProjectsTab(
      ClientViewModel vm,
      List<ProjectModel> myProjects, {
        required bool activeOnly,
      }) {
    final list = activeOnly
        ? myProjects
        .where(
          (p) =>
      p.status == AppConstants.statusInProgress ||
          p.status == AppConstants.statusSubmitted,
    )
        .toList()
        : myProjects;

    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              activeOnly
                  ? Icons.work_history_outlined
                  : Icons.folder_open_outlined,
              size: 42,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 8),
            Text(
              activeOnly
                  ? 'No active/submitted projects right now.'
                  : 'No projects posted yet.',
              style: const TextStyle(color: AppColors.textMuted),
            ),
            if (!activeOnly) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: vm.seeding ? null : _seedDemoData,
                icon: const Icon(Icons.auto_awesome),
                label: Text(
                  vm.seeding
                      ? 'Adding 4 Projects...'
                      : 'Load 4 Sample Projects (Demo)',
                ),
              ),
            ],
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: vm.loadProposalCounts,
      child: ListView.builder(
        itemCount: list.length,
        itemBuilder: (context, index) =>
            _buildClientProjectTile(vm, list[index]),
      ),
    );
  }

  Widget _buildProfileTab(ClientViewModel vm, List<ProjectModel> myProjects) {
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
                Text(
                  _displayName,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.user.email,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
                const SizedBox(height: 10),
                const StatusBadge(status: 'Verified Client'),
                const SizedBox(height: 14),
                Text('Total Posted Listings: ${myProjects.length}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: vm.seeding ? null : _seedDemoData,
          icon: const Icon(Icons.playlist_add_check_rounded),
          label: Text(
            vm.seeding ? 'Seeding Projects...' : 'Seed 4 Sample Projects',
          ),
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
        const SizedBox(height: 10),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFFB91C1C),
            side: const BorderSide(color: Color(0xFFB91C1C)),
          ),
          onPressed: _deleteAccount,
          icon: const Icon(Icons.delete_forever),
          label: const Text('Delete Account'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ClientViewModel>();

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
                'Hi, $_displayName',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Text(
                'Client Workspace • Earnova',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Refresh Proposals',
              icon: const Icon(Icons.refresh),
              onPressed: vm.loadProposalCounts,
            ),
            IconButton(
              tooltip: 'Sign Out',
              icon: const Icon(Icons.logout),
              onPressed: _logout,
            ),
          ],
        ),
        floatingActionButton: vm.navIndex == 2
            ? null
            : FloatingActionButton.extended(
          backgroundColor: AppColors.primaryGreen,
          foregroundColor: Colors.white,
          onPressed: _openPostProjectSheet,
          icon: const Icon(Icons.add),
          label: const Text('Post Project'),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: vm.navIndex,
          onDestinationSelected: vm.setNavIndex,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Listings',
            ),
            NavigationDestination(
              icon: Icon(Icons.pending_actions_outlined),
              selectedIcon: Icon(Icons.pending_actions),
              label: 'Active',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Account',
            ),
          ],
        ),
        body: StreamBuilder<List<ProjectModel>>(
          stream: vm.projectsStream,
          builder: (context, snapshot) {
            final allProjects = snapshot.data ?? [];
            final myProjects = allProjects
                .where((p) => p.clientId == widget.user.uid)
                .toList();

            final openCount = myProjects
                .where((p) => p.status == AppConstants.statusOpen)
                .length;
            final activeCount = myProjects
                .where(
                  (p) =>
              p.status == AppConstants.statusInProgress ||
                  p.status == AppConstants.statusSubmitted,
            )
                .length;
            final completedCount = myProjects
                .where((p) => p.status == AppConstants.statusCompleted)
                .length;

            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _statCard('Open', '$openCount', AppColors.primaryGreen),
                      const SizedBox(width: 8),
                      _statCard(
                        'Active',
                        '$activeCount',
                        const Color(0xFFB45309),
                      ),
                      const SizedBox(width: 8),
                      _statCard(
                        'Done',
                        '$completedCount',
                        const Color(0xFF1D4ED8),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: vm.navIndex == 0
                        ? _buildProjectsTab(vm, myProjects, activeOnly: false)
                        : vm.navIndex == 1
                        ? _buildProjectsTab(
                      vm,
                      myProjects,
                      activeOnly: true,
                    )
                        : _buildProfileTab(vm, myProjects),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
