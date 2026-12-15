import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:rive/rive.dart' as rive;

import 'rook_state.dart';

class RookMascot extends StatefulWidget {
  const RookMascot({
    super.key,
    required this.state,
    this.width = 220,
    this.height = 112,
  });

  final RookState state;
  final double width;
  final double height;

  @override
  State<RookMascot> createState() => _RookMascotState();
}

class _RookMascotState extends State<RookMascot> with WidgetsBindingObserver {
  final Map<String, rive.FileLoader> _fileLoaders = {};
  bool _isForeground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _isForeground =
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final fileLoader in _fileLoaders.values) {
      fileLoader.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final isForeground = state == AppLifecycleState.resumed;
    if (_isForeground == isForeground) return;
    setState(() => _isForeground = isForeground);
  }

  rive.FileLoader _fileLoader() => _fileLoaders.putIfAbsent(
    RookState.riveAsset,
    () => rive.FileLoader.fromAsset(
      RookState.riveAsset,
      riveFactory: rive.Factory.flutter,
    ),
  );

  Widget _buildFrame() => SvgPicture.asset(
    widget.state.svgAsset,
    fit: BoxFit.contain,
    excludeFromSemantics: true,
  );

  void _selectPose(rive.RiveWidgetController controller) {
    controller.stateMachine.number('pose')?.value = widget.state.poseInput
        .toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final useStaticFrame =
        MediaQuery.of(context).disableAnimations || !_isForeground;

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: Semantics(
        label: '${widget.state.label} Rook',
        image: true,
        child: ExcludeSemantics(
          child: useStaticFrame
              ? _buildFrame()
              : rive.RiveWidgetBuilder(
                  fileLoader: _fileLoader(),
                  stateMachineSelector: rive.StateMachineSelector.byName(
                    'Rook',
                  ),
                  builder: (context, state) => switch (state) {
                    rive.RiveLoaded(:final controller) => () {
                      _selectPose(controller);
                      return rive.RiveWidget(
                        controller: controller,
                        fit: rive.Fit.contain,
                      );
                    }(),
                    rive.RiveLoading() || rive.RiveFailed() => _buildFrame(),
                  },
                ),
        ),
      ),
    );
  }
}
