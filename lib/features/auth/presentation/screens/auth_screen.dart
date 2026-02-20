import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_form_widget.dart';
import '../../domain/models/user_model.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  bool _isSignUp = false;
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    'GrowPath',
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isSignUp ? 'Create your account' : 'Welcome back',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 40),
                  
                  // Auth Form
                  AuthFormWidget(
                    formKey: _formKey,
                    isSignUp: _isSignUp,
                    onSubmit: (email, password, name, role) async {
                      final notifier = ref.read(authProvider.notifier);
                      if (_isSignUp) {
                        await notifier.signUp(email, password, name, role);
                      } else {
                        await notifier.signInWithEmail(email, password);
                      }

                      if (!mounted) return;

                      final nextState = ref.read(authProvider);
                      final user = nextState.user;
                      if (user == null) return;

                      if (user.role == UserRole.parent) {
                        GoRouter.of(context).go('/parent');
                      } else {
                        GoRouter.of(context).go('/kid');
                      }
                    },
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Toggle Sign In/Up
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _isSignUp = !_isSignUp;
                      });
                    },
                    child: Text(
                      _isSignUp 
                        ? 'Already have an account? Sign in'
                        : 'Don\'t have an account? Sign up',
                    ),
                  ),
                  
                  // Onboarding button
                  TextButton.icon(
                    onPressed: () => context.go('/onboarding'),
                    icon: const Icon(Icons.info_outline),
                    label: const Text('What is GrowPath?'),
                  ),
                  
                  // Error Message
                  if (authState.error != null)
                    Container(
                      margin: const EdgeInsets.only(top: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        authState.error!,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
