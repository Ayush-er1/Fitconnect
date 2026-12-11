import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/core.dart';
import '../../data/data.dart';

// splash
class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});
  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2900));

  @override
  void initState() {
    super.initState();
    if (introDone.value) {
      _c.value = 1; // already played this launch: show the finished logo straight away
    } else {
      _c.forward().whenComplete(() => introDone.value = true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF05070A),
      body: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          final strike = seg(t, 0.14, 0.40);
          final settle = seg(t, 0.38, 0.58);
          final word = Curves.easeOutCubic.transform(seg(t, 0.52, 0.74));
          final tag = seg(t, 0.70, 0.88);
          final flash = lightningFlicker(strike).$2;
          return Stack(children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.2),
                    radius: 0.9,
                    colors: [AppColors.lime.o(0.10 * settle + flash * 0.5), Colors.transparent],
                  ),
                ),
              ),
            ),
            Positioned.fill(child: ColoredBox(color: AppColors.lime.o(flash * 0.35))),
            Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                LightningMark(size: 96, strike: strike, settle: settle),
                const SizedBox(height: 24),
                Opacity(
                  opacity: word,
                  child: Transform.translate(
                    offset: Offset(0, (1 - word) * 14),
                    child: const Wordmark(size: 30),
                  ),
                ),
                const SizedBox(height: 10),
                Opacity(
                  opacity: tag,
                  child: Text('TRAIN.  TRACK.  CONNECT.',
                      style: AppText.eyebrow.copyWith(letterSpacing: 2.2, fontSize: 10.5)),
                ),
                const SizedBox(height: 34),
                // Escape hatch if a profile document is missing or the network is down.
                FutureBuilder(
                  future: Future.delayed(const Duration(seconds: 8)),
                  builder: (context, snap) => snap.connectionState == ConnectionState.done
                      ? TextButton(
                          onPressed: () => ref.read(authServiceProvider).signOut(),
                          child: const Text('Taking long? Sign out'),
                        )
                      : const SizedBox(height: 48),
                ),
              ]),
            ),
          ]);
        },
      ),
    );
  }
}

//  onboarding
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});
  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final _ctrl = PageController();
  int _i = 0;

  static const _pages = [
    (Icons.verified_user_rounded, 'Trusted trainers',
        'Browse verified, certified trainers and pick the one that fits your goal and budget.'),
    (Icons.shield_moon_rounded, 'Safe, admin-approved plans',
        'Every workout and diet plan is reviewed before it reaches you.'),
    (Icons.insights_rounded, 'Track real progress',
        'Calories, macros, water, workouts and body weight in one clean dashboard.'),
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(sharedPrefsProvider).setBool('onboarded', true);
    if (mounted) context.go('/welcome');
  }

  @override
  Widget build(BuildContext context) {
    final last = _i == _pages.length - 1;
    return Scaffold(
      body: GlowBackground(
        child: SafeArea(
          child: Column(children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _finish,
                style: TextButton.styleFrom(foregroundColor: AppColors.muted),
                child: const Text('Skip'),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _ctrl,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _i = i),
                itemBuilder: (_, i) {
                  final p = _pages[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          color: AppColors.lime.o(0.10),
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.lime.o(0.30)),
                          boxShadow: [
                            BoxShadow(color: AppColors.lime.o(0.08), blurRadius: 30),
                          ],
                        ),
                        child: Icon(p.$1, size: 64, color: AppColors.lime),
                      ),
                      const SizedBox(height: 36),
                      Text(p.$2,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                              fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
                      const SizedBox(height: 12),
                      Text(p.$3,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: AppColors.muted, fontSize: 14.5, height: 1.5)),
                    ]),
                  );
                },
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < _pages.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.all(4),
                  width: i == _i ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i == _i ? AppColors.lime : AppColors.border,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
            ]),
            Padding(
              padding: const EdgeInsets.all(24),
              child: PrimaryButton(
                label: last ? 'Get started' : 'Next',
                onPressed: () => last
                    ? _finish()
                    : _ctrl.nextPage(
                        duration: const Duration(milliseconds: 300), curve: Curves.easeOut),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// shared pieces
class _TagPill extends StatelessWidget {
  const _TagPill(this.text, {this.dot = false});
  final String text;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surface.o(0.85),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (dot) ...[
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(color: AppColors.lime, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
        ],
        Text(text,
            style: GoogleFonts.inter(
                fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.0)),
      ]),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  const _FeatureChip(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 15, color: AppColors.lime),
        const SizedBox(width: 7),
        Text(label,
            style: GoogleFonts.inter(
                fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
      ]),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 20)),
      ),
    );
  }
}

/// A field with its label above it (like the sign-in design).
class _Field extends StatelessWidget {
  const _Field({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label,
          style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      child,
    ]);
  }
}

class _AuthScaffold extends StatelessWidget {
  const _AuthScaffold({
    required this.pill,
    required this.title,
    required this.subtitle,
    required this.child,
    this.footer,
  });
  final String pill, title, subtitle;
  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlowBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const AppLogo(size: 38),
                const SizedBox(width: 10),
                const Wordmark(size: 20),
                const Spacer(),
                _CircleButton(
                  icon: Icons.close_rounded,
                  onTap: () => context.canPop() ? context.pop() : context.go('/welcome'),
                ),
              ]),
              const SizedBox(height: 34),
              FadeSlide(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _TagPill(pill, dot: true),
                  const SizedBox(height: 16),
                  Text(title,
                      style: GoogleFonts.inter(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.8,
                          height: 1.1)),
                  const SizedBox(height: 10),
                  Text(subtitle,
                      style: const TextStyle(color: AppColors.muted, fontSize: 13.5, height: 1.5)),
                ]),
              ),
              const SizedBox(height: 26),
              FadeSlide(
                delayMs: 90,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.cardHi, AppColors.card],
                    ),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: AppColors.border),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.o(0.30), blurRadius: 24, offset: const Offset(0, 10)),
                    ],
                  ),
                  child: child,
                ),
              ),
              if (footer != null) ...[
                const SizedBox(height: 18),
                Center(child: footer!),
              ],
              const SizedBox(height: 14),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.lock_rounded, size: 13, color: AppColors.muted),
                const SizedBox(width: 6),
                Text('Secure sign in. Your data stays private.', style: AppText.caption),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------- welcome
/// Welcome hero: the bolt strikes on, settles into its logo tile, then floats gently.
class _WelcomeBolt extends StatefulWidget {
  const _WelcomeBolt();
  @override
  State<_WelcomeBolt> createState() => _WelcomeBoltState();
}

class _WelcomeBoltState extends State<_WelcomeBolt> with TickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  late final AnimationController _p =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) _p.repeat(reverse: true);
    });
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    _p.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_c, _p]),
      builder: (context, _) {
        final t = _c.value;
        final strike = seg(t, 0.05, 0.55);
        final settle = seg(t, 0.5, 1.0);
        final pulse = Curves.easeInOut.transform(_p.value);
        final flash = lightningFlicker(strike).$2;
        return SizedBox(
          width: 190,
          height: 190,
          child: Stack(alignment: Alignment.center, children: [
            Container(
              width: 164,
              height: 164,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.lime.o(0.04 + 0.03 * pulse + flash * 0.25),
                border: Border.all(color: AppColors.lime.o(0.12 + 0.08 * settle)),
                boxShadow: [
                  BoxShadow(
                      color: AppColors.lime.o(0.05 + 0.04 * pulse + flash * 0.3), blurRadius: 40),
                ],
              ),
            ),
            Transform.translate(
              offset: Offset(0, -4 * pulse),
              child: LightningMark(size: 94, strike: strike, settle: settle),
            ),
          ]),
        );
      },
    );
  }
}

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlowBackground(
        alignment: const Alignment(0, -0.45),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 18),
            child: Column(children: [
              Row(children: [
                const AppLogo(size: 38),
                const SizedBox(width: 10),
                const Wordmark(size: 20),
                const Spacer(),
                TextButton(
                  onPressed: () => context.push('/signin'),
                  child: const Text('Log in', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ]),
              Expanded(
                child: Center(
                  child: const _WelcomeBolt(),
                ),
              ),
              FadeSlide(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('Train smarter.\nEat better.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                          fontSize: 28, fontWeight: FontWeight.w700, height: 1.12, letterSpacing: -0.8)),
                  const SizedBox(height: 10),
                  const Text(
                    'Connect with verified coaches, follow admin-approved diet and workout '
                    'plans, and track every meal and glass of water.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, fontSize: 13.5, height: 1.5),
                  ),
                  const SizedBox(height: 16),
                  const Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FeatureChip(Icons.groups_rounded, 'TRAINERS'),
                      _FeatureChip(Icons.show_chart_rounded, 'TRACKING'),
                      _FeatureChip(Icons.emoji_events_rounded, 'GOALS'),
                    ],
                  ),
                  const SizedBox(height: 20),
                  PrimaryButton(
                    label: 'Get started',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: () => context.push('/signup'),
                  ),
                  const SizedBox(height: 10),
                  PrimaryButton(
                    label: 'I already have an account',
                    outlined: true,
                    onPressed: () => context.push('/signin'),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

// sign in
class SignInPage extends ConsumerStatefulWidget {
  const SignInPage({super.key});
  @override
  ConsumerState<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends ConsumerState<SignInPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _loading = false, _hide = true;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(authServiceProvider).signIn(_email.text, _pass.text);
      // The router redirects automatically once auth state changes.
    } catch (e) {
      if (mounted) toast(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      pill: 'MEMBER ACCESS',
      title: 'Welcome back',
      subtitle: 'Sign in to see your plan, log today\'s meals and chat with your trainer.',
      footer: Row(mainAxisSize: MainAxisSize.min, children: [
        const Text("Don't have an account?", style: TextStyle(color: AppColors.muted)),
        TextButton(
          onPressed: () => context.pushReplacement('/signup'),
          child: const Text('Sign Up', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
      ]),
      child: Form(
        key: _form,
        child: Column(children: [
          _Field(
            label: 'Email',
            child: TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                  hintText: 'user@email.com', prefixIcon: Icon(Icons.mail_outline_rounded)),
              validator: vEmail,
            ),
          ),
          const SizedBox(height: 16),
          _Field(
            label: 'Password',
            child: TextFormField(
              controller: _pass,
              obscureText: _hide,
              autofillHints: const [AutofillHints.password],
              decoration: InputDecoration(
                hintText: 'Your password',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  icon: Icon(_hide ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                  onPressed: () => setState(() => _hide = !_hide),
                ),
              ),
              validator: (v) => vRequired(v, 'Password'),
              onFieldSubmitted: (_) => _submit(),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
                onPressed: () => context.push('/forgot'), child: const Text('Forgot password?')),
          ),
          const SizedBox(height: 4),
          PrimaryButton(
              label: 'Sign In', icon: Icons.bolt_rounded, loading: _loading, onPressed: _submit),
        ]),
      ),
    );
  }
}

//  sign up
class SignUpPage extends ConsumerStatefulWidget {
  const SignUpPage({super.key});
  @override
  ConsumerState<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends ConsumerState<SignUpPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  UserRole _role = UserRole.client;
  bool _loading = false, _hide = true, _agree = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (!_agree) {
      toast(context, 'Please accept the Terms and Privacy Policy.', error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      await ref.read(authServiceProvider).signUp(
            name: _name.text,
            email: _email.text,
            password: _pass.text,
            role: _role,
          );
      // The router now sends the user to the check-your-email screen.
    } catch (e) {
      if (mounted) toast(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      pill: 'NEW MEMBER',
      title: 'Create your\naccount',
      subtitle: "Join as a client or a trainer. We'll email you a link to confirm your address.",
      footer: Row(mainAxisSize: MainAxisSize.min, children: [
        const Text('Already have an account?', style: TextStyle(color: AppColors.muted)),
        TextButton(
          onPressed: () => context.pushReplacement('/signin'),
          child: const Text('Sign In', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
      ]),
      child: Form(
        key: _form,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _RoleToggle(value: _role, onChanged: (r) => setState(() => _role = r)),
          const SizedBox(height: 10),
          Row(children: [
            Icon(_role == UserRole.client ? Icons.auto_graph_rounded : Icons.workspace_premium_rounded,
                size: 14, color: AppColors.lime),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _role == UserRole.client
                    ? 'Get a coach, a personal plan and daily tracking.'
                    : 'Coach clients, build plans and grow your practice.',
                style: AppText.caption,
              ),
            ),
          ]),
          const SizedBox(height: 18),
          _Field(
            label: 'Full name',
            child: TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                  hintText: 'Your name', prefixIcon: Icon(Icons.person_outline_rounded)),
              validator: (v) => vRequired(v, 'Name'),
            ),
          ),
          const SizedBox(height: 16),
          _Field(
            label: 'Email',
            child: TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                  hintText: 'user@email.com', prefixIcon: Icon(Icons.mail_outline_rounded)),
              validator: vEmail,
            ),
          ),
          const SizedBox(height: 16),
          _Field(
            label: 'Password',
            child: TextFormField(
              controller: _pass,
              obscureText: _hide,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'At least 8 characters',
                helperText: 'Use letters and numbers',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  icon: Icon(_hide ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                  onPressed: () => setState(() => _hide = !_hide),
                ),
              ),
              validator: vPassword,
            ),
          ),
          _StrengthBar(_pass.text),
          const SizedBox(height: 10),
          Row(children: [
            Checkbox(value: _agree, onChanged: (v) => setState(() => _agree = v ?? false)),
            Expanded(
              child: Wrap(children: [
                const Text('I agree to the ', style: TextStyle(color: AppColors.muted)),
                GestureDetector(
                    onTap: () => context.push('/terms'),
                    child: const Text('Terms',
                        style: TextStyle(color: AppColors.lime, fontWeight: FontWeight.w600))),
                const Text(' and ', style: TextStyle(color: AppColors.muted)),
                GestureDetector(
                    onTap: () => context.push('/privacy'),
                    child: const Text('Privacy Policy',
                        style: TextStyle(color: AppColors.lime, fontWeight: FontWeight.w600))),
              ]),
            ),
          ]),
          if (_role == UserRole.trainer)
            const Padding(
              padding: EdgeInsets.only(top: 6, bottom: 6),
              child: Text(
                'Trainer profiles are verified by an admin before clients can see them.',
                style: TextStyle(color: AppColors.warn, fontSize: 13),
              ),
            ),
          const SizedBox(height: 14),
          PrimaryButton(
              label: 'Create Account',
              icon: Icons.bolt_rounded,
              loading: _loading,
              onPressed: _submit),
        ]),
      ),
    );
  }
}

class _RoleToggle extends StatelessWidget {
  const _RoleToggle({required this.value, required this.onChanged});
  final UserRole value;
  final ValueChanged<UserRole> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget seg(UserRole r, IconData icon, String label) {
      final sel = value == r;
      return Expanded(
        child: GestureDetector(
          onTap: () => onChanged(r),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 46,
            decoration: BoxDecoration(
              color: sel ? AppColors.lime : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 18, color: sel ? AppColors.bg : AppColors.muted),
              const SizedBox(width: 8),
              Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: sel ? AppColors.bg : AppColors.muted)),
            ]),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(children: [
        seg(UserRole.client, Icons.person_rounded, 'Client'),
        seg(UserRole.trainer, Icons.fitness_center_rounded, 'Trainer'),
      ]),
    );
  }
}

/// Three-segment password strength indicator shown under the sign-up password.
class _StrengthBar extends StatelessWidget {
  const _StrengthBar(this.password);
  final String password;

  @override
  Widget build(BuildContext context) {
    if (password.isEmpty) return const SizedBox.shrink();
    var score = 0;
    if (password.length >= 8) score++;
    if (RegExp(r'[A-Za-z]').hasMatch(password) && RegExp(r'\d').hasMatch(password)) score++;
    if (password.length >= 12 || RegExp(r'[^A-Za-z0-9]').hasMatch(password)) score++;
    final level = score <= 1 ? 0 : score - 1; // 0 weak, 1 okay, 2 strong
    const colors = [AppColors.danger, AppColors.warn, AppColors.lime];
    const labels = ['Weak', 'Okay', 'Strong'];
    final c = colors[level];
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(children: [
        for (var n = 0; n < 3; n++)
          Expanded(
            child: Container(
              height: 4,
              margin: EdgeInsets.only(right: n < 2 ? 6 : 0),
              decoration: BoxDecoration(
                color: n <= level ? c : AppColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        const SizedBox(width: 10),
        Text(labels[level],
            style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

// ------------------------------------------------------------- verify email
/// Shown to new accounts until they open the confirmation link emailed to them.
/// It re-checks every few seconds and whenever the app returns to the
/// foreground, so the app continues on its own once the link has been opened.
class VerifyEmailPage extends ConsumerStatefulWidget {
  const VerifyEmailPage({super.key});
  @override
  ConsumerState<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends ConsumerState<VerifyEmailPage>
    with WidgetsBindingObserver {
  Timer? _poll, _tick;
  int _cooldown = 0;
  bool _checking = false, _sending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _poll = Timer.periodic(const Duration(seconds: 4), (_) => _check(silent: true));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check(silent: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _check({bool silent = false}) async {
    if (_checking) return;
    _checking = true;
    if (!silent) setState(() {});
    try {
      final auth = ref.read(authServiceProvider);
      final ok = await auth.refreshVerified();
      if (!mounted) return;
      if (ok) {
        // The router sends the user on as soon as the profile is updated.
        await auth.markEmailVerified();
        return;
      }
      if (!silent) {
        toast(context, 'Not verified yet. Open the link in your email first.', error: true);
      }
    } catch (e) {
      if (!silent && mounted) toast(context, friendlyError(e), error: true);
    } finally {
      _checking = false;
      if (!silent && mounted) setState(() {});
    }
  }

  Future<void> _resend() async {
    if (_cooldown > 0 || _sending) return;
    setState(() => _sending = true);
    try {
      await ref.read(authServiceProvider).sendVerification();
      if (!mounted) return;
      toast(context, 'Verification email sent. Check your inbox and spam folder.');
      _startCooldown();
    } catch (e) {
      if (mounted) toast(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _startCooldown() {
    setState(() => _cooldown = 60);
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _cooldown--);
      if (_cooldown <= 0) t.cancel();
    });
  }

  @override
  Widget build(BuildContext context) {
    final email = ref.watch(authStateProvider).valueOrNull?.email ?? 'your email';
    final sendErr = ref.read(authServiceProvider).lastSendError;
    return Scaffold(
      body: GlowBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
            child: Column(children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: AppColors.lime.o(0.10),
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.lime.o(0.30)),
                  boxShadow: [BoxShadow(color: AppColors.lime.o(0.08), blurRadius: 30)],
                ),
                child: const Icon(Icons.mark_email_unread_rounded,
                    size: 44, color: AppColors.lime),
              ),
              const SizedBox(height: 24),
              Text('Check your email',
                  style: GoogleFonts.inter(
                      fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
              const SizedBox(height: 12),
              Text.rich(
                TextSpan(
                  style: const TextStyle(color: AppColors.muted, fontSize: 14, height: 1.5),
                  children: [
                    const TextSpan(text: 'We sent a confirmation link to\n'),
                    TextSpan(
                        text: email,
                        style: const TextStyle(
                            color: AppColors.text, fontWeight: FontWeight.w700)),
                    const TextSpan(
                        text: '\n\nOpen the email and tap the link, then come back. '
                            'This screen continues automatically.'),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              if (sendErr != null) ...[
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.danger.o(0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.danger.o(0.4)),
                  ),
                  child: Text("The email could not be sent. Tap Resend to try again.\n$sendErr",
                      style: const TextStyle(color: AppColors.danger, fontSize: 12.5, height: 1.4)),
                ),
              ],
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(children: [
                  PrimaryButton(
                    label: "I've verified my email",
                    icon: Icons.check_circle_outline_rounded,
                    loading: _checking,
                    onPressed: () => _check(),
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    label: _cooldown > 0 ? 'Resend email in ${_cooldown}s' : 'Resend email',
                    icon: Icons.send_rounded,
                    outlined: true,
                    loading: _sending,
                    onPressed: _cooldown > 0 ? null : _resend,
                  ),
                ]),
              ),
              const SizedBox(height: 18),
              const Text("Can't find it? Check your spam or junk folder.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => ref.read(authServiceProvider).signOut(),
                child: const Text('Use a different email'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------- forgot password
class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});
  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(authServiceProvider).sendReset(_email.text);
      if (mounted) {
        toast(context, 'If that email exists, a reset link is on its way.');
        context.pop();
      }
    } catch (e) {
      if (mounted) toast(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      pill: 'ACCOUNT RECOVERY',
      title: 'Reset Password',
      subtitle: "Enter your email and we'll send you a reset link.",
      child: Form(
        key: _form,
        child: Column(children: [
          _Field(
            label: 'Email',
            child: TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                  hintText: 'user@email.com', prefixIcon: Icon(Icons.mail_outline_rounded)),
              validator: vEmail,
            ),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
              label: 'Send reset link',
              icon: Icons.send_rounded,
              loading: _loading,
              onPressed: _submit),
        ]),
      ),
    );
  }
}
