// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import '../widgets/role_selector.dart';

typedef AuthSignIn = Future<String?> Function(String email, String password);
typedef AuthRegister = Future<String?> Function(String email, String password);
typedef AuthLoadRole = Future<String?> Function(String uid);
typedef AuthSignOut = Future<void> Function();

class AuthScreen extends StatefulWidget {
  const AuthScreen({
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
  final AuthSignIn? signIn;
  final AuthRegister? register;
  final AuthLoadRole? loadRole;
  final AuthSignOut? signOut;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLogin = true;
  late String _selectedRole;
  bool _isSubmitting = false;
  bool _isCheckingRole = false;
  bool _keepMismatchAfterSignOut = false;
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
  void didUpdateWidget(covariant AuthScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.authUser != null && widget.authUser == null) {
      setState(() {
        _selectedRole = 'student';
        if (!_keepMismatchAfterSignOut) {
          _error = null;
        }
        _keepMismatchAfterSignOut = false;
      });
    }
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
      final uid = _isLogin
          ? await (widget.signIn ?? _defaultSignIn)(
              _emailController.text.trim(),
              _passwordController.text,
            )
          : await (widget.register ?? _defaultRegister)(
              _emailController.text.trim(),
              _passwordController.text,
            );
      if (!mounted) {
        return;
      }
      if (uid == null) {
        setState(() {
          _error = _isLogin
              ? 'Unable to get your account.'
              : 'Unable to create your account.';
        });
        return;
      }
      await _checkRole(uid);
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
      debugPrint('Auth Firestore error code=${error.code} message=$error');
      if (!mounted) {
        return;
      }
      setState(() {
        _error = 'Unable to save your profile: ${error.message ?? error.code}';
      });
    } catch (error, stackTrace) {
      debugPrint('Auth error: $error');
      debugPrintStack(stackTrace: stackTrace, label: 'Auth error stack');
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
      setState(() {
        _error = role == 'student'
            ? 'This is a student account. Select Student and sign in again.'
            : role == 'hr'
            ? 'This is an HR account. Select HR and sign in again.'
            : 'This account has an invalid role.';
      });
      _keepMismatchAfterSignOut = true;
      await (widget.signOut ?? _defaultSignOut)();
      if (!mounted) {
        return;
      }
      setState(() {
        _selectedRole = 'student';
      });
    } catch (error, stackTrace) {
      debugPrint('Role check error: $error');
      debugPrintStack(stackTrace: stackTrace, label: 'Role check stack');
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
    final credential = await FirebaseAuth.instance
        .createUserWithEmailAndPassword(email: email, password: password);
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
        return 'Error code: ${error.code}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.sidebar,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'SkillSight AI',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(color: AppColors.onPrimary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Build skills. Prove what you know.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: AppColors.sidebarText),
                  ),
                  const SizedBox(height: 24),
                  _authForm(context),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _authForm(BuildContext context) {
    return SectionCard(
      padding: const EdgeInsets.all(28),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isLogin ? 'Welcome back' : 'Create your student account',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              _isLogin
                  ? 'Sign in to continue your career guide.'
                  : 'Registration creates a student account.',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 24),
            if (_isLogin) ...[
              RoleSelector(
                selectedRole: _selectedRole,
                onChanged: (role) {
                  setState(() {
                    _selectedRole = role;
                    _error = null;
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
            const SizedBox(height: 16),
            _textField(
              controller: _passwordController,
              label: 'Password',
              required: true,
              password: true,
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              RoleErrorMessage(message: _error!),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _isSubmitting || _isCheckingRole ? null : _submit,
              child: _isSubmitting || _isCheckingRole
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_isLogin ? 'Sign in' : 'Register'),
            ),
            TextButton(
              onPressed: _isSubmitting || _isCheckingRole
                  ? null
                  : () {
                      setState(() {
                        _isLogin = !_isLogin;
                        _selectedRole = 'student';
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
