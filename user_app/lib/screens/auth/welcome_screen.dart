import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/wave_header.dart';
import 'login_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _agreed = false;

  void _openInAppPolicy(String title, String body) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.92,
        builder: (_, scrollCtrl) => Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                ],
              ),
              const Divider(),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollCtrl,
                  child: Text(body, style: const TextStyle(fontSize: 15, height: 1.6)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final theme = ThemeController.instance;

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WaveHeader(height: size.height * 0.50),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 26.0, vertical: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Welcome to 10B',
                    style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Connect with your classmates, share memories, and stay updated on what everyone is studying or working on.',
                    style: TextStyle(fontSize: 15, color: Colors.grey, height: 1.5),
                  ),
                  const Spacer(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Checkbox(
                        value: _agreed,
                        activeColor: theme.primary,
                        onChanged: (v) => setState(() => _agreed = v ?? false),
                      ),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: TextStyle(
                              fontSize: 13.5,
                              color: Theme.of(context).textTheme.bodyMedium?.color,
                            ),
                            children: [
                              const TextSpan(text: 'I agree to the '),
                              TextSpan(
                                text: 'Terms & Conditions',
                                style: const TextStyle(
                                  color: Colors.blue,
                                  fontWeight: FontWeight.bold,
                                  decoration: TextDecoration.underline,
                                  decorationColor: Colors.blue,
                                ),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () => _openInAppPolicy(
                                        'Terms & Conditions',
                                        '1. Community Respect: This app is exclusively for Class 10B batchmates. Be respectful in group and private chats.\n\n'
                                        '2. Content Ownership: Only upload school memories, photos, and videos that respect classmates\' privacy.\n\n'
                                        '3. Security: Screenshots and screen recordings are disabled in the User App to protect member photos and chats.\n\n'
                                        '4. Account Accuracy: Keep your mobile number, location, and study/work details accurate.',
                                      ),
                              ),
                              const TextSpan(text: ' and '),
                              TextSpan(
                                text: 'Privacy Policy',
                                style: const TextStyle(
                                  color: Colors.blue,
                                  fontWeight: FontWeight.bold,
                                  decoration: TextDecoration.underline,
                                  decorationColor: Colors.blue,
                                ),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () => _openInAppPolicy(
                                        'Privacy Policy',
                                        '1. Data Collection: We store your name, mobile number, location, study/work status, profile photo, and shared memories securely in Firebase.\n\n'
                                        '2. Visibility: Your profile details are visible only to authenticated 10B batchmates.\n\n'
                                        '3. Memories Privacy: Photos and videos uploaded to Memories do not display uploader identity on the public feed; only you can delete your uploads from My Profile.\n\n'
                                        '4. Number Change & Deletion: You can update your mobile number anytime after password verification.',
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.bottomRight,
                    child: InkWell(
                      onTap: () {
                        if (!_agreed) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Please tick Terms & Conditions and Privacy Policy to continue.'),
                            ),
                          );
                          return;
                        }
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                        );
                      },
                      borderRadius: BorderRadius.circular(30),
                      child: Opacity(
                        opacity: _agreed ? 1.0 : 0.45,
                        child: Padding(
                          padding: const EdgeInsets.all(6.0),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('Continue', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                              const SizedBox(width: 12),
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(color: theme.primary, shape: BoxShape.circle),
                                child: const Icon(Icons.arrow_forward, color: Colors.white, size: 22),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
