import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import 'loading_widget.dart';

enum _SwipePhase { idle, processing, success }

/// Tombol "Geser untuk Bayar".
///
/// Alur: geser (idle) -> menyusut jadi lingkaran + [LoadingWidget] (processing)
/// -> lingkaran centang (success) -> [onCompleted].
///
/// - [onValidate]: dipanggil saat geseran dilepas di >= 80%. Kembalikan false
///   untuk membatalkan (tombol membal kembali). Tampilkan peringatannya sendiri.
/// - [onSubmit]: menjalankan checkout. Kembalikan hasilnya bila sukses, atau
///   null bila gagal. Error harus ditampilkan oleh pemanggil.
/// - [onCompleted]: dipanggil setelah animasi centang selesai.
class SwipeToPayButton<T> extends StatefulWidget {
  const SwipeToPayButton({
    super.key,
    required this.amountLabel,
    required this.onValidate,
    required this.onSubmit,
    required this.onCompleted,
  });

  /// Contoh: "Rp 85.000"
  final String amountLabel;
  final bool Function() onValidate;
  final Future<T?> Function() onSubmit;
  final Future<void> Function(T result) onCompleted;

  @override
  State<SwipeToPayButton<T>> createState() => _SwipeToPayButtonState<T>();
}

class _SwipeToPayButtonState<T> extends State<SwipeToPayButton<T>>
    with TickerProviderStateMixin {
  static const double _height = 64;
  static const double _circleSize = 76;
  static const double _pad = 6;
  static const double _thumbSize = _height - _pad * 2;
  static const double _labelSlot = 26;
  static const double _threshold = 0.8;
  static const Duration _minProcessing = Duration(milliseconds: 900);
  static const String _hintText = 'Geser sampai ujung ya 👉';

  late final AnimationController _morph = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );
  late final AnimationController _success = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  // Tanpa batas nilai: dipakai untuk simulasi pegas "membal"
  late final AnimationController _spring = AnimationController.unbounded(
    vsync: this,
  );

  _SwipePhase _phase = _SwipePhase.idle;
  double _drag = 0;
  double _maxDrag = 0;
  bool _showHint = false;
  Timer? _hintTimer;

  @override
  void initState() {
    super.initState();
    _spring.addListener(_onSpringTick);
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _morph.dispose();
    _success.dispose();
    _spring.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Gestur
  // ---------------------------------------------------------------------------

  void _onSpringTick() {
    if (_phase != _SwipePhase.idle) return;
    setState(() => _drag = math.min(math.max(_spring.value, -_pad), _maxDrag));
  }

  void _onDragStart(DragStartDetails _) {
    if (_phase != _SwipePhase.idle) return;
    _spring.stop();
    _hintTimer?.cancel();
    if (_showHint) setState(() => _showHint = false);
  }

  void _onDragUpdate(DragUpdateDetails d) {
    if (_phase != _SwipePhase.idle) return;
    setState(() {
      _drag = math.min(math.max(_drag + d.delta.dx, 0.0), _maxDrag);
    });
  }

  void _onDragEnd(DragEndDetails _) {
    if (_phase != _SwipePhase.idle) return;
    final progress = _maxDrag <= 0 ? 0.0 : _drag / _maxDrag;
    if (progress >= _threshold) {
      _complete();
    } else {
      // Hint hanya muncul bila user benar-benar sempat menggeser
      _springBack(hint: _drag > 8);
    }
  }

  void _onDragCancel() {
    if (_phase != _SwipePhase.idle) return;
    _springBack(hint: false);
  }

  /// Ketuk lingkaran tanpa menggeser: beri sentilan kecil + petunjuk.
  void _onThumbTap() {
    if (_phase != _SwipePhase.idle || _spring.isAnimating) return;
    setState(() => _drag = math.min(28.0, _maxDrag));
    _springBack(hint: true);
  }

  void _springBack({required bool hint}) {
    final simulation = SpringSimulation(
      SpringDescription.withDampingRatio(
        mass: 1,
        stiffness: 320,
        ratio: 0.55,
      ),
      _drag,
      0,
      0,
    );
    _spring.animateWith(simulation);
    if (hint) _showHintBriefly();
  }

  void _showHintBriefly() {
    _hintTimer?.cancel();
    setState(() => _showHint = true);
    _hintTimer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _showHint = false);
    });
  }

  // ---------------------------------------------------------------------------
  // Alur pembayaran
  // ---------------------------------------------------------------------------

  Future<void> _complete() async {
    if (_phase != _SwipePhase.idle) return;
    _spring.stop();

    // 1. Validasi: gagal -> tombol membal kembali, transaksi tidak diproses
    if (!widget.onValidate()) {
      HapticFeedback.heavyImpact();
      _springBack(hint: false);
      return;
    }

    // 2. Menyusut jadi lingkaran + loading, submit berjalan bersamaan
    _hintTimer?.cancel();
    setState(() {
      _phase = _SwipePhase.processing;
      _showHint = false;
    });
    HapticFeedback.mediumImpact();
    _morph.forward();

    // Loading ditampilkan minimal sebentar agar tidak berkedip
    final minWait = Future<void>.delayed(_minProcessing);
    T? result;
    try {
      result = await widget.onSubmit();
    } catch (_) {
      result = null;
    }
    await minWait;
    if (!mounted) return;

    // 3a. Gagal: lingkaran melebar kembali menjadi tombol
    if (result == null) {
      setState(() => _drag = 0);
      await _morph.reverse();
      if (!mounted) return;
      setState(() => _phase = _SwipePhase.idle);
      return;
    }

    // 3b. Sukses: lingkaran jadi centang dengan efek bounce
    setState(() => _phase = _SwipePhase.success);
    HapticFeedback.lightImpact();
    await _success.forward();
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;

    await widget.onCompleted(result);
    if (!mounted) return;

    // Layar tidak ditutup oleh pemanggil: kembalikan tombol ke keadaan awal
    _success.value = 0;
    _morph.value = 0;
    setState(() {
      _phase = _SwipePhase.idle;
      _drag = 0;
    });
  }

  // ---------------------------------------------------------------------------
  // Tampilan
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.hasBoundedWidth ? constraints.maxWidth : 320.0;
        _maxDrag = math.max(0.0, maxW - _pad * 2 - _thumbSize);

        return AnimatedBuilder(
          animation: Listenable.merge([_morph, _success]),
          builder: (context, _) => _buildButton(maxW),
        );
      },
    );
  }

  Widget _buildButton(double maxW) {
    final t = Curves.easeInOutCubic.transform(_morph.value);
    final s = _success.value;
    final idle = _phase == _SwipePhase.idle;

    final width = lerpDouble(maxW, _circleSize, t)!;
    final height = lerpDouble(_height, _circleSize, t)!;
    final progress = _maxDrag <= 0
        ? 0.0
        : math.min(1.0, math.max(0.0, _drag / _maxDrag));

    // Warna: maroon -> rose (loading) -> hijau (sukses)
    final successT = Curves.easeOut.transform(math.min(1.0, s * 3));
    final bg = Color.lerp(
      Color.lerp(AppTheme.cartBarMaroon, AppTheme.cartBarRose, t),
      AppTheme.successColor,
      successT,
    )!;
    final border = Color.lerp(
      Color.lerp(
        AppTheme.pillBorderRose.withValues(alpha: 0),
        AppTheme.pillBorderRose,
        t,
      ),
      AppTheme.successColor,
      successT,
    )!;
    final shadow = Color.lerp(
      AppTheme.cartBarMaroon,
      AppTheme.successColor,
      successT,
    )!.withValues(alpha: 0.28);

    final labelOpacity =
        math.max(0.0, 1 - progress * 1.6) * math.max(0.0, 1 - t * 3);
    final thumbOpacity = math.max(0.0, 1 - t * 1.5);
    final loaderOpacity =
        math.min(1.0, math.max(0.0, (t - 0.55) / 0.45)) * (1 - successT);

    final thumbLeft = lerpDouble(_pad + _drag, (width - _thumbSize) / 2, t)!;

    final statusText = _phase == _SwipePhase.success
        ? 'Pembayaran berhasil!'
        : 'Memproses pembayaran...';

    return Semantics(
      container: true,
      button: true,
      enabled: idle,
      excludeSemantics: true,
      label: idle ? 'Geser untuk bayar ${widget.amountLabel}' : statusText,
      // Pengguna pembaca layar cukup mengetuk dua kali
      onTap: idle ? _complete : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Teks status di atas lingkaran (tinggi mengikuti animasi)
          ClipRect(
            child: Align(
              alignment: Alignment.bottomCenter,
              heightFactor: t,
              child: SizedBox(
                height: _labelSlot,
                child: Center(
                  child: Opacity(
                    opacity: t,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Text(
                        statusText,
                        key: ValueKey(statusText),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: Container(
              width: width,
              height: height,
              clipBehavior: Clip.antiAlias,
              decoration: ShapeDecoration(
                color: bg,
                shape: StadiumBorder(side: BorderSide(color: border, width: 1.2)),
                shadows: [
                  BoxShadow(
                    color: shadow,
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  // Teks di tengah tombol
                  if (labelOpacity > 0)
                    Positioned.fill(
                      child: Opacity(
                        opacity: labelOpacity,
                        child: Padding(
                          padding: const EdgeInsets.only(
                            left: _pad + _thumbSize + 12,
                            right: 20,
                          ),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                child: Text(
                                  _showHint
                                      ? _hintText
                                      : 'Geser untuk bayar • ${widget.amountLabel}',
                                  key: ValueKey(_showHint),
                                  maxLines: 1,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                  // Lingkaran putih berisi panah ganda (bisa digeser)
                  if (thumbOpacity > 0)
                    Positioned(
                      left: thumbLeft,
                      top: (height - _thumbSize) / 2,
                      child: Opacity(
                        opacity: thumbOpacity,
                        child: IgnorePointer(
                          ignoring: !idle,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _onThumbTap,
                            onHorizontalDragStart: _onDragStart,
                            onHorizontalDragUpdate: _onDragUpdate,
                            onHorizontalDragEnd: _onDragEnd,
                            onHorizontalDragCancel: _onDragCancel,
                            child: Container(
                              width: _thumbSize,
                              height: _thumbSize,
                              decoration: BoxDecoration(
                                color: AppTheme.pureWhite,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.18),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.keyboard_double_arrow_right,
                                size: 28,
                                color: AppTheme.cartBarMaroon,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                  // Loading: memakai LoadingWidget milik proyek
                  if (loaderOpacity > 0)
                    Positioned.fill(
                      child: Opacity(
                        opacity: loaderOpacity,
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: LoadingWidget(
                              size: 52,
                              message: 'MOHON TUNGGU',
                            ),
                          ),
                        ),
                      ),
                    ),

                  // Centang sukses dengan efek bounce
                  if (_phase == _SwipePhase.success)
                    Center(
                      child: Transform.scale(
                        scale: Curves.elasticOut.transform(s),
                        child: const Icon(
                          Icons.check_rounded,
                          size: 44,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}