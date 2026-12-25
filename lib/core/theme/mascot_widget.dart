import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Ekspresi maskot SakuTA yang dapat berubah sesuai kondisi budget harian.
enum MascotMood {
  happy,
  worried,
}

/// Karakter maskot minimalis SakuTA bertopi biru pastel yang hidup & interaktif.
///
/// Fitur gerak alami yang ringan (*zero widget rebuild per frame*):
/// - **Mengikuti kursor & sentuhan jari** di seluruh layar dengan *exponential damping*
///   yang responsif di layar 60Hz–120Hz (menggunakan `GestureBinding.pointerRouter`)
/// - **Napas lembut** (*bottom-anchored breathing squash & stretch*)
/// - **Kedipan mata organik** (sesekali berkedip ganda)
/// - **Melirik otomatis** saat tidak ada interaksi kursor/sentuhan beberapa detik
/// - **Follow-through topi** agar topi & kancingnya bergerak sedikit tertinggal
/// - **Reaksi sentuh (*tap*)**: loncat kecil + mata senyum `^ ^` + pipi lebih merona
/// - **Mode cemas (`worried`)**: gemetar halus + tetes keringat animasi
class MascotWidget extends StatefulWidget {
  const MascotWidget({
    super.key,
    this.width = 245,
    this.mood = MascotMood.happy,
    this.animate = true,
    this.interactive = true,
    this.followPointer = true,
    this.onTap,
  });

  /// Rasio lebar terhadap tinggi maskot (`245 / 208`).
  static const double aspectRatio = 245 / 208;

  final double width;
  final MascotMood mood;
  final bool animate;
  final bool interactive;

  /// Mengaktifkan pelacakan mata mengikuti posisi kursor maupun jari di layar.
  final bool followPointer;
  final VoidCallback? onTap;

  double get height => width / aspectRatio;

  @override
  State<MascotWidget> createState() => _MascotWidgetState();
}

/// State animasi mutable yang memicu repaint langsung pada `CustomPainter`
/// tanpa membangun ulang widget tree setiap frame.
class _MascotMotion extends ChangeNotifier {
  MascotMood mood = MascotMood.happy;
  double breath = 0.0;
  double sway = 0.0;
  double hatLag = 0.0;
  double shiverX = 0.0;
  double bodyScaleX = 1.0;
  double bodyScaleY = 1.0;
  double liftY = 0.0;
  double hatPopY = 0.0;
  double blink = 0.0;
  Offset look = Offset.zero; // [-1, 1] pada sumbu X & Y.
  double happyEyeAmount = 0.0;
  double sweatProgress = 0.0;

  void notify() => notifyListeners();
}

class _MascotWidgetState extends State<MascotWidget>
    with TickerProviderStateMixin {
  final math.Random _random = math.Random();
  final _MascotMotion _motion = _MascotMotion();
  final Set<int> _activePointers = <int>{};

  // Loop tunggal sebagai driver napas & smoothing pelacakan mata.
  late final AnimationController _idleController;

  // Kedipan mata (0 = terbuka, 1 = tertutup penuh).
  late final AnimationController _blinkController;

  // Reaksi saat disentuh (loncat + mata senyum).
  late final AnimationController _tapController;

  // Tetes keringat animasi untuk mode worried.
  late final AnimationController _sweatController;

  Timer? _blinkTimer;
  Timer? _idleLookTimer;
  bool _pointerRouteAttached = false;
  bool _disposed = false;

  // Pelacakan kursor/sentuhan & smoothing berbasis delta time.
  Offset _pointerTarget = Offset.zero;
  Offset _idleLookTarget = Offset.zero;
  Duration? _lastPointerElapsed;
  Duration? _prevFrameElapsed;
  bool _hasPointerTarget = false;
  bool _pointerInsideWindow = true;

  static const Duration _pointerHoldDuration = Duration(milliseconds: 1800);

  bool get _shouldAnimate {
    if (!widget.animate) return false;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return !disableAnimations;
  }

  @override
  void initState() {
    super.initState();
    _motion.mood = widget.mood;

    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..addListener(_onFrameTick);

    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 190),
    )..addListener(_syncNonFrameValues);

    _tapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..addListener(_syncNonFrameValues);

    _sweatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..addListener(_syncNonFrameValues);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimations();
  }

  @override
  void didUpdateWidget(covariant MascotWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    _motion.mood = widget.mood;
    if (oldWidget.animate != widget.animate ||
        oldWidget.mood != widget.mood ||
        oldWidget.followPointer != widget.followPointer) {
      _syncAnimations();
    }
  }

  void _syncAnimations() {
    if (!_shouldAnimate) {
      _detachPointerRoute();
      _stopAllTimers();
      _idleController.stop();
      _sweatController.stop();
      _blinkController.value = 0;
      _activePointers.clear();
      _hasPointerTarget = false;
      _prevFrameElapsed = null;
      _lastPointerElapsed = null;
      _motion
        ..breath = 0
        ..sway = 0
        ..hatLag = 0
        ..shiverX = 0
        ..bodyScaleX = 1.0
        ..bodyScaleY = 1.0
        ..liftY = 0
        ..hatPopY = 0
        ..blink = 0
        ..look = Offset.zero
        ..happyEyeAmount = 0
        ..sweatProgress = 0
        ..notify();
      return;
    }

    if (!_idleController.isAnimating) {
      _prevFrameElapsed = null;
      _idleController.repeat();
    }

    if (widget.followPointer) {
      _attachPointerRoute();
    } else {
      _detachPointerRoute();
      _hasPointerTarget = false;
      _activePointers.clear();
    }

    if (widget.mood == MascotMood.worried) {
      if (!_sweatController.isAnimating) {
        _sweatController.repeat();
      }
    } else {
      _sweatController
        ..stop()
        ..value = 0;
      _motion.sweatProgress = 0;
    }

    _scheduleNextBlink();
    _scheduleNextIdleLook();
  }

  void _attachPointerRoute() {
    if (_pointerRouteAttached) return;
    GestureBinding.instance.pointerRouter.addGlobalRoute(_handlePointerEvent);
    _pointerRouteAttached = true;
  }

  void _detachPointerRoute() {
    if (!_pointerRouteAttached) return;
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_handlePointerEvent);
    _pointerRouteAttached = false;
  }

  void _handlePointerEvent(PointerEvent event) {
    if (_disposed || !mounted || !_shouldAnimate || !widget.followPointer) {
      return;
    }

    if (event is PointerDownEvent) {
      _activePointers.add(event.pointer);
      _updatePointerTarget(event.position);
    } else if (event is PointerMoveEvent) {
      _updatePointerTarget(event.position);
    } else if (event is PointerHoverEvent) {
      _pointerInsideWindow = true;
      _updatePointerTarget(event.position);
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      _activePointers.remove(event.pointer);
      _lastPointerElapsed = _idleController.lastElapsedDuration ?? Duration.zero;
    } else if (event is PointerRemovedEvent) {
      if (event.kind == PointerDeviceKind.mouse) {
        _pointerInsideWindow = false;
        _hasPointerTarget = false;
      }
    }
  }

  void _updatePointerTarget(Offset globalPosition) {
    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox ||
        !renderObject.attached ||
        !renderObject.hasSize) {
      return;
    }

    // Pusat kedua mata dalam koordinat layar global.
    final size = renderObject.size;
    final eyeCenterGlobal = renderObject.localToGlobal(
      Offset(size.width * 0.5, size.height * (118.75 / 208.0)),
    );

    final dx = globalPosition.dx - eyeCenterGlobal.dx;
    final dy = globalPosition.dy - eyeCenterGlobal.dy;

    // Normalisasi halus asymptotic agar dekat responsif & jauh tidak menabrak tepi.
    final radius = math.max(120.0, widget.width * 0.72);
    final normX = dx / math.sqrt(dx * dx + radius * radius);
    final normY = dy / math.sqrt(dy * dy + radius * radius);

    _pointerTarget = Offset(normX, normY);
    _hasPointerTarget = true;
    _lastPointerElapsed = _idleController.lastElapsedDuration ?? Duration.zero;
  }

  void _onFrameTick() {
    final elapsed = _idleController.lastElapsedDuration ?? Duration.zero;
    final prev = _prevFrameElapsed;
    _prevFrameElapsed = elapsed;

    // Delta time aman untuk refresh rate 60Hz, 90Hz, hingga 120Hz.
    final dt = prev == null
        ? (1.0 / 60.0)
        : ((elapsed - prev).inMicroseconds / 1000000.0).clamp(0.0, 0.05);

    final idlePhase = _idleController.value * 2 * math.pi;

    // Napas & goyangan lembut.
    final breath = math.sin(idlePhase);
    final sway = math.sin(idlePhase * 0.5 + 0.4) * 0.012;
    final hatLag = math.sin(idlePhase - 0.85);

    // Gemetar tipis jika mood cemas.
    final shiverX = widget.mood == MascotMood.worried
        ? math.sin(idlePhase * 9) * 0.9
        : 0.0;

    // Tentukan target tatapan: prioritas pointer aktif / masih dalam jeda tahan.
    final isHoldingPointer = _activePointers.isNotEmpty ||
        (_hasPointerTarget &&
            _pointerInsideWindow &&
            _lastPointerElapsed != null &&
            (elapsed - _lastPointerElapsed!) < _pointerHoldDuration);

    final targetLook = isHoldingPointer ? _pointerTarget : _idleLookTarget;
    final dampingSpeed = isHoldingPointer ? 11.0 : 3.2;
    final lerpFactor = 1.0 - math.exp(-dampingSpeed * dt);

    final currentLook = _motion.look;
    final nextLook = Offset(
      currentLook.dx + (targetLook.dx - currentLook.dx) * lerpFactor,
      currentLook.dy + (targetLook.dy - currentLook.dy) * lerpFactor,
    );

    _updateTapMotion(breath: breath);

    _motion
      ..breath = breath
      ..sway = sway
      ..hatLag = hatLag
      ..shiverX = shiverX
      ..look = nextLook
      ..blink = _blinkController.value
      ..sweatProgress = _sweatController.value
      ..notify();
  }

  void _syncNonFrameValues() {
    if (_disposed) return;
    _updateTapMotion(breath: _motion.breath);
    _motion
      ..blink = _blinkController.value
      ..sweatProgress = _sweatController.value
      ..notify();
  }

  void _updateTapMotion({required double breath}) {
    final tapT = _tapController.value;
    double tapScaleX = 1.0;
    double tapScaleY = 1.0;
    double tapLiftY = 0.0;
    double tapHatPop = 0.0;
    double happyEyeAmount = 0.0;

    if (_tapController.isAnimating || (tapT > 0 && tapT < 1)) {
      if (tapT < 0.16) {
        final u = Curves.easeOut.transform(tapT / 0.16);
        tapScaleX = 1.0 + 0.045 * u;
        tapScaleY = 1.0 - 0.055 * u;
        tapLiftY = 2.0 * u;
      } else if (tapT < 0.42) {
        final u = Curves.easeOutCubic.transform((tapT - 0.16) / 0.26);
        tapScaleX = 1.045 - 0.075 * u;
        tapScaleY = 0.945 + 0.095 * u;
        tapLiftY = 2.0 - 16.0 * u;
        tapHatPop = -4.5 * math.sin(u * math.pi);
      } else if (tapT < 0.68) {
        final u = (tapT - 0.42) / 0.26;
        final bounce = math.sin(u * math.pi);
        tapScaleX = 0.97 + 0.03 * u + 0.025 * bounce;
        tapScaleY = 1.04 - 0.04 * u - 0.03 * bounce;
        tapLiftY = -14.0 * (1 - Curves.bounceOut.transform(u));
        tapHatPop = -2.0 * bounce;
      } else {
        final u = Curves.easeInOut.transform((tapT - 0.68) / 0.32);
        happyEyeAmount = (1.0 - u).clamp(0.0, 1.0);
      }

      if (tapT >= 0.08 && tapT < 0.68) {
        happyEyeAmount = 1.0;
      }
    }

    _motion
      ..bodyScaleX = (1.0 - breath * 0.010) * tapScaleX
      ..bodyScaleY = (1.0 + breath * 0.016) * tapScaleY
      ..liftY = tapLiftY
      ..hatPopY = tapHatPop
      ..happyEyeAmount = happyEyeAmount;
  }

  void _stopAllTimers() {
    _blinkTimer?.cancel();
    _blinkTimer = null;
    _idleLookTimer?.cancel();
    _idleLookTimer = null;
  }

  void _scheduleNextBlink({int? customDelayMs}) {
    _blinkTimer?.cancel();
    if (_disposed || !mounted || !_shouldAnimate) return;

    final delayMs = customDelayMs ??
        (widget.mood == MascotMood.worried
            ? 1400 + _random.nextInt(1600)
            : 2600 + _random.nextInt(2600));

    _blinkTimer = Timer(Duration(milliseconds: delayMs), () async {
      if (_disposed || !mounted || !_shouldAnimate) return;
      if (_tapController.isAnimating) {
        _scheduleNextBlink(customDelayMs: 900);
        return;
      }

      try {
        await _blinkController.forward(from: 0);
        if (_disposed || !mounted) return;
        await _blinkController.reverse();
      } catch (_) {
        return;
      }

      // 25% kemungkinan berkedip ganda agar terasa lebih alami.
      final doubleBlink = _random.nextDouble() < 0.25;
      _scheduleNextBlink(customDelayMs: doubleBlink ? 130 : null);
    });
  }

  void _scheduleNextIdleLook() {
    _idleLookTimer?.cancel();
    if (_disposed || !mounted || !_shouldAnimate) return;

    final delayMs = 2400 + _random.nextInt(2800);
    _idleLookTimer = Timer(Duration(milliseconds: delayMs), () {
      if (_disposed || !mounted || !_shouldAnimate) return;

      // 50% kembali menatap ke tengah agar tetap fokus ke pengguna.
      if (_random.nextDouble() < 0.5 && _idleLookTarget.distance > 0.1) {
        _idleLookTarget = Offset.zero;
      } else {
        final direction = _random.nextBool() ? 1.0 : -1.0;
        final intensity = widget.mood == MascotMood.worried ? 0.9 : 0.65;
        final dx = direction * (0.35 + _random.nextDouble() * 0.5) * intensity;
        final dy = (_random.nextDouble() - 0.5) * 0.28;
        _idleLookTarget = Offset(dx, dy);
      }

      _scheduleNextIdleLook();
    });
  }

  void _handleTap() {
    if (!_disposed && _shouldAnimate) {
      _tapController.forward(from: 0);
    }
    widget.onTap?.call();
  }

  @override
  void dispose() {
    _disposed = true;
    _detachPointerRoute();
    _stopAllTimers();
    _idleController.dispose();
    _blinkController.dispose();
    _tapController.dispose();
    _sweatController.dispose();
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mascotCanvas = RepaintBoundary(
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: CustomPaint(
          painter: _MascotPainter(motion: _motion),
        ),
      ),
    );

    if (!widget.interactive) return mascotCanvas;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: _handleTap,
      child: mascotCanvas,
    );
  }
}

class _MascotPainter extends CustomPainter {
  _MascotPainter({required this.motion}) : super(repaint: motion);

  final _MascotMotion motion;

  // Ukuran kanvas referensi dari desain asli.
  static const double _refWidth = 245.0;
  static const double _refHeight = 208.0;

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / _refWidth;
    final scaleY = size.height / _refHeight;

    final lookX = motion.look.dx;
    final lookY = motion.look.dy;

    canvas.save();
    canvas.scale(scaleX, scaleY);

    // Transformasi tubuh berporos di bagian bawah tengah agar tetap menapak halus.
    canvas.translate(122.5 + motion.shiverX, 208.0 + motion.liftY);
    canvas.rotate(motion.sway);
    canvas.scale(motion.bodyScaleX, motion.bodyScaleY);
    canvas.translate(-122.5, -208.0);

    final outlinePaint = Paint()
      ..color = AppColors.textPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    // 1. Badan maskot (kubah krem tanpa garis penutup di bagian bawah).
    final bodyOutline = Path()
      ..moveTo(0, 208)
      ..cubicTo(0, 152, 8, 88, 36, 49)
      ..cubicTo(58, 18, 86, 0, 122.5, 0)
      ..cubicTo(159, 0, 187, 18, 209, 49)
      ..cubicTo(237, 88, 245, 152, 245, 208);

    // Tambahan perpanjangan pengisi di bawah agar tidak muncul celah saat melompat.
    final bodyFill = Path.from(bodyOutline)
      ..lineTo(245, 212)
      ..lineTo(0, 212)
      ..close();

    canvas.drawPath(
      bodyFill,
      Paint()
        ..color = AppColors.mascotBody
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );
    canvas.drawPath(bodyOutline, outlinePaint);

    // 2. Topi biru pastel + kancing (dengan follow-through & parallax ringan).
    final hatOffsetX = lookX * 2.4;
    final hatOffsetY = motion.hatLag * 1.4 + motion.hatPopY + lookY * 1.8;
    final hatTilt = motion.sway * 0.8 + (lookX * 0.022);

    canvas.save();
    canvas.translate(122.5 + hatOffsetX, 50 + hatOffsetY);
    canvas.rotate(hatTilt);
    canvas.translate(-122.5, -50);

    final capPath = Path()
      ..moveTo(36, 55)
      ..cubicTo(60, 35, 92, 29, 122.5, 29)
      ..cubicTo(153, 29, 185, 35, 209, 55)
      ..cubicTo(188, 69, 156, 75, 122.5, 70)
      ..cubicTo(89, 75, 57, 69, 36, 55)
      ..close();

    canvas.drawPath(
      capPath,
      Paint()
        ..color = AppColors.mascotCap
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );
    canvas.drawPath(capPath, outlinePaint);

    // 3. Kancing/puncak oval biru muda di atas tengah topi.
    final buttonRect = Rect.fromCenter(
      center: Offset(122.5, 31 + motion.hatPopY * 0.35),
      width: 30,
      height: 11.5,
    );
    canvas.drawOval(
      buttonRect,
      Paint()
        ..color = AppColors.mascotCapTop
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );
    canvas.drawOval(buttonRect, outlinePaint);

    canvas.restore();

    // 4. Offset wajah 2.5D mengikuti arah kursor/sentuhan.
    final eyeDx = lookX * 9.5;
    final eyeDy = lookY * 7.0 - motion.breath * 1.1;
    final blushDx = lookX * 4.5;
    final blushDy = lookY * 3.4 - motion.breath * 0.55;
    final mouthDx = lookX * 4.2;
    final mouthDy = lookY * 4.2 - motion.breath * 0.45;

    // 5. Pipi merona (sedikit melebar & lebih jelas saat senang / di-tap).
    final blushBoost = motion.happyEyeAmount;
    final blushColor = Color.lerp(
      AppColors.mascotBlush,
      const Color(0xFFBDD8EE),
      blushBoost * 0.7,
    )!;
    final blushPaint = Paint()
      ..color = blushColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final blushScaleW = 1.0 + blushBoost * 0.14;
    final blushScaleH = 1.0 + blushBoost * 0.12;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(58.75 + blushDx, 140.75 + blushDy),
        width: 21.5 * blushScaleW,
        height: 11.5 * blushScaleH,
      ),
      blushPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(186.25 + blushDx, 140.75 + blushDy),
        width: 21.5 * blushScaleW,
        height: 11.5 * blushScaleH,
      ),
      blushPaint,
    );

    // 6. Mata (kapsul vertikal normal, berkedip, atau mata senyum `^ ^`).
    _drawEye(
      canvas,
      centerX: 84.75 + eyeDx,
      centerY: 118.75 + eyeDy,
    );
    _drawEye(
      canvas,
      centerX: 160.25 + eyeDx,
      centerY: 118.75 + eyeDy,
    );

    // 7. Mulut sesuai ekspresi (sedikit lebih lebar saat di-tap gembira).
    final mouthPaint = Paint()
      ..color = AppColors.textPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.2
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final mouthPath = Path();
    if (motion.mood == MascotMood.happy || motion.happyEyeAmount > 0.3) {
      final smileDepth = 156.5 + motion.happyEyeAmount * 4.5;
      final spread = motion.happyEyeAmount * 2.5;
      mouthPath
        ..moveTo(104 - spread + mouthDx, 143 + mouthDy)
        ..cubicTo(
          111 - spread * 0.4 + mouthDx,
          smileDepth + mouthDy,
          134 + spread * 0.4 + mouthDx,
          smileDepth + mouthDy,
          141 + spread + mouthDx,
          143 + mouthDy,
        );
    } else {
      mouthPath
        ..moveTo(104 + mouthDx, 153 + mouthDy)
        ..cubicTo(
          111 + mouthDx,
          142 + mouthDy,
          134 + mouthDx,
          142 + mouthDy,
          141 + mouthDx,
          153 + mouthDy,
        );
    }
    canvas.drawPath(mouthPath, mouthPaint);

    // 8. Tetes keringat animasi saat ekspresi panik/hampir habis.
    if (motion.mood == MascotMood.worried) {
      final p = motion.sweatProgress;
      final opacity = p < 0.15
          ? p / 0.15
          : (p > 0.8 ? (1.0 - p) / 0.2 : 1.0);
      final dropY = 80.0 + p * 18.0;
      final dropScale = 0.85 + 0.2 * math.sin(p * math.pi);

      canvas.save();
      canvas.translate(192, dropY);
      canvas.scale(dropScale);

      final sweatPath = Path()
        ..moveTo(0, -10)
        ..quadraticBezierTo(9.5, 3.5, 0, 11)
        ..quadraticBezierTo(-9.5, 3.5, 0, -10)
        ..close();

      canvas.drawPath(
        sweatPath,
        Paint()
          ..color = AppColors.primaryTint.withValues(alpha: opacity)
          ..style = PaintingStyle.fill
          ..isAntiAlias = true,
      );
      canvas.drawPath(
        sweatPath,
        Paint()
          ..color = AppColors.textPrimary.withValues(alpha: opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..isAntiAlias = true,
      );
      canvas.restore();
    }

    canvas.restore();
  }

  void _drawEye(
    Canvas canvas, {
    required double centerX,
    required double centerY,
  }) {
    if (motion.happyEyeAmount > 0.5) {
      final arcPaint = Paint()
        ..color = AppColors.textPrimary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.2
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;
      final arcPath = Path()
        ..moveTo(centerX - 10, centerY + 4)
        ..quadraticBezierTo(centerX, centerY - 12, centerX + 10, centerY + 4);
      canvas.drawPath(arcPath, arcPaint);
      return;
    }

    final openFactor =
        (1.0 - Curves.easeInOut.transform(motion.blink)).clamp(0.0, 1.0);
    final eyeHeight = 4.2 + (31.5 - 4.2) * openFactor;
    final eyeWidth = 15.5 + (1.0 - openFactor) * 2.5;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(centerX, centerY),
          width: eyeWidth,
          height: eyeHeight,
        ),
        Radius.circular(eyeHeight / 2),
      ),
      Paint()
        ..color = AppColors.textPrimary
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(covariant _MascotPainter oldDelegate) {
    return oldDelegate.motion != motion;
  }
}
