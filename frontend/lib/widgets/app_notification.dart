import 'package:flutter/material.dart';

enum AppNotificationType { success, error, warning, info }

class AppNotificationService {
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  static OverlayEntry? _entry;
  static bool _visible = false;

  static void show(String message, {AppNotificationType type = AppNotificationType.info, Duration duration = const Duration(seconds: 2)}) {
    final overlay = navigatorKey.currentState?.overlay;
    if (overlay == null) return;
    _entry?.remove();
    _entry = OverlayEntry(builder: (_) => _Banner(message: message, type: type));
    overlay.insert(_entry!);
    _visible = true;
    Future.delayed(duration, hide);
  }

  static void hide() {
    if (_visible) {
      _entry?.remove();
      _entry = null;
      _visible = false;
    }
  }
}

class _Banner extends StatefulWidget {
  final String message;
  final AppNotificationType type;
  const _Banner({required this.message, required this.type});

  @override
  State<_Banner> createState() => _BannerState();
}

class _BannerState extends State<_Banner> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _offset;
  late Color _bg;
  late Color _fg;
  late IconData _icon;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 220));
    _offset = Tween<Offset>(begin: const Offset(0, -1), end: Offset.zero).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    switch (widget.type) {
      case AppNotificationType.success:
        _bg = const Color(0xFF133A2E);
        _fg = const Color(0xFF4ADE80);
        _icon = Icons.check_circle;
        break;
      case AppNotificationType.error:
        _bg = const Color(0xFF3A1A1A);
        _fg = const Color(0xFFFF6B6B);
        _icon = Icons.error_rounded;
        break;
      case AppNotificationType.warning:
        _bg = const Color(0xFF3A2F13);
        _fg = const Color(0xFFFFC23E);
        _icon = Icons.warning_amber_rounded;
        break;
      case AppNotificationType.info:
        _bg = const Color(0xFF13233A);
        _fg = const Color(0xFF60A5FA);
        _icon = Icons.info_rounded;
        break;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _controller.forward());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final topPadding = media.padding.top;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: SlideTransition(
          position: _offset,
          child: Padding(
            padding: EdgeInsets.only(top: topPadding > 0 ? 0 : 8, left: 12, right: 12),
            child: Material(
              color: Colors.transparent,
              child: Container(
                decoration: BoxDecoration(
                  color: _bg.withOpacity(0.95),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _fg.withOpacity(0.6)),
                  boxShadow: [
                    BoxShadow(color: _fg.withOpacity(0.25), blurRadius: 12, offset: const Offset(0, 6)),
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Icon(_icon, color: _fg),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.message,
                        style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    InkWell(
                      onTap: AppNotificationService.hide,
                      child: Icon(Icons.close_rounded, color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
