import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/child_model.dart';
import '../../models/growth_metrics.dart';
import '../../services/auth_service.dart';
import 'package:flutter_animate/flutter_animate.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final AuthService _authService = AuthService();
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = await _authService.signInWithGoogle();
      if (user != null && mounted) {
        await _seedTestDataIfNeeded(user);
        context.go('/home');
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _errorMessage = 'Firebase Error [${e.code}]: ${e.message ?? "No additional details available."}');
    } catch (e) {
      setState(() => _errorMessage = 'Error: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleAnonymousSignIn() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = await _authService.signInAnonymously();
      if (user != null && mounted) {
        await _seedTestDataIfNeeded(user);
        context.go('/home');
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _errorMessage = 'Firebaseエラー [${e.code}]: ${e.message ?? "詳細不明のエラーが発生しました。"}');
    } catch (e) {
      setState(() => _errorMessage = 'エラー: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _seedTestDataIfNeeded(User user) async {
    final children = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('children')
        .limit(1)
        .get();

    if (children.docs.isEmpty) {
      final childRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('children')
          .doc();
      
      await childRef.set(Child(
        id: childRef.id,
        name: "れお",
        birthDate: DateTime.now().subtract(const Duration(days: 365 * 4)),
        gender: "男の子",
        growthMetrics: GrowthMetrics(creativity: 6, logic: 4, physical: 8, language: 5, social: 7, focus: 3),
        interestMetrics: InterestMetrics()
      ).toMap());

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('toys')
          .add({
            'name': 'レゴ / ブロック',
            'category': '組み立て',
            'growthBoost': { 'creativity': 8, 'logic': 7, 'physical': 4, 'focus': 6 },
            'associatedInterests': ['組み立て', 'パズル']
          });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFBF9FF), Color(0xFFE8E4FF)],
              ),
            ),
          ),
          Positioned(
            top: -150,
            right: -100,
            child: CircleAvatar(radius: 200, backgroundColor: Colors.deepPurple.withOpacity(0.05)),
          ),
          Positioned(
            bottom: -100,
            left: -50,
            child: CircleAvatar(radius: 150, backgroundColor: Colors.amber.withOpacity(0.05)),
          ),
          Positioned(
            top: 200,
            left: -80,
            child: CircleAvatar(radius: 100, backgroundColor: Colors.blue.withOpacity(0.03)),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text(
                      'あそびカウンセラー',
                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -2,
                        color: Color(0xFF1D1B20),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '遊びを通じて、お子様の成長を直感的に。',
                      style: TextStyle(fontSize: 16, color: Colors.grey[600], fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 48),
                    Hero(
                      tag: 'login_hero',
                      child: Container(
                        height: 280,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(40),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.deepPurple.withOpacity(0.15),
                              blurRadius: 40,
                              offset: const Offset(0, 20),
                            ),
                          ],
                          image: const DecorationImage(
                            image: AssetImage('assets/images/login_hero.png'),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ).animate(onPlay: (controller) => controller.repeat(reverse: true))
                       .moveY(begin: -10, end: 10, duration: 3.seconds, curve: Curves.easeInOut),
                    ),
                    const SizedBox(height: 64),
                    
                    if (_errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.red.shade100)),
                        child: Text(_errorMessage!, style: TextStyle(color: Colors.red.shade700, fontSize: 14)),
                      ),
                      const SizedBox(height: 24),
                    ],

                    SizedBox(
                      width: double.infinity,
                      height: 64,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _handleGoogleSignIn,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black87,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(color: Colors.deepPurple.withOpacity(0.1)),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (_isLoading)
                              const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                            else ...[
                              Image.network('https://upload.wikimedia.org/wikipedia/commons/5/53/Google_%22G%22_Logo.svg', width: 24, height: 24, errorBuilder: (_, __, ___) => const Icon(Icons.login, color: Colors.blue)),
                              const SizedBox(width: 12),
                              const Text('Googleでログイン', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            ],
                          ],
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 20),
                    const Row(
                      children: [
                        Expanded(child: Divider()),
                        Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('または', style: TextStyle(color: Colors.grey))),
                        Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: OutlinedButton(
                        onPressed: _isLoading ? null : _handleAnonymousSignIn,
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Colors.deepPurple.shade100),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: const Text('ゲストとして試す', style: TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                    ),
                    
                    const SizedBox(height: 48),
                    Text('お困りですか？ help@playcounselor.com', style: TextStyle(color: Colors.grey.shade400, fontSize: 12)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
