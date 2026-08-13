// ============================================================================
// screens/auth/register_screen.dart
// ----------------------------------------------------------------------------
// Staff account creation. The first account created (when the `users`
// collection is empty) is automatically assigned the `admin` role so the NGO
// can bootstrap the system. Subsequent accounts choose a role.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _officeController = TextEditingController();
  String _role = Roles.storekeeper;
  bool _obscure = true;
  bool? _adminExists;

  /// Roles offered in the dropdown. Once an admin exists, the `admin` role
  /// is no longer offered so only the bootstrap (first) account can be admin.
  List<String> get _availableRoles {
    if (_adminExists == true) {
      return Roles.all.where((r) => r != Roles.admin).toList();
    }
    return Roles.all;
  }

  @override
  void initState() {
    super.initState();
    _loadAdminState();
  }

  Future<void> _loadAdminState() async {
    final hasAdmin = await AuthService().hasAdmin();
    if (!mounted) return;
    setState(() {
      _adminExists = hasAdmin;
      // If the stored selection is no longer available, fall back to storekeeper.
      if (hasAdmin && _role == Roles.admin) {
        _role = Roles.storekeeper;
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _officeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    await auth.register(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      name: _nameController.text.trim(),
      role: _role,
      office: _officeController.text.trim(),
    );
    if (auth.error != null) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(auth.error!)));
      }
      return;
    }
    // On success, pop back to the root route so the AuthGate (which now
    // shows the AppShell for the authenticated user) is revealed.
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFf9f9ff),
      appBar: AppBar(title: const Text('Create Account')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter your name'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty || !v.contains('@'))
                        ? 'Enter a valid email'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscure,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscure ? Icons.visibility_off : Icons.visibility,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (v) => (v == null || v.length < 6)
                        ? 'Password must be at least 6 characters'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _officeController,
                    decoration: const InputDecoration(
                      labelText: 'Office / Department',
                      prefixIcon: Icon(Icons.apartment),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter your office'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _role,
                    decoration: const InputDecoration(
                      labelText: 'Role',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                    items: _availableRoles
                        .map(
                          (r) => DropdownMenuItem(
                            value: r,
                            child: Text(_roleLabel(r)),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _role = v ?? _role),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _adminExists == true
                        ? 'An admin already exists, so the admin role is not available.'
                        : 'Note: The very first account created becomes the admin.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF717783),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: auth.isLoading ? null : _submit,
                    child: auth.isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Register'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _roleLabel(String role) {
    switch (role) {
      case Roles.admin:
        return 'Admin';
      case Roles.storekeeper:
        return 'Storekeeper';
      default:
        return role;
    }
  }
}
