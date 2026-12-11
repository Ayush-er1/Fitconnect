import 'package:flutter/material.dart';

import '../../core/core.dart';

class _DocPage extends StatelessWidget {
  const _DocPage({required this.title, required this.sections});
  final String title;
  final List<(String, String)> sections;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: PageBody(children: [
        const Text('Last updated: 2026',
            style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
        for (final s in sections) ...[
          const SizedBox(height: 20),
          Text(s.$1, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(s.$2, style: const TextStyle(color: AppColors.muted, height: 1.55)),
        ],
        const SizedBox(height: 24),
        Text('Questions? Contact ${AppInfo.supportEmail}',
            style: const TextStyle(color: AppColors.lime)),
      ]),
    );
  }
}

// NOTE: This is a starter template, not legal advice. Have it reviewed and
// host the final text at a public URL for the Google Play listing.
class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});
  @override
  Widget build(BuildContext context) => const _DocPage(title: 'Privacy Policy', sections: [
        ('What we collect',
            'Account details (name, email), profile and health information you enter '
                '(age, height, weight, goals), tracking data (meals, water, workouts, weight), '
                'messages with your trainer, and subscription records.'),
        ('How we use it',
            'To provide the app: calculate targets, show your progress, connect you with '
                'trainers, deliver admin-approved plans and keep the service safe. We do not '
                'sell your personal data or use it for advertising.'),
        ('Who can see it',
            'Your health data is visible only to you and to a trainer you are actively '
                'subscribed to. Administrators can access data only to review plans, verify '
                'trainers and keep the service secure.'),
        ('Storage and security',
            'Data is stored with Google Firebase (Authentication and Cloud Firestore) and '
                'protected by access rules and encrypted in transit.'),
        ('Your choices',
            'You can edit your information in the app at any time and permanently delete your '
                'account and data from Settings > Delete account.'),
        ('Children',
            'FitConnect is not intended for children under 13.'),
      ]);
}

class TermsPage extends StatelessWidget {
  const TermsPage({super.key});
  @override
  Widget build(BuildContext context) => const _DocPage(title: 'Terms of Service', sections: [
        ('Not medical advice',
            'FitConnect provides general fitness and nutrition guidance. It is not a '
                'substitute for professional medical advice. Consult a doctor before starting '
                'a new exercise or diet programme, especially if you have a health condition.'),
        ('Trainers',
            'Trainers are independent professionals. Plans are reviewed by FitConnect '
                'administrators before reaching you, but you remain responsible for training '
                'within your own limits.'),
        ('Subscriptions and payments',
            'Subscriptions last 30 days. In this version payments are simulated for demonstration.'),
        ('Acceptable use',
            'Be respectful. Do not harass others, impersonate a trainer, or misuse the '
                'service. Accounts that break these rules may be removed.'),
        ('Changes',
            'We may update these terms. Continued use means you accept the updated terms.'),
      ]);
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const AppLogo(size: 80),
            const SizedBox(height: 18),
            const PageTitle(AppInfo.name),
            const SizedBox(height: 4),
            const Text('Version ${AppInfo.version}', style: TextStyle(color: AppColors.muted)),
            const SizedBox(height: 18),
            const Text(
              'Connecting fitness lovers with certified trainers.\nTrusted trainers, safe plans, one app.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, height: 1.5),
            ),
            const SizedBox(height: 18),
            const Text('Built with Flutter and Firebase.',
                style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
          ]),
        ),
      ),
    );
  }
}
