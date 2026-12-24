import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/snackbar_helper.dart';
import '../../../data/models/payment_model.dart';
import '../../../data/models/project_model.dart';
import '../../../data/models/user_model.dart';
import '../../../shared/enums/payment_status.dart';
import '../../../shared/widgets/custom_widgets.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../auth/views/auth_screen.dart';
import '../viewmodels/admin_viewmodel.dart';

import '../../../shared/widgets/delete_account_dialog.dart';
class AdminHomeScreen extends StatefulWidget {
  final AppUser user;
  const AdminHomeScreen({super.key, required this.user});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminViewModel>().refreshAdminData();
    });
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
    final vm = context.read<AdminViewModel>();
    if (vm.navIndex != 0) {
      vm.setNavIndex(0);
      return;
    }
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Exit Admin Panel?'),
        content: const Text('Do you want to exit Earnova or switch account?'),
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
            style: ElevatedButton.styleFrom(minimumSize: const Size(84, 38)),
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

  void _openEditProjectSheet(ProjectModel project) {
    final vm = context.read<AdminViewModel>();
    final titleCtrl = TextEditingController(text: project.title);
    final descCtrl = TextEditingController(text: project.description);
    final budgetCtrl = TextEditingController(text: project.budget);
    final deadlineCtrl = TextEditingController(text: project.deadline);
    const allowedStatuses = [
      AppConstants.statusOpen,
      AppConstants.statusInProgress,
      AppConstants.statusSubmitted,
      AppConstants.statusRevision,
      AppConstants.statusCompleted,
    ];
    String status = allowedStatuses.contains(project.status)
        ? project.status
        : AppConstants.statusOpen;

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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Edit & Moderate Listing',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: budgetCtrl,
                  decoration: const InputDecoration(labelText: 'Budget'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: deadlineCtrl,
                  decoration: const InputDecoration(labelText: 'Deadline'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  items: allowedStatuses
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setModalState(() => status = val);
                  },
                  decoration:
                  const InputDecoration(labelText: 'Listing Status'),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFB91C1C),
                          side: const BorderSide(color: Color(0xFFB91C1C)),
                        ),
                        onPressed: () async {
                          final ok = await vm.deleteProject(project.id);
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (!mounted) return;
                          if (ok) {
                            SnackbarHelper.showSuccess(
                              context,
                              'Listing deleted.',
                            );
                          } else if (vm.errorMessage != null) {
                            SnackbarHelper.showError(context, vm.errorMessage!);
                          }
                        },
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Delete'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          final ok = await vm.updateProject(
                            projectId: project.id,
                            title: titleCtrl.text,
                            description: descCtrl.text,
                            budget: budgetCtrl.text,
                            deadline: deadlineCtrl.text,
                            status: status,
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (!mounted) return;
                          if (ok) {
                            SnackbarHelper.showSuccess(
                              context,
                              'Listing updated!',
                            );
                          } else if (vm.errorMessage != null) {
                            SnackbarHelper.showError(context, vm.errorMessage!);
                          }
                        },
                        child: const Text('Save Changes'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openEditUserSheet(AppUser targetUser) {
    final vm = context.read<AdminViewModel>();
    final nameCtrl = TextEditingController(text: targetUser.name);
    const roles = ['student', 'client', 'admin'];
    const accStatuses = ['Active', 'Suspended'];
    const subStatuses = [
      AppConstants.subFree,
      AppConstants.subProPending,
      AppConstants.subProActive,
      'Expired',
    ];

    String role = roles.contains(targetUser.role) ? targetUser.role : 'student';
    String accountStatus = accStatuses.contains(targetUser.accountStatus)
        ? targetUser.accountStatus
        : 'Active';
    String subStatus = subStatuses.contains(targetUser.subscriptionStatus)
        ? targetUser.subscriptionStatus
        : AppConstants.subFree;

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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Manage User â€¢ ${targetUser.email}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Full Name'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: role,
                items: roles
                    .map(
                      (r) => DropdownMenuItem(
                    value: r,
                    child: Text(r.toUpperCase()),
                  ),
                )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => role = v);
                },
                decoration: const InputDecoration(labelText: 'Role'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: accountStatus,
                items: accStatuses
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => accountStatus = v);
                },
                decoration: const InputDecoration(labelText: 'Account Status'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: subStatus,
                items: subStatuses
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => subStatus = v);
                },
                decoration:
                const InputDecoration(labelText: 'Subscription Status'),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  final ok = await vm.updateUser(
                    uid: targetUser.uid,
                    name: nameCtrl.text,
                    role: role,
                    accountStatus: accountStatus,
                    subscriptionStatus: subStatus,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (!mounted) return;
                  if (ok) {
                    SnackbarHelper.showSuccess(
                      context,
                      'User profile updated!',
                    );
                  } else if (vm.errorMessage != null) {
                    SnackbarHelper.showError(context, vm.errorMessage!);
                  }
                },
                child: const Text('Update User'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kpiBox(String label, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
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

  Widget _buildOverviewTab(AdminViewModel vm, List<ProjectModel> projects) {
    final pendingEscrow = vm.pendingEscrowPayments;
    final pendingPro = vm.pendingProUsers;

    return ListView(
      children: [
        Row(
          children: [
            _kpiBox(
              'Total Users',
              '${vm.users.length}',
              AppColors.primaryGreen,
              Icons.people_outline,
            ),
            const SizedBox(width: 10),
            _kpiBox(
              'Active Posts',
              '${projects.length}',
              const Color(0xFF1D4ED8),
              Icons.work_outline,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _kpiBox(
              'Escrow Queue',
              '${pendingEscrow.length}',
              const Color(0xFFB45309),
              Icons.account_balance_wallet_outlined,
            ),
            const SizedBox(width: 10),
            _kpiBox(
              'Pro Requests',
              '${pendingPro.length}',
              const Color(0xFF7C3AED),
              Icons.workspace_premium_outlined,
            ),
          ],
        ),
        if (pendingPro.isNotEmpty) ...[
          const SizedBox(height: 18),
          const Text(
            'Pending Pro Subscription Approvals',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...pendingPro.map((u) => _proApprovalCard(vm, u)),
        ],
        const SizedBox(height: 18),
        const Text(
          'Pending Escrow & Payment Actions',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (pendingEscrow.isEmpty)
          const Card(
            elevation: 0,
            color: AppColors.surfaceWhite,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'All escrow payments are settled. No pending actions.',
                style: TextStyle(color: AppColors.textMuted),
              ),
            ),
          )
        else
          ...pendingEscrow.take(5).map((pay) => _paymentCard(vm, pay)),
      ],
    );
  }

  Widget _proApprovalCard(AdminViewModel vm, AppUser u) {
    return Card(
      elevation: 0,
      color: AppColors.surfaceWhite,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFDDD6FE)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    u.name.isEmpty ? u.email : u.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                StatusBadge(status: u.subscriptionStatus),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              u.email,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 36),
                    ),
                    onPressed: () async {
                      final ok = await vm.rejectPro(u.uid);
                      if (mounted && ok) {
                        SnackbarHelper.showInfo(
                          context,
                          'Pro request rejected.',
                        );
                      }
                    },
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 36),
                    ),
                    onPressed: () async {
                      final ok = await vm.approvePro(u.uid);
                      if (mounted && ok) {
                        SnackbarHelper.showSuccess(
                          context,
                          'Pro subscription activated!',
                        );
                      }
                    },
                    child: const Text('Approve Pro'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListingsTab(List<ProjectModel> projects) {
    if (projects.isEmpty) {
      return const Center(child: Text('No projects found in database.'));
    }
    return ListView.builder(
      itemCount: projects.length,
      itemBuilder: (context, index) {
        final item = projects[index];
        return ProjectCard(
          project: item,
          onTap: () => _openEditProjectSheet(item),
        );
      },
    );
  }

  Widget _buildUsersTab(AdminViewModel vm) {
    if (vm.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (vm.users.isEmpty) {
      return const Center(child: Text('No registered users found.'));
    }
    return ListView.builder(
      itemCount: vm.users.length,
      itemBuilder: (context, index) {
        final u = vm.users[index];
        final isProPending = u.subscriptionStatus.toLowerCase() ==
            AppConstants.subProPending.toLowerCase();

        return Card(
          elevation: 0,
          color: AppColors.surfaceWhite,
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.borderLight),
          ),
          child: Column(
            children: [
              ListTile(
                title: Text(
                  u.name.isEmpty ? u.email : u.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${u.email}\nRole: ${u.role.toUpperCase()} â€¢ Sub: ${u.subscriptionStatus}',
                ),
                isThreeLine: true,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StatusBadge(status: u.accountStatus),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _openEditUserSheet(u),
                    ),
                  ],
                ),
              ),
              if (isProPending)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 34),
                          ),
                          onPressed: () async {
                            final ok = await vm.rejectPro(u.uid);
                            if (mounted && ok) {
                              SnackbarHelper.showInfo(
                                context,
                                'Pro request rejected.',
                              );
                            }
                          },
                          child: const Text('Reject Pro'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 34),
                          ),
                          onPressed: () async {
                            final ok = await vm.approvePro(u.uid);
                            if (mounted && ok) {
                              SnackbarHelper.showSuccess(
                                context,
                                'Pro subscription activated!',
                              );
                            }
                          },
                          child: const Text('Approve Pro'),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _paymentCard(AdminViewModel vm, PaymentModel pay) {
    final isActionable = PaymentStatus.fromString(pay.status).isPendingAction;

    return Card(
      elevation: 0,
      color: AppColors.surfaceWhite,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.borderLight),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    pay.projectTitle,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                StatusBadge(status: pay.status),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${pay.clientName} â†’ ${pay.studentName}',
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
            const SizedBox(height: 4),
            Text(
              '${pay.amount} â€¢ Via ${pay.method}',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.primaryGreen,
              ),
            ),
            if (isActionable) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                      ),
                      onPressed: () async {
                        final ok = await vm.updatePaymentStatus(
                          paymentId: pay.id,
                          status: AppConstants.payRefunded,
                        );
                        if (mounted && ok) {
                          SnackbarHelper.showInfo(context, 'Payment refunded.');
                        }
                      },
                      child: const Text('Refund'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                      ),
                      onPressed: () async {
                        final ok = await vm.updatePaymentStatus(
                          paymentId: pay.id,
                          status: AppConstants.payReleased,
                        );
                        if (mounted && ok) {
                          SnackbarHelper.showSuccess(
                            context,
                            'Escrow funds released!',
                          );
                        }
                      },
                      child: const Text('Release Funds'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentsTab(AdminViewModel vm) {
    const filters = [
      'All',
      AppConstants.payHeld,
      AppConstants.payPending,
      AppConstants.payReleased,
      AppConstants.payRefunded,
    ];
    final filtered = vm.filteredPayments;

    return Column(
      children: [
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: filters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final f = filters[index];
              final selected = vm.paymentFilter == f;
              return ChoiceChip(
                label: Text(f),
                selected: selected,
                selectedColor: AppColors.primaryGreen,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : AppColors.textDark,
                  fontSize: 12,
                ),
                onSelected: (_) => vm.setPaymentFilter(f),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('No payments in this category.'))
              : ListView.builder(
            itemCount: filtered.length,
            itemBuilder: (context, index) =>
                _paymentCard(vm, filtered[index]),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminViewModel>();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBackAttempt();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Admin Control Center',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                'Escrow, Moderation & Platform Ops',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Refresh Data',
              icon: const Icon(Icons.refresh),
              onPressed: vm.refreshAdminData,
            ),
            IconButton(
              tooltip: 'Sign Out',
              icon: const Icon(Icons.logout),
              onPressed: _logout,
            ),
            IconButton(
              tooltip: 'Delete Account',
              icon: const Icon(Icons.delete_forever, color: Colors.red),
              onPressed: _deleteAccount,
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: vm.navIndex,
          onDestinationSelected: vm.setNavIndex,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.analytics_outlined),
              selectedIcon: Icon(Icons.analytics),
              label: 'Overview',
            ),
            NavigationDestination(
              icon: Icon(Icons.work_outline),
              selectedIcon: Icon(Icons.work),
              label: 'Listings',
            ),
            NavigationDestination(
              icon: Icon(Icons.people_outline),
              selectedIcon: Icon(Icons.people),
              label: 'Users',
            ),
            NavigationDestination(
              icon: Icon(Icons.payments_outlined),
              selectedIcon: Icon(Icons.payments),
              label: 'Escrow',
            ),
          ],
        ),
        body: StreamBuilder<List<ProjectModel>>(
          stream: vm.projectsStream,
          builder: (context, snapshot) {
            final projects = snapshot.data ?? [];
            return Padding(
              padding: const EdgeInsets.all(16),
              child: vm.navIndex == 0
                  ? _buildOverviewTab(vm, projects)
                  : vm.navIndex == 1
                  ? _buildListingsTab(projects)
                  : vm.navIndex == 2
                  ? _buildUsersTab(vm)
                  : _buildPaymentsTab(vm),
            );
          },
        ),
      ),
    );
  }
}
