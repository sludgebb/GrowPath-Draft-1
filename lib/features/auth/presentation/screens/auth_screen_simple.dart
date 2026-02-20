import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_form_widget_simple.dart';
import '../features/parent/presentation/screens/parent_dashboard_screen.dart';
import '../features/kid/presentation/screens/kid_daily_screen.dart';
import '../features/habit/presentation/screens/habit_selection_screen.dart';
import '../shared/theme/app_theme.dart';
import '../features/auth/domain/models/user_model.dart';

class AuthScreenSimple extends ConsumerStatefulWidget {
  const AuthScreenSimple({super.key});

  @override
  ConsumerState<AuthScreenSimple> createState() => _AuthScreenSimpleState();
}

class _AuthScreenSimpleState extends ConsumerState<AuthScreenSimple> {
  bool _isSignUp = false;
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('GrowPath'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('GrowPath', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              const Text('Authentication'),
              const SizedBox(height: 20),
              AuthFormWidget(
                formKey: _formKey,
                isSignUp: _isSignUp,
                onSubmit: (email, password, name, role) async {
                  if (_isSignUp) {
                    await ref.read(authProvider.notifier).signUp(email, password, name, role);
                  } else {
                    await ref.read(authProvider.notifier).signInWithEmail(email, password);
                  }
                },
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _isSignUp = !_isSignUp;
                      });
                    },
                    child: Text(_isSignUp ? 'Sign In' : 'Sign Up'),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (authState.error != null)
                Text(
                  authState.error!,
                  style: const TextStyle(color: Colors.red),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
