import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() =>
      _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final TextEditingController emailController =
      TextEditingController();

  bool isLoading = false;

  // =====================================================
  // SEND RESET EMAIL
  // =====================================================

  Future<void> sendResetLink() async {
    final email = emailController.text.trim();

    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your email'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    if (!email.contains('@') || !email.contains('.')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid email address'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email,
      );

      if (!mounted) return;

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Row(
              children: [
                Icon(
                  Icons.mark_email_read_outlined,
                  color: Color(0xFF176B3A),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Email Sent',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF26332B),
                    ),
                  ),
                ),
              ],
            ),
            content: Text(
              'Password reset link has been sent to:\n\n$email\n\n'
              'Please check your inbox and spam folder.',
              style: const TextStyle(
                fontSize: 14,
                height: 1.5,
                color: Color(0xFF555B57),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text(
                  'OK',
                  style: TextStyle(
                    color: Color(0xFF176B3A),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          );
        },
      );

      if (!mounted) return;

      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message = 'Unable to send reset email';

      switch (e.code) {
        case 'invalid-email':
          message = 'Please enter a valid email address';
          break;

        case 'user-not-found':
          message = 'No account found with this email';
          break;

        case 'too-many-requests':
          message =
              'Too many requests. Please try again later';
          break;

        case 'network-request-failed':
          message =
              'Network error. Please check your internet connection';
          break;

        case 'operation-not-allowed':
          message =
              'Email/Password authentication is not enabled in Firebase';
          break;

        default:
          message = e.message ?? 'Unable to send reset email';
      }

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
  // DISPOSE
  // =====================================================

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8F2),

      appBar: AppBar(
        backgroundColor: const Color(0xFFF4F8F2),
        elevation: 0,

        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Color(0xFF26332B),
            size: 20,
          ),
        ),

        title: const Text(
          'Forgot Password',
          style: TextStyle(
            color: Color(0xFF26332B),
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SafeArea(
        child: Stack(
          children: [
            // =================================================
            // GREEN WAVE (bottom-anchored, fixed 70px strip)
            // =================================================

            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                child: SizedBox(
                  height: 70,
                  child: CustomPaint(
                    painter: ForgotPasswordWavePainter(),
                  ),
                ),
              ),
            ),

            // =================================================
            // CONTENT (now fills full available height so the
            // wave always sits at the true bottom of the screen,
            // even when content is short)
            // =================================================

            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      28,
                      30,
                      28,
                      90,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight:
                            constraints.maxHeight - 30 - 90,
                      ),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.center,

                        children: [
                          // =================================================
                          // ICON
                          // =================================================

                          Container(
                            height: 115,
                            width: 115,

                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFFE5F1E5),
                            ),

                            child: const Icon(
                              Icons.lock_reset_outlined,
                              size: 58,
                              color: Color(0xFF176B3A),
                            ),
                          ),

                          const SizedBox(height: 25),

                          // =================================================
                          // TITLE
                          // =================================================

                          const Text(
                            'Reset Your Password',
                            textAlign: TextAlign.center,

                            style: TextStyle(
                              fontSize: 27,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF145C32),
                            ),
                          ),

                          const SizedBox(height: 10),

                          const Text(
                            'Enter your registered email address and '
                            'we will send you a password reset link.',
                            textAlign: TextAlign.center,

                            style: TextStyle(
                              fontSize: 14,
                              height: 1.5,
                              color: Color(0xFF555B57),
                            ),
                          ),

                          const SizedBox(height: 35),

                          // =================================================
                          // EMAIL
                          // =================================================

                          Container(
                            height: 58,

                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius:
                                  BorderRadius.circular(16),

                              border: Border.all(
                                color: const Color(0xFFE1E6E1),
                              ),
                            ),

                            child: TextField(
                              controller: emailController,

                              keyboardType:
                                  TextInputType.emailAddress,

                              style: const TextStyle(
                                fontSize: 15,
                                color: Color(0xFF26332B),
                              ),

                              decoration:
                                  const InputDecoration(
                                labelText: 'Email',
                                hintText:
                                    'Enter your registered email',

                                prefixIcon: Icon(
                                  Icons.email_outlined,
                                  color: Color(0xFF176B3A),
                                ),

                                labelStyle: TextStyle(
                                  color: Color(0xFF39443D),
                                  fontSize: 13,
                                ),

                                hintStyle: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 14,
                                ),

                                border: InputBorder.none,

                                contentPadding:
                                    EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 17,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 22),

                          // =================================================
                          // SEND RESET LINK
                          // =================================================

                          SizedBox(
                            width: double.infinity,
                            height: 54,

                            child: ElevatedButton(
                              onPressed:
                                  isLoading
                                      ? null
                                      : sendResetLink,

                              style:
                                  ElevatedButton.styleFrom(
                                backgroundColor:
                                    const Color(0xFF176B3A),

                                disabledBackgroundColor:
                                    const Color(0xFF9AB7A4),

                                foregroundColor: Colors.white,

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
                                  : const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment
                                              .center,

                                      children: [
                                        Icon(
                                          Icons
                                              .mark_email_read_outlined,
                                          size: 21,
                                        ),

                                        SizedBox(width: 9),

                                        Text(
                                          'Send Reset Link',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight:
                                                FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),

                          const SizedBox(height: 20),

                          // =================================================
                          // BACK TO LOGIN
                          // =================================================

                          TextButton(
                            onPressed: () {
                              Navigator.pop(context);
                            },

                            child: const Text(
                              'Back to Login',
                              style: TextStyle(
                                color: Color(0xFF176B3A),
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),

                          const SizedBox(height: 25),

                          // =================================================
                          // INFO
                          // =================================================

                          Container(
                            width: double.infinity,

                            padding: const EdgeInsets.all(16),

                            decoration: BoxDecoration(
                              color: const Color(0xFFEAF4E9),

                              borderRadius:
                                  BorderRadius.circular(16),
                            ),

                            child: const Row(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,

                              children: [
                                Icon(
                                  Icons.info_outline,
                                  color: Color(0xFF176B3A),
                                  size: 22,
                                ),

                                SizedBox(width: 10),

                                Expanded(
                                  child: Text(
                                    'After receiving the email, open the '
                                    'reset link and create your new password. '
                                    'If you cannot find the email, check your '
                                    'Spam or Junk folder.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 1.5,
                                      color: Color(0xFF4F5B53),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// GREEN WAVE
// =====================================================

class ForgotPasswordWavePainter
    extends CustomPainter {
  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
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