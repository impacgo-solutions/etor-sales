import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/models/platform.dart';
import '../../data/seed.dart';
import '../../state/app_state.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/pressable.dart';

class _Slide {
  const _Slide(this.image, this.icon, this.title, this.body);
  final String image;
  final IconData icon;
  final String title;
  final String body;
}

const _slides = [
  _Slide(
    SampleMedia.greenAcres,
    PhosphorIconsFill.videoCamera,
    'Turn plot tours\ninto buyers',
    'Upload a 30–60 second video or photo of your property straight from your phone.',
  ),
  _Slide(
    SampleMedia.farmhouse,
    PhosphorIconsFill.rocketLaunch,
    'Boost everywhere\nin one tap',
    'Run it on Instagram, Facebook and YouTube. Set a daily budget and see estimated leads before you spend.',
  ),
  _Slide(
    SampleMedia.valleyView,
    PhosphorIconsFill.usersThree,
    'Every lead,\nready to call',
    'Enquiries land in your pipeline instantly. Call or WhatsApp in one tap and track every follow-up.',
  ),
];

/// First-run welcome tour.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _page = PageController();
  int _index = 0;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _finish() {
    HapticFeedback.mediumImpact();
    context.read<AppState>().completeOnboarding();
  }

  void _next() {
    if (_index == _slides.length - 1) {
      _finish();
    } else {
      _page.nextPage(duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final last = _index == _slides.length - 1;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        body: Stack(
          children: [
            PageView.builder(
              controller: _page,
              itemCount: _slides.length,
              onPageChanged: (i) {
                HapticFeedback.selectionClick();
                setState(() => _index = i);
              },
              itemBuilder: (_, i) => _SlideView(slide: _slides[i], active: i == _index),
            ),
            // Skip
            Positioned(
              top: mq.padding.top + 10,
              left: 20,
              right: 12,
              child: Row(
                children: [
                  const BrandMark(size: 32),
                  const SizedBox(width: 8),
                  Text('Etor Sales', style: AppText.headlineSm.w(FontWeight.w800).c(Colors.white)),
                  const Spacer(),
                  AnimatedOpacity(
                    opacity: last ? 0 : 1,
                    duration: const Duration(milliseconds: 200),
                    child: Pressable(
                      onTap: last ? null : _finish,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(999)),
                        child: Text('Skip', style: AppText.labelMd.w(FontWeight.w600).c(Colors.white)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Dots + CTA
            Positioned(
              left: 24,
              right: 24,
              bottom: mq.padding.bottom + 24,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _slides.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: i == _index ? 26 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == _index ? AppColors.primary : AppColors.surfaceHighest,
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  AppButton(
                    label: last ? 'Get started' : 'Next',
                    trailingIcon: PhosphorIconsBold.arrowRight,
                    height: 56,
                    onPressed: _next,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide, required this.active});
  final _Slide slide;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: h * 0.56,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(slide.image, fit: BoxFit.cover, cacheWidth: 1200),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x66000000), Color(0x00000000), Color(0x00F9F9FF), AppColors.canvas],
                    stops: [0, 0.3, 0.72, 1],
                  ),
                ),
              ),
              Positioned(
                left: 24,
                bottom: 8,
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: AppColors.shadowPrimary,
                      ),
                      child: Icon(slide.icon, color: Colors.white, size: 26),
                    ),
                    if (slide.icon == PhosphorIconsFill.rocketLaunch) ...[
                      const SizedBox(width: 10),
                      const PlatformStack([AdPlatform.instagram, AdPlatform.facebook, AdPlatform.youtube],
                          size: 30, ring: AppColors.canvas),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(slide.title, style: AppText.display.s(30).copyWith(height: 1.15)),
              const SizedBox(height: 12),
              Text(slide.body, style: AppText.bodyMd.c(AppColors.textSecondary).copyWith(height: 1.55)),
            ],
          )
              .animate(target: active ? 1 : 0)
              .fadeIn(duration: 400.ms)
              .slideY(begin: 0.12, curve: Curves.easeOutCubic),
        ),
      ],
    );
  }
}
