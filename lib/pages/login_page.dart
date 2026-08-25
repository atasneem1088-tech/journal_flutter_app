import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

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
  bool isResettingPassword = false;
  bool obscurePassword = true;

  // =====================================================
  // LOGIN
  // =====================================================

  Future<void> login() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter email and password'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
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

      switch (e.code) {
        case 'user-not-found':
          message = 'No account found with this email';
          break;

        case 'wrong-password':
          message = 'Incorrect password';
          break;

        case 'invalid-email':
          message = 'Please enter a valid email';
          break;

        case 'invalid-credential':
          message = 'Incorrect email or password';
          break;

        case 'too-many-requests':
          message =
              'Too many attempts. Please try again later';
          break;

        case 'network-request-failed':
          message =
              'Network error. Please check your internet';
          break;

        case 'user-disabled':
          message = 'This account has been disabled';
          break;

        default:
          message = e.message ?? 'Login failed';
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.redAccent,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.redAccent,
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
  // GOOGLE LOGIN
  // =====================================================

  Future<void> loginWithGoogle() async {
    setState(() {
      isLoading = true;
    });

    try {
      final GoogleSignIn googleSignIn = kIsWeb
          ? GoogleSignIn(
              clientId:
                  '360960283201-hng70b09cidvp1u13l6dbluitit9kcsf.apps.googleusercontent.com',
            )
          : GoogleSignIn();

      final GoogleSignInAccount? googleUser =
          await googleSignIn.signIn();

      if (googleUser == null) {
        if (mounted) {
          setState(() {
            isLoading = false;
          });
        }
        return;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final AuthCredential credential =
          GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential =
          await FirebaseAuth.instance
              .signInWithCredential(credential);

      final User user = userCredential.user!;

      final DocumentSnapshot<Map<String, dynamic>> userDocument =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();

      if (!userDocument.exists) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .set({
          'name': user.displayName ?? 'Google User',
          'rollNo': '',
          'email': user.email ?? '',
          'photoURL': user.photoURL ?? '',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const MainPage(),
        ),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.message ?? 'Google Login failed',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Google Login failed: $e',
          ),
          backgroundColor: Colors.redAccent,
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
    final email = emailController.text.trim();

    // Check email field
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter your email first',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    // Basic email validation
    if (!email.contains('@') || !email.contains('.')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter a valid email address',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() {
      isResettingPassword = true;
    });

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email,
      );

      if (!mounted) return;

      // Success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Password reset email sent! Check your inbox or spam folder.',
          ),
          backgroundColor: Color(0xFF176B3A),
          duration: Duration(seconds: 5),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message;

      switch (e.code) {
        case 'invalid-email':
          message =
              'Please enter a valid email address.';
          break;

        case 'user-not-found':
          message =
              'No account found with this email.';
          break;

        case 'too-many-requests':
          message =
              'Too many requests. Please try again later.';
          break;

        case 'network-request-failed':
          message =
              'Network error. Please check your internet connection.';
          break;

        case 'operation-not-allowed':
          message =
              'Email/Password authentication is not enabled in Firebase.';
          break;

        default:
          message =
              e.message ?? 'Unable to send reset email.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.redAccent,
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error: $e',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isResettingPassword = false;
        });
      }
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

          contentPadding:
              const EdgeInsets.symmetric(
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
            // BOTTOM GREEN WAVE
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
                  minHeight:
                      MediaQuery.of(context).size.height -
                          MediaQuery.of(context)
                              .padding
                              .top -
                          MediaQuery.of(context)
                              .padding
                              .bottom,
                ),

                child: Column(
                  children: [

                    // =================================================
                    // LOGO
                    // =================================================

                    Container(
                      width: 125,
                      height: 125,
                      decoration:
                          const BoxDecoration(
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
                      alignment:
                          Alignment.centerRight,

                      child: TextButton(
                        onPressed:
                            (isLoading ||
                                    isResettingPassword)
                                ? null
                                : forgotPassword,

                        child:
                            isResettingPassword
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child:
                                        CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color:
                                          Color(
                                        0xFF176B3A,
                                      ),
                                    ),
                                  )
                                : const Text(
                                    'Forgot Password?',
                                    style:
                                        TextStyle(
                                      color:
                                          Color(
                                        0xFF176B3A,
                                      ),
                                      fontWeight:
                                          FontWeight.bold,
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
                            isLoading
                                ? null
                                : login,

                        style:
                            ElevatedButton.styleFrom(
                          backgroundColor:
                              const Color(
                            0xFF176B3A,
                          ),

                          disabledBackgroundColor:
                              const Color(
                            0xFF9AB7A4,
                          ),

                          foregroundColor:
                              Colors.white,

                          elevation: 0,

                          shape:
                              RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(
                              15,
                            ),
                          ),
                        ),

                        child: isLoading
                            ? const SizedBox(
                                height: 23,
                                width: 23,
                                child:
                                    CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color:
                                      Colors.white,
                                ),
                              )
                            : const Text(
                                'Login',
                                style:
                                    TextStyle(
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
                            color:
                                Color(0xFFD8DDD8),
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
                            color:
                                Color(0xFFD8DDD8),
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
                        onPressed:
                            isLoading
                                ? null
                                : loginWithGoogle,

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
                                BorderRadius.circular(
                              15,
                            ),
                          ),
                        ),

                        child: Row(
                          mainAxisAlignment:
                              MainAxisAlignment
                                  .center,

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
                            color:
                                Color(0xFF555B57),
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
                              color:
                                  Color(0xFF176B3A),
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

class BottomGreenPainter
    extends CustomPainter {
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