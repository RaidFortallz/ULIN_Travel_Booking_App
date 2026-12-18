import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/painting.dart'
    show
        AssetImage,
        ImageConfiguration,
        ImageProvider,
        ImageStream,
        ImageStreamListener,
        ResizeImage;
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shimmer/shimmer.dart';
import 'package:ulin/core/constants/app_assets.dart';
import 'package:ulin/core/constants/colors_theme.dart';
import 'package:ulin/core/constants/custom_widgets/text_custom.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/places/places_caption_card.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/places/places_filter.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/places/places_globe_html.dart';
import 'package:webview_flutter/webview_flutter.dart';

const String kGlobeQuality = 'medium';

Future<String?> _thumbnail(String source) async {
  try {
    final ImageProvider base = source.startsWith('http')
        ? CachedNetworkImageProvider(
            source,
            headers: const {'ngrok-skip-browser-warning': 'true'},
          )
        : AssetImage(source);

    final provider = ResizeImage(base, width: 112);
    final completer = Completer<ui.Image>();
    final stream = provider.resolve(ImageConfiguration.empty);
    late ImageStreamListener listener;

    listener = ImageStreamListener(
      (info, _) {
        if (!completer.isCompleted) completer.complete(info.image.clone());
        stream.removeListener(listener);
      },
      onError: (error, stackTrace) {
        if (!completer.isCompleted) completer.completeError(error);
        stream.removeListener(listener);
      },
    );

    stream.addListener(listener);

    final image = await completer.future.timeout(const Duration(seconds: 12));
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();

    if (data == null) return null;

    return 'data:image/png;base64,${base64Encode(data.buffer.asUint8List())}';
  } catch (_) {
    return null;
  }
}

class PlacesGlobeView extends StatefulWidget {
  final List<Destination> items;
  final PlacesFilter filter;
  final bool active;
  final double bottomPadding;
  final ValueChanged<Destination> onOpen;
  final VoidCallback onUnsupported;

  const PlacesGlobeView({
    super.key,
    required this.items,
    required this.filter,
    required this.active,
    required this.bottomPadding,
    required this.onOpen,
    required this.onUnsupported,
  });

  @override
  State<PlacesGlobeView> createState() => _PlacesGlobeViewState();
}

class _PlacesGlobeViewState extends State<PlacesGlobeView> {
  late final WebViewController _web;

  bool _ready = false;
  String? _error;
  String? _selectedId;
  Timer? _timeout;
  int _imageGeneration = 0;

  @override
  void initState() {
    super.initState();

    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(WarnaApp.wrBody)
      ..addJavaScriptChannel('UlinBridge', onMessageReceived: _onMessage)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final url = request.url;

            if (url.startsWith('about:') || url.startsWith('data:')) {
              return NavigationDecision.navigate;
            }

            return NavigationDecision.prevent;
          },
          onWebResourceError: (error) {
            if (!_ready) {
              _fail('The globe page failed to load: ${error.description}');
            }
          },
        ),
      );

    _load();
  }

  @override
  void didUpdateWidget(covariant PlacesGlobeView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!listEquals(oldWidget.items, widget.items)) {
      _pushPins();
      _pushFilter();
      _pushImages();
    } else if (oldWidget.filter != widget.filter) {
      _pushFilter();
    }

    if (oldWidget.active != widget.active) {
      _run('ulin.setActive(${widget.active})');
    }
  }

  @override
  void dispose() {
    _imageGeneration++;
    _timeout?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _ready = false;
      _error = null;
    });

    _timeout?.cancel();
    _timeout = Timer(const Duration(seconds: 20), () {
      if (mounted && !_ready) _fail('The globe took too long to load.');
    });

    try {
      final three = await rootBundle.loadString('assets/globe/three.min.js');
      final earth = await rootBundle.load('assets/globe/earth.jpg');

      final html = buildGlobeHtml(
        threeJs: three,
        earthBase64: base64Encode(
          earth.buffer.asUint8List(earth.offsetInBytes, earth.lengthInBytes),
        ),
        quality: kGlobeQuality,
      );

      if (!mounted) return;
      await _web.loadHtmlString(html);
    } catch (_) {
      _fail(
        'Could not read the globe files. Check assets/globe in pubspec.yaml.',
      );
    }
  }

  void _fail(String message) {
    _timeout?.cancel();
    if (mounted) setState(() => _error = message);
  }

  void _run(String js) {
    if (!_ready) return;
    _web.runJavaScript(js).catchError((_) {});
  }

  void _onMessage(JavaScriptMessage message) {
    final Map<String, dynamic> data;

    try {
      data = jsonDecode(message.message) as Map<String, dynamic>;
    } catch (_) {
      return;
    }

    switch (data['type']) {
      case 'ready':
        _onReady();
        break;
      case 'pin':
        setState(() => _selectedId = data['id'] as String?);
        break;
      case 'deselect':
        setState(() => _selectedId = null);
        break;
      case 'log':
        debugPrint('[globe] $data');
        break;
      case 'error':
        _fail((data['message'] as String?) ?? 'The globe failed to start.');
        break;
    }
  }

  void _onReady() {
    _timeout?.cancel();
    setState(() => _ready = true);

    final scale = ScreenUtil().scaleWidth.clamp(0.85, 1.3).toDouble();
    _run('ulin.setUiScale(${scale.toStringAsFixed(3)})');

    _pushPins();
    _pushFilter();
    _run('ulin.intro()');
    _pushImages();

    if (!widget.active) _run('ulin.setActive(false)');
  }

  String _hex(Color color) {
    final rgb = color.toARGB32() & 0xFFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0')}';
  }

  void _pushPins() {
    final pins = [
      for (final d in widget.items)
        if (d.hasCoordinates)
          {
            'id': d.id,
            'lat': d.latitude,
            'lng': d.longitude,
            'rating': d.rating,
            'color': _hex(categoryColor(d.category)),
          },
    ];

    _run('ulin.setPins(${jsonEncode(pins)})');
  }

  void _pushFilter() {
    final ids = [
      for (final d in widget.items)
        if (widget.filter.matches(d)) d.id,
    ];

    _run('ulin.setVisible(${jsonEncode(ids)})');
  }

  Future<void> _pushImages() async {
    final generation = ++_imageGeneration;

    final list = [
      for (final d in widget.items)
        if (d.hasCoordinates) d,
    ]..sort((a, b) => b.rating.compareTo(a.rating));

    for (var i = 0; i < list.length; i += 3) {
      if (!mounted || generation != _imageGeneration) return;

      final chunk = list.skip(i).take(3).toList();

      final results = await Future.wait([
        for (final d in chunk)
          _thumbnail(d.image).then(
            (url) async => url ?? await _thumbnail(kFallbackDestinationImage),
          ),
      ]);

      if (!mounted || generation != _imageGeneration) return;

      for (var k = 0; k < chunk.length; k++) {
        final url = results[k];
        if (url == null) continue;

        _run('ulin.setImage(${jsonEncode(chunk[k].id)}, ${jsonEncode(url)})');
      }
    }
  }

  Destination? get _selected {
    final id = _selectedId;
    if (id == null) return null;

    for (final d in widget.items) {
      if (d.id == id) return widget.filter.matches(d) ? d : null;
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    final missing = widget.items.where((d) => !d.hasCoordinates).length;

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: WebViewWidget(
            controller: _web,
            gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
              Factory<OneSequenceGestureRecognizer>(
                () => EagerGestureRecognizer(),
              ),
            },
          ),
        ),

        Positioned.fill(
          child: IgnorePointer(
            ignoring: _ready,
            child: AnimatedOpacity(
              opacity: _ready ? 0 : 1,
              duration: const Duration(milliseconds: 600),
              child: _GlobeLoading(
                error: _error,
                onRetry: _load,
                onBack: widget.onUnsupported,
              ),
            ),
          ),
        ),

        if (_ready) ...[
          Positioned(
            top: 8.h,
            right: 16.w,
            child: Column(
              children: [
                _RoundButton(
                  icon: Icons.my_location_rounded,
                  onTap: () {
                    setState(() => _selectedId = null);
                    _run('ulin.select(null); ulin.reset()');
                  },
                ),
                SizedBox(height: 10.h),
                _RoundButton(
                  icon: Icons.add_rounded,
                  onTap: () => _run('ulin.zoomBy(0.7)'),
                ),
                SizedBox(height: 10.h),
                _RoundButton(
                  icon: Icons.remove_rounded,
                  onTap: () => _run('ulin.zoomBy(1.4)'),
                ),
              ],
            ),
          ),

          if (missing > 0)
            Positioned(
              top: 14.h,
              left: 16.w,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: TextCustom(
                  '$missing not on globe',
                  fontSize: 10.sp,
                  color: WarnaApp.wrBlack.withValues(alpha: 0.55),
                ),
              ),
            ),

          Positioned(
            left: 16.w,
            right: 16.w,
            bottom: widget.bottomPadding,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.25),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              layoutBuilder: (current, previous) {
                return Stack(
                  alignment: Alignment.bottomCenter,
                  children: [...previous, if (current != null) current],
                );
              },
              child: selected == null
                  ? const SizedBox.shrink(key: ValueKey('none'))
                  : PlacesCaptionCard(
                      key: ValueKey(selected.id),
                      destination: selected,
                      onTap: () => widget.onOpen(selected),
                    ),
            ),
          ),
        ],
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _RoundButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42.r,
        height: 42.r,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 12.r,
              offset: Offset(0, 4.h),
            ),
          ],
        ),
        child: Icon(icon, size: 20.r, color: WarnaApp.wrGreen3),
      ),
    );
  }
}

class _GlobeLoading extends StatelessWidget {
  final String? error;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  const _GlobeLoading({
    required this.error,
    required this.onRetry,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: WarnaApp.wrBody,
      child: Center(
        child: error == null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Shimmer.fromColors(
                    baseColor: const Color(0xFFE2E2E2),
                    highlightColor: const Color(0xFFF7F7F7),
                    child: Container(
                      width: 220.r,
                      height: 220.r,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  SizedBox(height: 18.h),
                  TextCustom(
                    'Preparing the globe...',
                    fontSize: 13.sp,
                    color: WarnaApp.wrBlack.withValues(alpha: 0.5),
                  ),
                ],
              )
            : Padding(
                padding: EdgeInsets.symmetric(horizontal: 32.w),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.public_off_rounded,
                      size: 52.r,
                      color: WarnaApp.wrGreen3.withValues(alpha: 0.5),
                    ),
                    SizedBox(height: 12.h),
                    TextCustom(
                      error!,
                      fontSize: 13.sp,
                      textAlign: TextAlign.center,
                      color: WarnaApp.wrBlack.withValues(alpha: 0.6),
                    ),
                    SizedBox(height: 16.h),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _TextAction(
                          label: 'Try again',
                          filled: true,
                          onTap: onRetry,
                        ),
                        SizedBox(width: 10.w),
                        _TextAction(
                          label: 'Back to bubbles',
                          filled: false,
                          onTap: onBack,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _TextAction extends StatelessWidget {
  final String label;
  final bool filled;
  final VoidCallback onTap;

  const _TextAction({
    required this.label,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: filled ? WarnaApp.wrGreen3 : Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: filled ? null : Border.all(color: WarnaApp.wrGreen3),
        ),
        child: TextCustom(
          label,
          fontSize: 12.sp,
          fontWeight: FontWeight.w600,
          color: filled ? Colors.white : WarnaApp.wrGreen3,
        ),
      ),
    );
  }
}
