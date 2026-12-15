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
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _agreed = false;

  static const List<Map<String, dynamic>> _slides = [
    {
      'icon': Icons.groups_rounded,
      'title': 'Welcome to 10B',
      'subtitle':
          'Your official Class 10B batch community space. Reconnect with classmates and stay close no matter where life takes you.',
    },
    {
      'icon': Icons.photo_library_rounded,
      'title': 'HD Memories & Moments',
      'subtitle':
          'Share and revisit school photos and videos in original HD quality with your batchmates anytime.',
    },
    {
      'icon': Icons.forum_rounded,
      'title': 'Group & Private Chats',
      'subtitle':
          'Chat with the whole 10B batch or message classmates directly with voice notes, stickers, photos, and videos.',
    },
    {
      'icon': Icons.verified_user_rounded,
      'title': 'Safe & Private Community',
      'subtitle':
          'Protected exclusively for 10B members with screenshot protection and verified batch profiles.',
    },
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openFullScreenPolicy(String title, List<Map<String, String>> sections) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PolicyFullScreenPage(title: title, sections: sections),
      ),
    );
  }

  void _onNextOrGetStarted() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      return;
    }
    if (!_agreed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Please tick Terms & Conditions and Privacy Policy to continue.'),
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final theme = ThemeController.instance;
    final isLastPage = _currentPage == _slides.length - 1;

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              WaveHeader(height: size.height * 0.42),
              Positioned(
                top: MediaQuery.of(context).padding.top + 8,
                right: 16,
                child: !isLastPage
                    ? TextButton(
                        onPressed: () {
                          _pageController.animateToPage(
                            _slides.length - 1,
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeInOut,
                          );
                        },
                        child: const Text(
                          'Skip',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: _slides.length,
              onPageChanged: (idx) => setState(() => _currentPage = idx),
              itemBuilder: (context, index) {
                final slide = _slides[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 26.0, vertical: 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: theme.accent.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          slide['icon'] as IconData,
                          size: 36,
                          color: theme.accent,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        slide['title'] as String,
                        style: const TextStyle(
                            fontSize: 28, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        slide['subtitle'] as String,
                        style: const TextStyle(
                            fontSize: 15, color: Colors.grey, height: 1.5),
                      ),
                      const Spacer(),
                      if (index == _slides.length - 1)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Checkbox(
                              value: _agreed,
                              activeColor: theme.accent,
                              onChanged: (v) =>
                                  setState(() => _agreed = v ?? false),
                            ),
                            Expanded(
                              child: RichText(
                                text: TextSpan(
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.color,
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
                                        ..onTap = () => _openFullScreenPolicy(
                                              'Terms & Conditions',
                                              const [
                                                {
                                                  'heading':
                                                      '1. Community Respect',
                                                  'body':
                                                      'This app is exclusively for Class 10B batchmates. Be respectful in group and private chats.'
                                                },
                                                {
                                                  'heading':
                                                      '2. Content Ownership',
                                                  'body':
                                                      'Only upload school memories, photos, and videos that respect classmates\' privacy.'
                                                },
                                                {
                                                  'heading':
                                                      '3. Security & Screenshot Block',
                                                  'body':
                                                      'Screenshots and screen recordings are disabled in the User App to protect member photos and chats.'
                                                },
                                                {
                                                  'heading':
                                                      '4. Account Accuracy',
                                                  'body':
                                                      'Keep your mobile number, location, and study/work details accurate.'
                                                },
                                              ],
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
                                        ..onTap = () => _openFullScreenPolicy(
                                              'Privacy Policy',
                                              const [
                                                {
                                                  'heading':
                                                      '1. Data Collection',
                                                  'body':
                                                      'We store your name, mobile number, location, study/work status, profile photo, and shared memories securely in Firebase.'
                                                },
                                                {
                                                  'heading': '2. Visibility',
                                                  'body':
                                                      'Your profile details are visible only to authenticated 10B batchmates.'
                                                },
                                                {
                                                  'heading':
                                                      '3. Memories Privacy',
                                                  'body':
                                                      'Photos and videos uploaded to Memories do not display uploader identity on the public feed; only you can delete your uploads from My Profile.'
                                                },
                                                {
                                                  'heading':
                                                      '4. Number Change & Deletion',
                                                  'body':
                                                      'You can update your mobile number anytime after password verification.'
                                                },
                                              ],
                                            ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(26, 8, 26, 22),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: List.generate(_slides.length, (i) {
                    final active = i == _currentPage;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.only(right: 6),
                      width: active ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: active
                            ? theme.accent
                            : Colors.grey.withOpacity(0.35),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    );
                  }),
                ),
                InkWell(
                  onTap: _onNextOrGetStarted,
                  borderRadius: BorderRadius.circular(30),
                  child: Opacity(
                    opacity: (!isLastPage || _agreed) ? 1.0 : 0.45,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: theme.accent,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isLastPage ? 'Get Started' : 'Next',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward,
                              color: Colors.white, size: 20),
                        ],
                      ),
                    ),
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

class PolicyFullScreenPage extends StatelessWidget {
  final String title;
  final List<Map<String, String>> sections;

  const PolicyFullScreenPage({
    super.key,
    required this.title,
    required this.sections,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ThemeController.instance;

    return Scaffold(
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: theme.primary,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24.0),
        children: [
          const SizedBox(height: 12),
          Center(
            child: CircleAvatar(
              radius: 42,
              backgroundColor: theme.primary.withOpacity(0.15),
              child: Icon(
                title.contains('Privacy')
                    ? Icons.privacy_tip_outlined
                    : Icons.description_outlined,
                size: 40,
                color: theme.primary,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: Text(
              title,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 4),
          const Center(
            child: Text(
              '10B Batch Community Guidelines',
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ),
          const SizedBox(height: 24),
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.all(18.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: sections.map((sec) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sec['heading'] ?? '',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          sec['body'] ?? '',
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 14, height: 1.5),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
