import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import '../services/auth_service.dart';
import 'main_page.dart';

class LoginPage extends StatefulWidget {
  static const routeName = '/login';
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final authService = AuthService();
  bool isObscure = true;
  bool isSignUp = false;
  bool _initializedArgs = false;
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedArgs) {
      _initializedArgs = true;
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args == 'signup') {
        isSignUp = true;
      }
    }
  }

  Future<void> _syncProfileAndNavigate() async {
    try {
      final profile = await authService.getProfile();
      if (mounted && profile != null) {
        context.read<CartProvider>().updateDeliveryInfo(
          address: (profile['address'] ?? '').toString(),
          phone: (profile['phone'] ?? '').toString(),
        );
      }
    } catch (_) {}

    if (!mounted) return;
    final args = ModalRoute.of(context)?.settings.arguments;
    if ((args == 'return_to_caller' || args == 'signup') &&
        Navigator.canPop(context)) {
      Navigator.pop(context, true);
    } else {
      Navigator.pushNamedAndRemoveUntil(
        context,
        MainPage.routeName,
        (Route<dynamic> route) => false,
      );
    }
  }

  Future<void> login() async {
    try {
      String email = emailController.text.trim();
      String password = passwordController.text;

      bool status = await authService.login(email, password);

      if (status) {
        await _syncProfileAndNavigate();
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Login Failed')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Login Failed')),
      );
    }
  }

  Future<void> signUp() async {
    final username = emailController.text.trim();
    final password = passwordController.text;
    final name = nameController.text.trim();
    final phone = phoneController.text.trim();
    final address = addressController.text.trim();

    if (username.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Username and password are required')),
      );
      return;
    }

    try {
      final status = await authService.register(
        username: username,
        password: password,
        name: name.isEmpty ? username : name,
        phone: phone.isEmpty ? '012 888 999' : phone,
        address: address.isEmpty
            ? 'St. 2004, Sen Sok, Phnom Penh, Cambodia'
            : address,
      );

      if (status) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Welcome, ${name.isEmpty ? username : name}! Account created.')),
          );
        }
        await _syncProfileAndNavigate();
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign Up Failed (username may already exist)')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign Up Failed')),
      );
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    phoneController.dispose();
    addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isSignUp ? 'Create Account' : 'Sign In',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(15.0),
        child: Column(
          children: [
            Image.asset(
              'assets/images/login_logo.png',
              width: isSignUp ? 140 : 240,
              height: isSignUp ? 140 : 240,
              errorBuilder: (_, _, _) => Icon(
                isSignUp ? Icons.person_add_alt_1_outlined : Icons.lock_person_outlined,
                size: 72,
                color: Colors.red,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'អាណាចក្រ ស្ទាយ — ANAJAK STYLE',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 12),
            if (!isSignUp) ...[
              InkWell(
                onTap: () {
                  emailController.text = 'minea';
                  passwordController.text = '123456';
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.amber.shade200),
                  ),
                  child: const Text(
                    'Demo Login: minea / 123456 (Tap to Autofill)',
                    style: TextStyle(fontSize: 12, color: Colors.black87),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (isSignUp) ...[
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Full Name',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
              ),
              const SizedBox(height: 14),
            ],
            TextField(
              controller: emailController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Username',
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: passwordController,
              obscureText: isObscure,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                hintText: 'Password',
                prefixIcon: const Icon(Icons.lock),
                suffixIcon: IconButton(
                  onPressed: () {
                    setState(() {
                      isObscure = !isObscure;
                    });
                  },
                  icon: Icon(
                    isObscure ? Icons.visibility : Icons.visibility_off,
                  ),
                ),
              ),
            ),
            if (isSignUp) ...[
              const SizedBox(height: 14),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Phone Number',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: addressController,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Shipping Address',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
              ),
            ],
            const SizedBox(height: 20),
            InkWell(
              onTap: () {
                if (isSignUp) {
                  signUp();
                } else {
                  login();
                }
              },
              child: Container(
                alignment: Alignment.center,
                width: double.infinity,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isSignUp ? 'Sign Up' : 'Login',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () {
                setState(() {
                  isSignUp = !isSignUp;
                });
              },
              child: Text(
                isSignUp
                    ? 'Already have an account? Sign In'
                    : "Don't have an account? Sign Up",
                style: const TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
