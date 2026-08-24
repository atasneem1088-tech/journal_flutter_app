import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../main.dart';
import 'signup_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController emailController =
      TextEditingController();

  final TextEditingController passwordController =
      TextEditingController();

  bool isLoading = false;
  bool obscurePassword = true;

  // =====================================================
  // LOGIN
  // =====================================================

  Future<void> login() async {
    if (emailController.text.trim().isEmpty ||
        passwordController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter email and password'),
        ),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const MainPage(),
        ),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      String message = 'Login failed';

      if (e.code == 'user-not-found') {
        message = 'No account found with this email';
      } else if (e.code == 'wrong-password') {
        message = 'Incorrect password';
      } else if (e.code == 'invalid-email') {
        message = 'Please enter a valid email';
      } else if (e.code == 'invalid-credential') {
        message = 'Incorrect email or password';
      } else if (e.code == 'too-many-requests') {
        message = 'Too many attempts. Please try again later';
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // =====================================================
  // FORGOT PASSWORD
  // =====================================================

  Future<void> forgotPassword() async {
    if (emailController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your email first'),
        ),
      );
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: emailController.text.trim(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Password reset link has been sent to your email',
          ),
        ),
      );
    } on FirebaseAuthException catch (e) {
      String message = 'Something went wrong';

      if (e.code == 'user-not-found') {
        message = 'No account found with this email';
      } else if (e.code == 'invalid-email') {
        message = 'Please enter a valid email';
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
        ),
      );
    }
  }

  // =====================================================
  // DISPOSE
  // =====================================================

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // =====================================================
  // TEXT FIELD
  // =====================================================

  Widget customTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return Container(
      height: 58,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE1E6E1),
        ),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        style: const TextStyle(
          fontSize: 15,
          color: Color(0xFF26332B),
        ),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,

          prefixIcon: Icon(
            icon,
            color: const Color(0xFF176B3A),
          ),

          suffixIcon: suffixIcon,

          labelStyle: const TextStyle(
            color: Color(0xFF39443D),
            fontSize: 13,
          ),

          hintStyle: const TextStyle(
            color: Colors.grey,
            fontSize: 14,
          ),

          border: InputBorder.none,

          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 17,
          ),
        ),
      ),
    );
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8F2),

      body: SafeArea(
        child: Stack(
          children: [

            // =================================================
            // BOTTOM GREEN WAVE (background layer, sits behind
            // the scroll content, same length as Sign Up page)
            // =================================================

            Positioned(
              left: 0,
              right: 0,
              bottom: 0,

              child: IgnorePointer(
                child: SizedBox(
                  height: 70,

                  child: CustomPaint(
                    painter: BottomGreenPainter(),
                  ),
                ),
              ),
            ),

            // =================================================
            // MAIN CONTENT
            // =================================================

            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                28,
                20,
                28,
                65,
              ),

              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.of(context).size.height -
                      MediaQuery.of(context).padding.top -
                      MediaQuery.of(context).padding.bottom,
                ),

                child: Column(
                children: [

                  // =================================================
                  // LOGO
                  // =================================================

                  Container(
                    width: 125,
                    height: 125,

                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFFE9F4E7),
                    ),

                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/journal_logo.png',
                        width: 115,
                        height: 115,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // =================================================
                  // TITLE
                  // =================================================

                  const Text(
                    'Welcome Back',
                    textAlign: TextAlign.center,

                    style: TextStyle(
                      fontSize: 29,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF145C32),
                    ),
                  ),

                  const SizedBox(height: 7),

                  const Text(
                    'Login to continue your journaling journey',
                    textAlign: TextAlign.center,

                    style: TextStyle(
                      fontSize: 15,
                      color: Color(0xFF555B57),
                    ),
                  ),

                  const SizedBox(height: 30),

                  // =================================================
                  // EMAIL
                  // =================================================

                  customTextField(
                    controller: emailController,
                    label: 'Email',
                    hint: 'Enter your email',
                    icon: Icons.email_outlined,
                    keyboardType:
                        TextInputType.emailAddress,
                  ),

                  const SizedBox(height: 14),

                  // =================================================
                  // PASSWORD
                  // =================================================

                  customTextField(
                    controller: passwordController,
                    label: 'Password',
                    hint: 'Enter your password',
                    icon: Icons.lock_outline,

                    obscureText: obscurePassword,

                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() {
                          obscurePassword =
                              !obscurePassword;
                        });
                      },

                      icon: Icon(
                        obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,

                        color:
                            const Color(0xFF176B3A),
                      ),
                    ),
                  ),

                  // =================================================
                  // FORGOT PASSWORD
                  // =================================================

                  Align(
                    alignment: Alignment.centerRight,

                    child: TextButton(
                      onPressed: forgotPassword,

                      child: const Text(
                        'Forgot Password?',

                        style: TextStyle(
                          color: Color(0xFF176B3A),
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // =================================================
                  // LOGIN BUTTON
                  // =================================================

                  SizedBox(
                    width: double.infinity,
                    height: 54,

                    child: ElevatedButton(
                      onPressed:
                          isLoading ? null : login,

                      style:
                          ElevatedButton.styleFrom(
                        backgroundColor:
                            const Color(0xFF176B3A),

                        foregroundColor:
                            Colors.white,

                        elevation: 0,

                        shape:
                            RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(15),
                        ),
                      ),

                      child: isLoading
                          ? const SizedBox(
                              height: 23,
                              width: 23,

                              child:
                                  CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Login',

                              style: TextStyle(
                                fontSize: 17,
                                fontWeight:
                                    FontWeight.bold,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  // =================================================
                  // OR
                  // =================================================

                  Row(
                    children: const [

                      Expanded(
                        child: Divider(
                          color: Color(0xFFD8DDD8),
                        ),
                      ),

                      Padding(
                        padding:
                            EdgeInsets.symmetric(
                          horizontal: 14,
                        ),

                        child: Text(
                          'or',

                          style: TextStyle(
                            color: Colors.grey,
                          ),
                        ),
                      ),

                      Expanded(
                        child: Divider(
                          color: Color(0xFFD8DDD8),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // =================================================
                  // GOOGLE
                  // =================================================

                  SizedBox(
                    width: double.infinity,
                    height: 52,

                    child: OutlinedButton(
                      onPressed: () {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Google Login will be connected later',
                            ),
                          ),
                        );
                      },

                      style:
                          OutlinedButton.styleFrom(
                        backgroundColor:
                            Colors.white,

                        side:
                            const BorderSide(
                          color:
                              Color(0xFFE0E3E0),
                        ),

                        shape:
                            RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(15),
                        ),
                      ),

                      child: Row(
                        mainAxisAlignment:
                            MainAxisAlignment.center,

                        children: const [

                          Text(
                            'G',

                            style: TextStyle(
                              fontSize: 21,
                              fontWeight:
                                  FontWeight.bold,
                              color:
                                  Color(0xFF4285F4),
                            ),
                          ),

                          SizedBox(width: 10),

                          Text(
                            'Continue with Google',

                            style: TextStyle(
                              fontSize: 15,
                              color:
                                  Color(0xFF303530),
                              fontWeight:
                                  FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // =================================================
                  // SIGN UP
                  // =================================================

                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.center,

                    children: [

                      const Text(
                        "Don't have an account? ",

                        style: TextStyle(
                          color: Color(0xFF555B57),
                          fontSize: 14,
                        ),
                      ),

                      GestureDetector(
                        onTap: () {
                          Navigator.pushReplacement(
                            context,

                            MaterialPageRoute(
                              builder: (context) =>
                                  const SignupPage(),
                            ),
                          );
                        },

                        child: const Text(
                          'Sign Up',

                          style: TextStyle(
                            color: Color(0xFF176B3A),
                            fontWeight:
                                FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                   const SizedBox(height: 20),
                ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// BOTTOM GREEN WAVE
// =====================================================

class BottomGreenPainter extends CustomPainter {
  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    // =================================================
    // LIGHT GREEN
    // =================================================

    final lightPaint = Paint()
      ..color = const Color(0xFFB8D8B8)
      ..style = PaintingStyle.fill;

    final lightPath = Path();

    lightPath.moveTo(
      0,
      size.height * 0.30,
    );

    lightPath.quadraticBezierTo(
      size.width * 0.25,
      0,
      size.width * 0.50,
      size.height * 0.40,
    );

    lightPath.quadraticBezierTo(
      size.width * 0.75,
      size.height * 0.80,
      size.width,
      size.height * 0.30,
    );

    lightPath.lineTo(
      size.width,
      size.height,
    );

    lightPath.lineTo(
      0,
      size.height,
    );

    lightPath.close();

    canvas.drawPath(
      lightPath,
      lightPaint,
    );

    // =================================================
    // DARK GREEN
    // =================================================

    final darkPaint = Paint()
      ..color = const Color(0xFF176B3A)
      ..style = PaintingStyle.fill;

    final darkPath = Path();

    darkPath.moveTo(
      0,
      size.height * 0.55,
    );

    darkPath.quadraticBezierTo(
      size.width * 0.25,
      size.height * 0.20,
      size.width * 0.50,
      size.height * 0.60,
    );

    darkPath.quadraticBezierTo(
      size.width * 0.75,
      size.height * 0.90,
      size.width,
      size.height * 0.50,
    );

    darkPath.lineTo(
      size.width,
      size.height,
    );

    darkPath.lineTo(
      0,
      size.height,
    );

    darkPath.close();

    canvas.drawPath(
      darkPath,
      darkPaint,
    );
  }

  @override
  bool shouldRepaint(
    covariant CustomPainter oldDelegate,
  ) {
    return false;
  }
}