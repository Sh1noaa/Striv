import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'modals/shop_modal.dart';
import 'screens/analytics_tab.dart';
import 'screens/auth_screen.dart';
import 'screens/journey_tab.dart';
import 'screens/log_tab.dart';
import 'screens/onboarding_screen.dart';
import 'screens/profile_tab.dart';
import 'screens/syllabus_tab.dart';
import 'services/notification_service.dart';
import 'services/strive_store.dart';
import 'theme/strive_theme.dart';
import 'widgets/curved_bottom_nav.dart';
import 'widgets/splash_loader.dart';
import 'widgets/top_hud.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }
  runApp(
    kIsWeb
        ? const _WebMobilePreviewHost(child: StriveApp())
        : const StriveApp(),
  );
}

class StriveApp extends StatefulWidget {
  const StriveApp({super.key});

  @override
  State<StriveApp> createState() => _StriveAppState();
}

class _StriveAppState extends State<StriveApp> {
  final StriveStore _store = StriveStore();

  bool _splashVisible = true;
  bool _splashAnimDone = false;
  int _splashNonce = 0;
  String _splashLabel = 'Menyiapkan Striv...';
  Duration _splashDuration = const Duration(milliseconds: 950);

  String? _toastText;
  Timer? _toastTimer;

  String? _lastAccountId;
  bool _lastHasProfile = false;
  bool _bootstrapped = false;

  @override
  void initState() {
    super.initState();
    _store.addListener(_onStoreChanged);
    _initStore();
  }

  Future<void> _initStore() async {
    NotificationService.instance.init();
    await _store.init();
    _lastAccountId = _store.activeAccount?.id;
    _lastHasProfile = _store.profile != null;
    _bootstrapped = true;
    if (mounted) {
      setState(() {
        if (_splashAnimDone) {
          _splashVisible = false;
        }
      });
    }
  }

  void _onStoreChanged() {
    final toast = _store.consumeToast();
    if (toast != null && toast.isNotEmpty && mounted) {
      _toastTimer?.cancel();
      setState(() => _toastText = toast);
      _toastTimer = Timer(const Duration(milliseconds: 2400), () {
        if (mounted) setState(() => _toastText = null);
      });
    }

    if (!_bootstrapped) return;

    final curAccId = _store.activeAccount?.id;
    final curHasProfile = _store.profile != null;

    if (curAccId != _lastAccountId || curHasProfile != _lastHasProfile) {
      String? transitionLabel;
      if (_lastAccountId == null && curAccId != null) {
        transitionLabel = curHasProfile
            ? 'Memuat progres...'
            : 'Menyiapkan profil...';
      } else if (_lastAccountId != null && curAccId == null) {
        transitionLabel = 'Keluar dari akun...';
      } else if (!_lastHasProfile && curHasProfile) {
        transitionLabel = 'Membuka Striv 2027...';
      }

      _lastAccountId = curAccId;
      _lastHasProfile = curHasProfile;

      if (transitionLabel != null && mounted) {
        final nextLabel = transitionLabel;
        setState(() {
          _splashNonce++;
          _splashLabel = nextLabel;
          _splashDuration = const Duration(milliseconds: 800);
          _splashAnimDone = false;
          _splashVisible = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _store.removeListener(_onStoreChanged);
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<StriveStore>.value(
      value: _store,
      child: Consumer<StriveStore>(
        builder: (context, store, _) {
          final palette = store.palette;

          Widget screen;
          if (!store.initialized) {
            screen = const ColoredBox(
              key: ValueKey('init'),
              color: Colors.white,
            );
          } else if (store.activeAccount == null) {
            screen = AuthScreen(key: const ValueKey('auth'), store: store);
          } else if (store.profile == null) {
            screen = OnboardingScreen(
              key: const ValueKey('onboarding'),
              store: store,
            );
          } else {
            screen = StriveMainShell(
              key: const ValueKey('shell'),
              store: store,
            );
          }

          return MaterialApp(
            title: 'Striv 2027',
            debugShowCheckedModeBanner: false,
            theme: StriveTheme.build(palette),
            home: Stack(
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 340),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(
                      scale: Tween<double>(
                        begin: 0.97,
                        end: 1.0,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: screen,
                ),
                Positioned(
                  top: 62,
                  left: 20,
                  right: 20,
                  child: IgnorePointer(
                    child: SafeArea(
                      bottom: false,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 240),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, -0.25),
                              end: Offset.zero,
                            ).animate(anim),
                            child: child,
                          ),
                        ),
                        child: (_toastText != null && !_splashVisible)
                            ? Center(
                                key: ValueKey(_toastText),
                                child: Material(
                                  color: Colors.transparent,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 11,
                                    ),
                                    decoration: BoxDecoration(
                                      color: palette.ctaDark,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.12,
                                        ),
                                        width: 1,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: palette.ctaDark.withValues(
                                            alpha: 0.24,
                                          ),
                                          blurRadius: 16,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.check_circle_rounded,
                                          color: palette.accent,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            _toastText!,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(key: ValueKey('no-toast')),
                      ),
                    ),
                  ),
                ),
                if (_splashVisible)
                  Positioned.fill(
                    child: SplashLoader(
                      key: ValueKey(_splashNonce),
                      palette: palette,
                      label: _splashLabel,
                      duration: _splashDuration,
                      onDone: () {
                        if (!mounted) return;
                        setState(() {
                          _splashAnimDone = true;
                          if (store.initialized) {
                            _splashVisible = false;
                          }
                        });
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class StriveMainShell extends StatefulWidget {
  final StriveStore store;

  const StriveMainShell({super.key, required this.store});

  @override
  State<StriveMainShell> createState() => _StriveMainShellState();
}

class _StriveMainShellState extends State<StriveMainShell>
    with SingleTickerProviderStateMixin {
  int _activeTab = 0;
  int _tabDirection = 1;
  String? _logSubTab;
  DateTime? _lastBackPressAt;
  late final AnimationController _tabAnimCtrl;
  late final Animation<double> _tabFade;

  @override
  void initState() {
    super.initState();
    _tabAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      value: 1.0,
    );
    final curved = CurvedAnimation(
      parent: _tabAnimCtrl,
      curve: Curves.easeOutCubic,
    );
    _tabFade = Tween<double>(begin: 0.0, end: 1.0).animate(curved);
  }

  @override
  void dispose() {
    _tabAnimCtrl.dispose();
    super.dispose();
  }

  void _navigateTab(int index, {String? logSubTab}) {
    final next = index.clamp(0, kStriveNavTabs.length - 1);
    final changed = next != _activeTab;
    setState(() {
      if (changed) {
        _tabDirection = next >= _activeTab ? 1 : -1;
      }
      _activeTab = next;
      if (logSubTab != null) {
        _logSubTab = logSubTab;
      }
    });
    if (changed) {
      _tabAnimCtrl.forward(from: 0.0);
    }
  }

  void _handleSystemBack() {
    if (_activeTab != 0) {
      _navigateTab(0);
      return;
    }
    final now = DateTime.now();
    if (_lastBackPressAt != null &&
        now.difference(_lastBackPressAt!) <
            const Duration(milliseconds: 2200)) {
      SystemNavigator.pop();
      return;
    }
    _lastBackPressAt = now;
    widget.store.emitToast('Tekan kembali sekali lagi untuk keluar.');
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final palette = store.palette;

    final tabs = <Widget>[
      JourneyTab(store: store, onNavigateTab: _navigateTab),
      AnalyticsTab(store: store, onNavigateTab: _navigateTab),
      LogTab(store: store, initialSubTab: _logSubTab),
      SyllabusTab(store: store),
      ProfileTab(store: store),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleSystemBack();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
        child: Scaffold(
          backgroundColor: StriveColors.bg,
          extendBody: true,
          body: Column(
            children: [
              TopHud(
                store: store,
                onOpenShop: () => showShopModal(context, store),
                onOpenProfile: () => _navigateTab(4),
              ),
              Expanded(
                child: ColoredBox(
                  color: StriveColors.bg,
                  child: AnimatedBuilder(
                    animation: _tabAnimCtrl,
                    builder: (context, child) {
                      final t = Curves.easeOutCubic.transform(_tabAnimCtrl.value);
                      final dx = (1.0 - t) * 14.0 * _tabDirection;
                      return FadeTransition(
                        opacity: _tabFade,
                        child: Transform.translate(
                          offset: Offset(dx, 0),
                          child: child,
                        ),
                      );
                    },
                    child: IndexedStack(
                      index: _activeTab,
                      children: List.generate(tabs.length, (i) {
                        final active = i == _activeTab;
                        return TickerMode(
                          enabled: active,
                          child: ColoredBox(
                            color: StriveColors.bg,
                            child: tabs[i],
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: CurvedBottomNav(
            activeIndex: _activeTab,
            onChange: (idx) => _navigateTab(idx),
            palette: palette,
          ),
        ),
      ),
    );
  }
}

/// Sleek phone-bezel preview wrapper active ONLY on Flutter Web (`kIsWeb`)
/// so the mobile app renders at authentic phone dimensions in Chrome/Edge.
class _WebMobilePreviewHost extends StatefulWidget {
  final Widget child;
  const _WebMobilePreviewHost({required this.child});

  @override
  State<_WebMobilePreviewHost> createState() => _WebMobilePreviewHostState();
}

class _WebMobilePreviewHostState extends State<_WebMobilePreviewHost> {
  int _presetIdx = 0;

  static const List<({String name, double w, double h})> _presets = [
    (name: 'Android (412x915)', w: 412, h: 915),
    (name: 'iPhone (393x852)', w: 393, h: 852),
    (name: 'Compact (360x800)', w: 360, h: 800),
  ];

  @override
  Widget build(BuildContext context) {
    final preset = _presets[_presetIdx];
    return Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isPortraitCapture =
              constraints.maxHeight > constraints.maxWidth &&
              constraints.maxWidth > 0;
          if (isPortraitCapture) {
            // Edge-to-edge 9:16 mobile canvas scaled cleanly to full 1080x1920 portrait
            const double logicalW = 405;
            final double logicalH =
                logicalW * (constraints.maxHeight / constraints.maxWidth);
            return ColoredBox(
              color: StriveColors.bg,
              child: FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: logicalW,
                  height: logicalH,
                  child: MediaQuery(
                    data: MediaQueryData(
                      size: Size(logicalW, logicalH),
                      devicePixelRatio: constraints.maxWidth / logicalW,
                      padding: const EdgeInsets.only(top: 14, bottom: 10),
                      viewPadding: const EdgeInsets.only(top: 14, bottom: 10),
                    ),
                    child: widget.child,
                  ),
                ),
              ),
            );
          }

          return ColoredBox(
            color: const Color(0xFFEAF1FB),
            child: Stack(
              children: [
                Center(
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 20,
                        horizontal: 16,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0B1226),
                          borderRadius: BorderRadius.circular(46),
                          border: Border.all(
                            color: const Color(0xFF263352),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0B1226)
                                  .withValues(alpha: 0.25),
                              blurRadius: 42,
                              offset: const Offset(0, 18),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(36),
                          child: SizedBox(
                            width: preset.w,
                            height: preset.h,
                            child: MediaQuery(
                              data: MediaQueryData(
                                size: Size(preset.w, preset.h),
                                devicePixelRatio: 2.0,
                                padding: const EdgeInsets.only(
                                  top: 28,
                                  bottom: 16,
                                ),
                                viewPadding: const EdgeInsets.only(
                                  top: 28,
                                  bottom: 16,
                                ),
                              ),
                              child: widget.child,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 14,
                  right: 16,
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFDCE5F2)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0F172A)
                                .withValues(alpha: 0.08),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(_presets.length, (i) {
                          final active = i == _presetIdx;
                          return GestureDetector(
                            onTap: () => setState(() => _presetIdx = i),
                            child: Container(
                              margin: EdgeInsets.only(
                                right: i == _presets.length - 1 ? 0 : 6,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: active
                                    ? const Color(0xFF0B1226)
                                    : const Color(0xFFF3F6FB),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                _presets[i].name,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: active
                                      ? Colors.white
                                      : const Color(0xFF475569),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
