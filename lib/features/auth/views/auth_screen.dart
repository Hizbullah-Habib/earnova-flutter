import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/snackbar_helper.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/user_model.dart';
import '../../../shared/enums/user_role.dart';
import '../../admin/views/admin_home_screen.dart';
import '../../client/views/client_home_screen.dart';
import '../../student/views/student_home_screen.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../widgets/role_selector.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _universityController = TextEditingController();
  final _skillsController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _universityController.dispose();
    _skillsController.dispose();
    super.dispose();
  }

  void _navigateByRole(AppUser user) {
    final role = UserRole.fromString(user.role);
    final Widget nextScreen;

    switch (role) {
      case UserRole.admin:
        nextScreen = AdminHomeScreen(user: user);
        break;
      case UserRole.client:
        nextScreen = ClientHomeScreen(user: user);
        break;
      case UserRole.student:
        nextScreen = StudentHomeScreen(user: user);
        break;
    }

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => nextScreen),
          (route) => false,
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final vm = context.read<AuthViewModel>();
    final user = await vm.authenticate(
      email: _emailController.text,
      password: _passwordController.text,
      name: _nameController.text,
      university: _universityController.text,
      skills: _skillsController.text,
    );

    if (!mounted) return;

    if (user != null) {
      _navigateByRole(user);
    } else if (vm.errorMessage != null) {
      SnackbarHelper.showError(context, vm.errorMessage!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AuthViewModel>();

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.mintLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.rocket_launch_rounded,
                        color: AppColors.primaryGreen,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppConstants.appName,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                            color: AppColors.primaryGreen,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Text(
                          '${AppConstants.tagline} • Student Freelance Hub',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  vm.isLogin
                      ? 'Welcome back to your workspace.'
                      : 'Create your Earnova account.',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  vm.isLogin
                      ? 'Sign in as a Student, Client, or Admin to open your dashboard.'
                      : 'Choose your role to get started with real-world projects.',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 20),
                if (!vm.isLogin) ...[
                  RoleSelector(
                    selectedRole: vm.selectedRole,
                    onRoleSelected: vm.selectRole,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (v) => AppValidators.requiredField(v, 'Full name'),
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: AppValidators.email,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordController,
                  obscureText: vm.obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        vm.obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: vm.togglePasswordVisibility,
                    ),
                  ),
                  validator: AppValidators.password,
                ),
                if (!vm.isLogin && vm.selectedRole == UserRole.student) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _universityController,
                    decoration: const InputDecoration(
                      labelText: 'University & Program',
                      prefixIcon: Icon(Icons.account_balance_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _skillsController,
                    decoration: const InputDecoration(
                      labelText: 'Core Skills (e.g. Flutter, Dart, UI/UX)',
                      prefixIcon: Icon(Icons.code_rounded),
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                ElevatedButton(
                  onPressed: vm.isLoading ? null : _submit,
                  child: vm.isLoading
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : Text(vm.isLogin ? 'Sign In' : 'Create Account'),
                ),
                const SizedBox(height: 12),
                Center(
                  child: TextButton(
                    onPressed: vm.isLoading ? null : vm.toggleAuthMode,
                    child: Text(
                      vm.isLogin
                          ? 'New to Earnova? Create an Account'
                          : 'Already have an account? Sign In',
                      style: const TextStyle(
                        color: AppColors.primaryGreen,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}