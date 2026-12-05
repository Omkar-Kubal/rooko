import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../core/design_system/app_colors.dart';
import '../../core/design_system/app_icons.dart';
import '../../core/design_system/app_typography.dart';

@immutable
class OnboardingProShowcaseSlide {
  const OnboardingProShowcaseSlide({
    required this.title,
    required this.description,
    required this.videoAsset,
    required this.posterAsset,
  });

  final String title;
  final String description;
  final String videoAsset;
  final String posterAsset;
}

const onboardingProShowcaseSlides = <OnboardingProShowcaseSlide>[
  OnboardingProShowcaseSlide(
    title: 'Creator shelf',
    description: 'Browse saved creators and open MrBeast’s Instagram profile.',
    videoAsset: 'assets/onboarding/pro-showcase/creator-shelf-preview.mp4',
    posterAsset: 'assets/onboarding/pro-showcase/creator-shelf-poster.png',
  ),
  OnboardingProShowcaseSlide(
    title: 'Hashtag shelf',
    description: 'Open a saved hashtag and browse Instagram results.',
    videoAsset: 'assets/onboarding/pro-showcase/hashtag-shelf-preview.mp4',
    posterAsset: 'assets/onboarding/pro-showcase/hashtag-shelf-poster.png',
  ),
  OnboardingProShowcaseSlide(
    title: 'YouTube shelf',
    description: 'Open a saved YouTube channel and jump to a Short.',
    videoAsset: 'assets/onboarding/pro-showcase/youtube-shelf-preview.mp4',
    posterAsset: 'assets/onboarding/pro-showcase/youtube-shelf-poster.png',
  ),
  OnboardingProShowcaseSlide(
    title: 'Sleep routine and Daily count limit',
    description:
        'An illustrative tour of Rook’s scheduled pause and the combined '
        'daily limit for recognized Reels and Shorts feeds.',
    videoAsset:
        'assets/onboarding/pro-showcase/'
        'sleep-schedule-and-count-limit-preview.mp4',
    posterAsset:
        'assets/onboarding/pro-showcase/'
        'sleep-schedule-and-count-limit-poster.png',
  ),
];

class OnboardingProShowcaseScreen extends StatefulWidget {
  const OnboardingProShowcaseScreen({
    super.key,
    required this.slideIndex,
    required this.onBack,
    required this.onContinue,
    required this.onSkip,
  });

  final int slideIndex;
  final VoidCallback onBack;
  final VoidCallback onContinue;
  final VoidCallback onSkip;

  @override
  State<OnboardingProShowcaseScreen> createState() =>
      _OnboardingProShowcaseScreenState();
}

class _OnboardingProShowcaseScreenState
    extends State<OnboardingProShowcaseScreen>
    with WidgetsBindingObserver {
  static const _canvasWidth = 540.0;
  static const _canvasHeight = 1200.0;

  VideoPlayerController? _controller;
  bool _isForeground = true;
  bool _reduceMotion = false;
  int _controllerGeneration = 0;

  OnboardingProShowcaseSlide get _slide =>
      onboardingProShowcaseSlides[widget.slideIndex];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _isForeground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    unawaited(_setSystemUiMode(SystemUiMode.immersiveSticky));
    unawaited(_loadVideo());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.of(context).disableAnimations;
    _syncPlayback();
  }

  @override
  void didUpdateWidget(covariant OnboardingProShowcaseScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slideIndex != widget.slideIndex) {
      unawaited(_replaceVideo());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isForeground = state == AppLifecycleState.resumed;
    _syncPlayback();
  }

  Future<void> _setSystemUiMode(SystemUiMode mode) async {
    try {
      await SystemChrome.setEnabledSystemUIMode(mode);
    } catch (_) {
      // The preview still works when a host does not implement system UI mode.
    }
  }

  Future<void> _replaceVideo() async {
    _controllerGeneration++;
    final previous = _controller;
    _controller = null;
    if (previous != null) unawaited(previous.dispose());
    unawaited(_loadVideo());
  }

  Future<void> _loadVideo() async {
    final generation = ++_controllerGeneration;
    final controller = VideoPlayerController.asset(_slide.videoAsset);
    _controller = controller;
    try {
      await controller.initialize();
      if (!mounted || generation != _controllerGeneration) {
        await controller.dispose();
        return;
      }
      await controller.setVolume(0);
      if (!mounted || generation != _controllerGeneration) {
        await controller.dispose();
        return;
      }
      setState(() {});
      _syncPlayback();
    } catch (_) {
      if (generation != _controllerGeneration) return;
      await controller.dispose();
      if (!mounted) return;
      setState(() => _controller = null);
    }
  }

  void _syncPlayback() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (!_isForeground || _reduceMotion || controller.value.isCompleted) {
      if (controller.value.isPlaying) unawaited(controller.pause());
      return;
    }
    if (!controller.value.isPlaying) unawaited(controller.play());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final controller = _controller;
    _controller = null;
    _controllerGeneration++;
    if (controller != null) unawaited(controller.dispose());
    unawaited(_setSystemUiMode(SystemUiMode.edgeToEdge));
    super.dispose();
  }

  Widget _buildPreview() {
    final controller = _controller;
    if (_reduceMotion ||
        controller == null ||
        !controller.value.isInitialized) {
      return Image.asset(_slide.posterAsset, fit: BoxFit.fill);
    }
    return VideoPlayer(controller);
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slide;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: AppColors.canvasAmoled,
        systemNavigationBarColor: AppColors.canvasAmoled,
      ),
      child: Scaffold(
        backgroundColor: AppColors.canvasAmoled,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x2),
                child: SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Back',
                        onPressed: widget.onBack,
                        icon: const AppIcon(
                          icon: AppIcons.back,
                          size: AppIconSizes.large,
                          color: AppColors.textOnDark,
                          semanticLabel: 'Back',
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: widget.onSkip,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textOnDark,
                          textStyle: AppTypography.button,
                        ),
                        child: const Text('Skip'),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.x1,
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final scale = math
                          .min(
                            constraints.maxWidth / _canvasWidth,
                            constraints.maxHeight / _canvasHeight,
                          )
                          .toDouble();
                      final width = _canvasWidth * scale;
                      final height = _canvasHeight * scale;
                      return Center(
                        child: SizedBox(
                          width: width,
                          height: height,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Semantics(
                                label: '${slide.title}. ${slide.description}',
                                image: true,
                                child: ExcludeSemantics(child: _buildPreview()),
                              ),
                              Positioned(
                                left: width * .04,
                                right: width * .04,
                                bottom: height * .082,
                                height: math.max(48, height * .052).toDouble(),
                                child: FilledButton(
                                  onPressed: widget.onContinue,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.textOnDark,
                                    foregroundColor: AppColors.ink,
                                    padding: EdgeInsets.zero,
                                    shape: const StadiumBorder(),
                                    textStyle: AppTypography.button,
                                  ),
                                  child: const Text('Continue'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
