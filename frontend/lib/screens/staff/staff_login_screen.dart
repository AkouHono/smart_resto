import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/api_client.dart';
import '../../services/staff_session.dart';
import 'staff_home_screen.dart';

/// Staff login with the access code (ADMIN_API_KEY on the server).
class StaffLoginScreen extends StatefulWidget {
  const StaffLoginScreen({super.key});

  static const route = '/staff/login';

  @override
  State<StaffLoginScreen> createState() => _StaffLoginScreenState();
}

class _StaffLoginScreenState extends State<StaffLoginScreen> {
  final _code = TextEditingController();
  bool _hidden = true;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (context.read<StaffSession>().isLoggedIn) {
      WidgetsBinding.instance.addPostFrameCallback(
          (_) => Navigator.pushReplacementNamed(context, StaffHomeScreen.route));
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_code.text.trim().isEmpty) {
      setState(() => _error = 'Saisissez le code d\'accès.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context.read<StaffSession>().login(_code.text);
      if (mounted) Navigator.pushReplacementNamed(context, StaffHomeScreen.route);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Espace personnel')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(Icons.lock_outline, size: 48, color: theme.colorScheme.primary),
                const SizedBox(height: 16),
                Text('Réservé au personnel du restaurant',
                    textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
                const SizedBox(height: 24),
                TextField(
                  controller: _code,
                  obscureText: _hidden,
                  autofocus: true,
                  enabled: !_loading,
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: 'Code d\'accès',
                    border: const OutlineInputBorder(),
                    errorText: _error,
                    suffixIcon: IconButton(
                      tooltip: _hidden ? 'Afficher' : 'Masquer',
                      icon: Icon(_hidden ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setState(() => _hidden = !_hidden),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _loading ? null : _submit,
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  child: _loading
                      ? const SizedBox.square(
                          dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                      : const Text('Se connecter'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Sends the user back to the login screen when no staff member is logged in.
class StaffGuard extends StatelessWidget {
  const StaffGuard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.watch<StaffSession>().isLoggedIn;
    if (loggedIn) return child;
    return const StaffLoginScreen();
  }
}
