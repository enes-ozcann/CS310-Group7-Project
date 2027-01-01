import 'package:flutter/material.dart';
import '../ab_alara/ab_theme.dart';
import '../ss_seyma/ss_validator_utils.dart';
import 'ne_widgets.dart';
import 'package:provider/provider.dart';
import 'providers/ne_auth_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';


//***************************************************************/

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool submitting = false;

  @override
  void initState() {
    super.initState();
    loadEmail();
  }  

  Future<void> loadEmail() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      if (!mounted) return;

      if (emailController.text.isEmpty) {
        emailController.text = prefs.getString('lastEmail') ?? '';
      }
    } catch (e) {
      debugPrint('Could not load email: $e');
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('smartPack'),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        children: [
          const SizedBox(height: 20),
          const AuthHeader(title: 'Welcome Back'),
          const SizedBox(height: 16),
          Form(
            key: formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon: Icon(
                      Icons.email_outlined,
                      color: AppColors.teal,
                    ),
                  ),
                  validator: ValidatorUtils.validateEmail,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    prefixIcon: Icon(
                      Icons.lock_outline,
                      color: AppColors.teal,
                    ),
                  ),
                  validator: (value) =>
                      ValidatorUtils.validateRequired(value, 'Password'),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child:ElevatedButton(
                    onPressed: submitting ? null : () async {
                      if (submitting) return;
                      if (formKey.currentState!.validate()) {
                        setState(() {
                          submitting = true;
                        });
                        try {
                          await context.read<AuthProvider>().signIn(
                            emailController.text.trim(),
                            passwordController.text,
                          );
                        } catch (e) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('$e'),
                            ),
                          );
                        }
                        if (mounted) {
                          setState(() {
                             submitting = false;
                           });
                         }
                       }
                     },
                    child: const Text('Log In'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SignUpScreen(),
                ),
              );
            },
            child: const Text('New user? Create an account'),
          ),
        ],
      ),
    );
  }
}

//***************************************************************/

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final passwordController = TextEditingController();
  final emailController = TextEditingController();
  bool submitting = false;

  @override
  void dispose() {
    nameController.dispose();
    passwordController.dispose();
    emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Account'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const AuthHeader(title: 'Get Started'),
          const SizedBox(height: 10),
          Form(
            key: formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Username',
                    prefixIcon: Icon(
                      Icons.person_outline,
                      color: AppColors.teal,
                    ),
                  ),
                  validator: (value) =>
                      ValidatorUtils.validateRequired(value, 'Username'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon: Icon(
                      Icons.email_outlined,
                      color: AppColors.teal,
                    ),
                  ),
                  validator: ValidatorUtils.validateEmail,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    prefixIcon: Icon(
                      Icons.lock_outline,
                      color: AppColors.teal,
                    ),
                  ),
                  validator: ValidatorUtils.validatePassword,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm Password',
                    prefixIcon: Icon(
                      Icons.lock_outline,
                      color: AppColors.teal,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please confirm your password';
                    }
                    if (value != passwordController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: submitting ? null : () async {
                     if (submitting) return;
                     if (formKey.currentState!.validate()) {
                        setState(() {
                          submitting = true;
                        });
                        try {
                          await context.read<AuthProvider>().signUp(
                            emailController.text.trim(),
                            passwordController.text,
                          );
                          if (!context.mounted) return;
                          Navigator.pop(context);
                        } catch (e) {
                          if (!context.mounted) return;
                         ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('$e'),
                            ),
                          );
                        } 
                          if (mounted) {
                            setState(() {
                              submitting = false;
                            });
                          }
                       }
                      },
                    child: const Text('Create Account'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}