// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'screens/hr_dashboard.dart';
import 'screens/auth_screen.dart';
import 'screens/student_dashboard.dart';
import 'widgets/page_state.dart';
import 'widgets/role_selector.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  String? _verifiedRole;
  String? _verifiedUid;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScreen();
        }

        if (authSnapshot.hasError) {
          logPageError(
            'Auth state',
            authSnapshot.error!,
            authSnapshot.stackTrace,
          );
          return _ErrorScreen(
            message: 'Unable to check your login session.',
            onRetry: () => _restart(context),
          );
        }

        final user = authSnapshot.data;
        if (user == null) {
          _verifiedRole = null;
          _verifiedUid = null;
          return AuthScreen(
            initialRole: 'student',
            authUser: null,
            onRoleVerified: _onRoleVerified,
          );
        }

        if (_verifiedUid == user.uid && _verifiedRole == 'student') {
          return const StudentDashboard();
        }
        if (_verifiedUid == user.uid && _verifiedRole == 'hr') {
          return const HrDashboard();
        }

        return AuthScreen(
          initialRole: 'student',
          authUser: user,
          onRoleVerified: _onRoleVerified,
        );
      },
    );
  }

  void _onRoleVerified(String role) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (!mounted || uid == null) {
      return;
    }
    setState(() {
      _verifiedRole = role;
      _verifiedUid = uid;
    });
  }

  void _restart(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const AuthGate()),
      (_) => false,
    );
  }
}

class LegacyAuthScreen extends StatefulWidget {
  const LegacyAuthScreen({
    super.key,
    required this.initialRole,
    required this.authUser,
    required this.onRoleVerified,
    this.signIn,
    this.register,
    this.loadRole,
    this.signOut,
  });

  final String initialRole;
  final User? authUser;
  final ValueChanged<String> onRoleVerified;
  final Future<String?> Function(String email, String password)? signIn;
  final Future<String?> Function(String email, String password)? register;
  final Future<String?> Function(String uid)? loadRole;
  final Future<void> Function()? signOut;

  @override
  State<LegacyAuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<LegacyAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLogin = true;
  late String _selectedRole;
  bool _isSubmitting = false;
  bool _isCheckingRole = false;
  String? _error;
  String? _checkingUid;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.initialRole;
    final authUser = widget.authUser;
    if (authUser != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _checkRole(authUser.uid);
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant LegacyAuthScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.authUser?.uid != widget.authUser?.uid &&
        widget.authUser != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _checkRole(widget.authUser!.uid);
        }
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      if (_isLogin) {
        final uid = await (widget.signIn ??
            _defaultSignIn)(
          _emailController.text.trim(),
          _passwordController.text,
        );
        if (!mounted) {
          return;
        }
        if (uid == null) {
          setState(() {
            _error = 'Unable to get your account.';
          });
          return;
        }
        await _checkRole(uid);
      } else {
        final uid = await (widget.register ??
            _defaultRegister)(
          _emailController.text.trim(),
          _passwordController.text,
        );
        if (!mounted) {
          return;
        }
        if (uid == null) {
          setState(() {
            _error = 'Unable to create your account.';
          });
          return;
        }
        await _checkRole(uid);
      }
    } on FirebaseAuthException catch (error) {
      debugPrint(
        'FirebaseAuthException code=${error.code} message=${error.message}',
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _error = _authMessage(error);
      });
    } on FirebaseException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = 'Unable to save your profile: ${error.message ?? error.code}';
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = 'Error code: ${_errorCode(error)}';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Future<void> _checkRole(String uid) async {
    if (_checkingUid == uid || _isCheckingRole) {
      return;
    }
    setState(() {
      _checkingUid = uid;
      _isCheckingRole = true;
      _error = null;
    });
    try {
      final role = await (widget.loadRole ?? _defaultLoadRole)(uid);
      if (!mounted) {
        return;
      }
      if (role != null && role == _selectedRole) {
        widget.onRoleVerified(role);
        return;
      }
      final message = role == 'student'
          ? 'This is a student account. Select Student and sign in again.'
          : role == 'hr'
              ? 'This is an HR account. Select HR and sign in again.'
              : 'This account has an invalid role.';
      setState(() {
        _error = message;
      });
      await (widget.signOut ?? _defaultSignOut)();
      if (!mounted) {
        return;
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = 'Unable to check account role: ${_errorCode(error)}';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isCheckingRole = false;
          _checkingUid = null;
        });
      }
    }
  }

  Future<String?> _defaultSignIn(String email, String password) async {
    final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return credential.user?.uid;
  }

  Future<String?> _defaultRegister(String email, String password) async {
    final credential =
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-created',
        message: 'Unable to create your account.',
      );
    }
    await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
      'name': '',
      'email': email,
      'role': 'student',
      'phone': '',
      'city': '',
      'college': '',
      'degree': '',
      'year': '',
      'cgpa': 0,
      'skills': <String, String>{},
      'certifications': <String>[],
      'projects': <Map<String, dynamic>>[],
      'languages': <String>[],
      'preferredRoles': <String>[],
      'jobPreference': '',
      'preferredLocations': <String>[],
      'verifiedSkills': <String, dynamic>{},
      'hrVisible': false,
      'onboardingStep': 0,
      'onboardingComplete': false,
      'weeklyPlans': <String, String>{},
    });
    return user.uid;
  }

  Future<String?> _defaultLoadRole(String uid) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get(const GetOptions(source: Source.server));
    return snapshot.data()?['role']?.toString();
  }

  Future<void> _defaultSignOut() async {
    await FirebaseAuth.instance.signOut();
  }

  String _errorCode(Object error) {
    if (error is FirebaseException) {
      return error.code;
    }
    return error.runtimeType.toString();
  }

  String _authMessage(FirebaseAuthException error) {
    switch (error.code) {
      case 'email-already-in-use':
        return 'An account already exists for this email.';
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'network-request-failed':
        return 'Network error. Check your connection and try again.';
      case 'weak-password':
        return 'Use a stronger password.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait and try again.';
      default:
        return error.message ?? 'Authentication failed.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'SkillSight AI',
                          style: Theme.of(context).textTheme.headlineMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _isLogin
                              ? 'Sign in to prove and grow your skills.'
                              : 'Create your student profile.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        if (_isLogin) ...[
                          RoleSelector(
                            selectedRole: _selectedRole,
                            onChanged: (role) {
                              setState(() {
                                _selectedRole = role;
                              });
                            },
                          ),
                          const SizedBox(height: 16),
                        ],
                        _textField(
                          controller: _emailController,
                          label: 'Email',
                          required: true,
                          email: true,
                        ),
                        const SizedBox(height: 12),
                        _textField(
                          controller: _passwordController,
                          label: 'Password',
                          required: true,
                          password: true,
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 16),
                          RoleErrorMessage(
                            message: _error!,
                          ),
                        ],
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed:
                              _isSubmitting || _isCheckingRole ? null : _submit,
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Text(_isLogin ? 'Sign in' : 'Register'),
                        ),
                        TextButton(
                          onPressed: _isSubmitting
                              ? null
                              : () {
                                  setState(() {
                                    _isLogin = !_isLogin;
                                    _error = null;
                                  });
                                },
                          child: Text(
                            _isLogin
                                ? 'New student? Create account'
                                : 'Already registered? Sign in',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required bool required,
    bool email = false,
    bool password = false,
    bool number = false,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: password,
      keyboardType: number
          ? const TextInputType.numberWithOptions(decimal: true)
          : email
              ? TextInputType.emailAddress
              : TextInputType.text,
      autofillHints: email
          ? const [AutofillHints.email]
          : password
              ? const [AutofillHints.password]
              : null,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (required && text.isEmpty) {
          return '$label is required';
        }
        if (email && !text.contains('@')) {
          return 'Enter a valid email';
        }
        if (password && text.length < 6) {
          return 'Use at least 6 characters';
        }
        if (number) {
          final cgpa = double.tryParse(text);
          if (cgpa == null || cgpa < 0 || cgpa > 10) {
            return 'Enter CGPA between 0 and 10';
          }
        }
        return null;
      },
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

class _ErrorScreen extends StatelessWidget {
  const _ErrorScreen({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ),
        ),
      ),
    );
  }
}
