import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/strive_store.dart';
import '../theme/strive_theme.dart';
import '../widgets/strive_mascot.dart';
import '../widgets/strive_motion.dart';
import '../widgets/strive_primitives.dart';

const List<Color> _avatarColors = [
  Color(0xFF3B82F6),
  Color(0xFF10B981),
  Color(0xFF6E52F0),
  Color(0xFFEB7B23),
  Color(0xFFE24C67),
];

/// Dreamy Sky-Blue Companion + Midnight Navy Strive Auth Screen.
class AuthScreen extends StatefulWidget {
  final StriveStore? store;

  const AuthScreen({super.key, this.store});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  String _tab = 'login'; // 'login' | 'register'
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();
  bool _showPass = false;
  String _error = '';

  bool get _isRegister => _tab == 'register';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _switchTab(String next, StriveStore store) {
    if (next == _tab) return;
    if (store.game.soundEnabled) {
      HapticFeedback.selectionClick();
    }
    setState(() {
      _tab = next;
      _error = '';
    });
  }

  void _submit(StriveStore store) {
    setState(() => _error = '');
    if (_isRegister) {
      if (_nameCtrl.text.trim().isEmpty) {
        _setError('Masukkan nama panggilanmu terlebih dahulu.', store);
        return;
      }
      if (_passCtrl.text != _confirmCtrl.text) {
        _setError('Konfirmasi kata sandi tidak sama.', store);
        return;
      }
      final err = store.registerGmail(
        name: _nameCtrl.text,
        email: _emailCtrl.text,
        password: _passCtrl.text,
      );
      if (err != null) _setError(err, store);
    } else {
      final err = store.loginGmail(
        email: _emailCtrl.text,
        password: _passCtrl.text,
      );
      if (err != null) _setError(err, store);
    }
  }

  void _setError(String msg, StriveStore store) {
    if (store.game.soundEnabled) {
      HapticFeedback.mediumImpact();
    }
    setState(() => _error = msg);
  }

  void _openGoogleSheet(StriveStore store, {bool startOffline = false}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _GoogleOAuthSheet(
        store: store,
        initialOfflineMode: startOffline,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store ?? context.watch<StriveStore>();
    final palette = store.palette;
    final hasConfiguredId = store.googleClientId.isNotEmpty;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: StriveAmbientBackdrop(
          palette: palette,
          child: Stack(
            children: [
              Positioned.fill(
                child: StriveSparklesOverlay(
                  color: palette.brand300.withValues(alpha: 0.48),
                  secondaryColor: palette.brand200.withValues(alpha: 0.55),
                ),
              ),
              SafeArea(
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  slivers: [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Spacer(flex: 1),

                                // Floating animated mascot + wordmark + animated heading
                                StriveEntrance(
                                  delay: Duration.zero,
                                  duration: const Duration(milliseconds: 340),
                                  child: Column(
                                    children: [
                                      StriveFloat(
                                        distance: 5,
                                        child: AnimatedSwitcher(
                                          duration:
                                              const Duration(milliseconds: 260),
                                          switchInCurve: Curves.easeOutBack,
                                          transitionBuilder: (child, anim) =>
                                              FadeTransition(
                                            opacity: anim,
                                            child: ScaleTransition(
                                              scale: Tween<double>(
                                                begin: 0.92,
                                                end: 1.0,
                                              ).animate(anim),
                                              child: child,
                                            ),
                                          ),
                                          child: Container(
                                            key: ValueKey('mascot-$_tab'),
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Colors.white
                                                  .withValues(alpha: 0.85),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: palette.brand500
                                                      .withValues(alpha: 0.16),
                                                  blurRadius: 24,
                                                  offset: const Offset(0, 8),
                                                ),
                                              ],
                                            ),
                                            child: StriveMascot(
                                              mood: _isRegister
                                                  ? 'star'
                                                  : 'cheer',
                                              size: 86,
                                              animated: true,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.92),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          border: Border.all(
                                            color: palette.brand100,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: palette.brand600
                                                  .withValues(alpha: 0.08),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(7),
                                              child: Image.asset(
                                                'assets/logo_striv.png',
                                                width: 24,
                                                height: 24,
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Striv',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 17,
                                                fontWeight: FontWeight.w800,
                                                color: palette.brand600,
                                                letterSpacing: -0.2,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      AnimatedSwitcher(
                                        duration:
                                            const Duration(milliseconds: 220),
                                        transitionBuilder: (child, anim) =>
                                            FadeTransition(
                                          opacity: anim,
                                          child: SlideTransition(
                                            position: Tween<Offset>(
                                              begin: const Offset(0, 0.14),
                                              end: Offset.zero,
                                            ).animate(anim),
                                            child: child,
                                          ),
                                        ),
                                        child: Text(
                                          _isRegister
                                              ? 'Buat akun baru'
                                              : 'Masuk ke Striv',
                                          key: ValueKey('title-$_tab'),
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.w800,
                                            color: StriveColors.ink,
                                            letterSpacing: -0.4,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      AnimatedSwitcher(
                                        duration:
                                            const Duration(milliseconds: 220),
                                        child: Text(
                                          _isRegister
                                              ? 'Atur target UTBK dan Kedinasan 2027 dalam 1 menit.'
                                              : 'Lanjutkan streak dan progres belajarmu hari ini.',
                                          key: ValueKey('sub-$_tab'),
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w500,
                                            color: StriveColors.inkMuted,
                                            height: 1.4,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 22),

                                // Glossy white StriveCard wrapping tabs, fields, CTA & Google auth
                                StriveEntrance(
                                  delay: const Duration(milliseconds: 70),
                                  duration: const Duration(milliseconds: 360),
                                  child: StriveCard(
                                    padding: const EdgeInsets.all(20),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        StriveSegmentTabs(
                                          palette: palette,
                                          value: _tab,
                                          items: const [
                                            ('login', 'Masuk'),
                                            ('register', 'Daftar'),
                                          ],
                                          onChange: (next) =>
                                              _switchTab(next, store),
                                        ),
                                        const SizedBox(height: 16),

                                        // Inline error pill
                                        AnimatedSize(
                                          duration:
                                              const Duration(milliseconds: 200),
                                          curve: Curves.easeOutCubic,
                                          child: _error.isEmpty
                                              ? const SizedBox.shrink()
                                              : Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                    bottom: 12,
                                                  ),
                                                  child: Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 14,
                                                      vertical: 10,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color:
                                                          StriveColors.redSoft,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        14,
                                                      ),
                                                      border: Border.all(
                                                        color: StriveColors
                                                            .redBorder,
                                                        width: 1,
                                                      ),
                                                    ),
                                                    child: Row(
                                                      children: [
                                                        const Icon(
                                                          Icons
                                                              .error_outline_rounded,
                                                          size: 17,
                                                          color: StriveColors
                                                              .redInk,
                                                        ),
                                                        const SizedBox(
                                                          width: 8,
                                                        ),
                                                        Expanded(
                                                          child: Text(
                                                            _error,
                                                            style:
                                                                const TextStyle(
                                                              fontSize: 12.5,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              color:
                                                                  StriveColors
                                                                      .redInk,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                        ),

                                        // Collapsible Name field (uniform 12px spacing)
                                        AnimatedSize(
                                          duration:
                                              const Duration(milliseconds: 240),
                                          curve: Curves.easeOutCubic,
                                          alignment: Alignment.topCenter,
                                          child: AnimatedOpacity(
                                            duration: const Duration(
                                              milliseconds: 180,
                                            ),
                                            opacity: _isRegister ? 1.0 : 0.0,
                                            child: _isRegister
                                                ? Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                      bottom: 12,
                                                    ),
                                                    child: _buildAuthField(
                                                      palette: palette,
                                                      controller: _nameCtrl,
                                                      placeholder:
                                                          'Nama panggilan',
                                                      icon: Icons
                                                          .person_outline_rounded,
                                                      textInputAction:
                                                          TextInputAction.next,
                                                    ),
                                                  )
                                                : const SizedBox.shrink(),
                                          ),
                                        ),

                                        // Email field
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 12),
                                          child: _buildAuthField(
                                            palette: palette,
                                            controller: _emailCtrl,
                                            placeholder:
                                                'Alamat Gmail (@gmail.com)',
                                            icon: Icons.mail_outline_rounded,
                                            keyboardType:
                                                TextInputType.emailAddress,
                                            textInputAction:
                                                TextInputAction.next,
                                          ),
                                        ),

                                        // Password field with eye toggle
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 12),
                                          child: _buildAuthField(
                                            palette: palette,
                                            controller: _passCtrl,
                                            placeholder:
                                                'Kata sandi (min. 6 karakter)',
                                            icon: Icons.lock_outline_rounded,
                                            obscureText: !_showPass,
                                            textInputAction: _isRegister
                                                ? TextInputAction.next
                                                : TextInputAction.done,
                                            onSubmitted: (_) {
                                              if (!_isRegister) _submit(store);
                                            },
                                            suffixIcon: IconButton(
                                              onPressed: () => setState(
                                                () => _showPass = !_showPass,
                                              ),
                                              tooltip: _showPass
                                                  ? 'Sembunyikan sandi'
                                                  : 'Lihat sandi',
                                              icon: Icon(
                                                _showPass
                                                    ? Icons
                                                        .visibility_off_rounded
                                                    : Icons.visibility_rounded,
                                                size: 19,
                                                color: StriveColors.inkMuted,
                                              ),
                                            ),
                                          ),
                                        ),

                                        // Collapsible Confirm Password field
                                        AnimatedSize(
                                          duration:
                                              const Duration(milliseconds: 240),
                                          curve: Curves.easeOutCubic,
                                          alignment: Alignment.topCenter,
                                          child: AnimatedOpacity(
                                            duration: const Duration(
                                              milliseconds: 180,
                                            ),
                                            opacity: _isRegister ? 1.0 : 0.0,
                                            child: _isRegister
                                                ? Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                      bottom: 12,
                                                    ),
                                                    child: _buildAuthField(
                                                      palette: palette,
                                                      controller: _confirmCtrl,
                                                      placeholder:
                                                          'Ulangi kata sandi',
                                                      icon: Icons
                                                          .lock_outline_rounded,
                                                      obscureText: !_showPass,
                                                      textInputAction:
                                                          TextInputAction.done,
                                                      onSubmitted: (_) =>
                                                          _submit(store),
                                                    ),
                                                  )
                                                : const SizedBox.shrink(),
                                          ),
                                        ),

                                        const SizedBox(height: 4),

                                        // Deep Midnight Navy Primary CTA
                                        StriveButton(
                                          palette: palette,
                                          variant: StriveButtonVariant.primary,
                                          size: StriveButtonSize.lg,
                                          fullWidth: true,
                                          onPressed: () => _submit(store),
                                          child: AnimatedSwitcher(
                                            duration: const Duration(
                                              milliseconds: 180,
                                            ),
                                            child: Text(
                                              _isRegister ? 'Daftar' : 'Lanjut',
                                              key: ValueKey('cta-$_tab'),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 16),

                                        // Subtle divider
                                        const Row(
                                          children: [
                                            Expanded(
                                              child: Divider(
                                                height: 1,
                                                thickness: 1,
                                                color: StriveColors.line,
                                              ),
                                            ),
                                            Padding(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: 14,
                                              ),
                                              child: Text(
                                                'atau',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w500,
                                                  color: StriveColors.inkLight,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              child: Divider(
                                                height: 1,
                                                thickness: 1,
                                                color: StriveColors.line,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 14),

                                        // Clean outline Google button + OAuth settings button
                                        Row(
                                          children: [
                                            Expanded(
                                              child: StriveButton(
                                                palette: palette,
                                                variant:
                                                    StriveButtonVariant.outline,
                                                size: StriveButtonSize.lg,
                                                fullWidth: true,
                                                onPressed: () =>
                                                    _openGoogleSheet(
                                                  store,
                                                  startOffline: store
                                                          .accounts
                                                          .isNotEmpty ||
                                                      hasConfiguredId,
                                                ),
                                                child: const Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    _GoogleMark(size: 18),
                                                    SizedBox(width: 10),
                                                    Text(
                                                      'Lanjutkan dengan Google',
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            _OAuthGearButton(
                                              configured: hasConfiguredId,
                                              palette: palette,
                                              onTap: () => _openGoogleSheet(
                                                store,
                                                startOffline: false,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                const Spacer(flex: 2),
                                const SizedBox(height: 14),

                                // Bottom Demo 4 Bulan shortcut
                                StriveEntrance(
                                  delay: const Duration(milliseconds: 130),
                                  duration: const Duration(milliseconds: 340),
                                  child: Center(
                                    child: TextButton(
                                      onPressed: store.loadDemo,
                                      style: TextButton.styleFrom(
                                        foregroundColor: palette.brand600,
                                        backgroundColor:
                                            palette.brand50.withValues(
                                          alpha: 0.78,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 18,
                                          vertical: 11,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          side: BorderSide(
                                            color: palette.brand100,
                                            width: 1,
                                          ),
                                        ),
                                      ),
                                      child: const Text(
                                        'Coba Akun Demo 4 Bulan',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAuthField({
    required StrivePalette palette,
    required TextEditingController controller,
    required String placeholder,
    required IconData icon,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
      style: const TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
        color: StriveColors.ink,
      ),
      decoration: InputDecoration(
        hintText: placeholder,
        hintStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: StriveColors.inkLight,
        ),
        filled: true,
        fillColor: StriveColors.well,
        prefixIcon: Icon(icon, size: 19, color: StriveColors.inkLight),
        suffixIcon: suffixIcon,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.brand400, width: 1.5),
        ),
      ),
    );
  }
}

class _OAuthGearButton extends StatelessWidget {
  final bool configured;
  final StrivePalette palette;
  final VoidCallback onTap;

  const _OAuthGearButton({
    required this.configured,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return StriveBouncyTap(
      scaleDown: 0.92,
      onTap: onTap,
      child: Container(
        width: 54,
        height: 54,
        decoration: BoxDecoration(
          color: configured ? palette.brand50 : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: configured ? palette.brand200 : StriveColors.line,
            width: 1.2,
          ),
        ),
        child: Icon(
          Icons.settings_outlined,
          size: 20,
          color: configured ? palette.brand600 : StriveColors.inkMuted,
        ),
      ),
    );
  }
}

/// Custom 4-color official Google G vector mark painted cleanly on Canvas.
class _GoogleMark extends StatelessWidget {
  final double size;

  const _GoogleMark({this.size = 18});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleMarkPainter()),
    );
  }
}

class _GoogleMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final strokeW = size.width * 0.205;
    final radius = (size.width - strokeW) / 2;
    final center = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCircle(center: center, radius: radius);

    Paint arcPaint(Color c) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.butt
      ..color = c;

    canvas.drawArc(
      rect,
      -math.pi * 0.80,
      math.pi * 0.57,
      false,
      arcPaint(const Color(0xFFEA4335)),
    );
    canvas.drawArc(
      rect,
      math.pi * 0.80,
      math.pi * 0.42,
      false,
      arcPaint(const Color(0xFFFBBC05)),
    );
    canvas.drawArc(
      rect,
      math.pi * 0.16,
      math.pi * 0.65,
      false,
      arcPaint(const Color(0xFF34A853)),
    );
    canvas.drawArc(
      rect,
      -math.pi * 0.02,
      math.pi * 0.22,
      false,
      arcPaint(const Color(0xFF4285F4)),
    );

    canvas.drawLine(
      Offset(center.dx - strokeW * 0.05, center.dy),
      Offset(size.width - strokeW * 0.12, center.dy),
      Paint()
        ..color = const Color(0xFF4285F4)
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.butt,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GoogleOAuthSheet extends StatefulWidget {
  final StriveStore store;
  final bool initialOfflineMode;

  const _GoogleOAuthSheet({
    required this.store,
    required this.initialOfflineMode,
  });

  @override
  State<_GoogleOAuthSheet> createState() => _GoogleOAuthSheetState();
}

class _GoogleOAuthSheetState extends State<_GoogleOAuthSheet> {
  late bool _offlineMode;
  late final TextEditingController _cidCtrl;
  final TextEditingController _gEmailCtrl = TextEditingController();
  final TextEditingController _gNameCtrl = TextEditingController();
  String _gError = '';

  @override
  void initState() {
    super.initState();
    _offlineMode = widget.initialOfflineMode;
    _cidCtrl = TextEditingController(text: widget.store.googleClientId);
  }

  @override
  void dispose() {
    _cidCtrl.dispose();
    _gEmailCtrl.dispose();
    _gNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _openConsole() async {
    try {
      final uri = Uri.parse('https://console.cloud.google.com/apis/credentials');
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  void _saveClientId() {
    final cleaned = _cidCtrl.text.trim();
    if (!cleaned.contains('.apps.googleusercontent.com')) {
      setState(
        () => _gError =
            'Format Client ID harus berakhiran .apps.googleusercontent.com.',
      );
      return;
    }
    widget.store.saveGoogleClientId(cleaned);
    widget.store.emitToast('Google OAuth Client ID tersimpan.');
    setState(() {
      _gError = '';
      _offlineMode = true;
    });
  }

  void _submitOfflineGoogle() {
    final email = _gEmailCtrl.text.trim().toLowerCase();
    final name = _gNameCtrl.text.trim();
    if (!StriveStore.isValidGmail(email)) {
      setState(() => _gError = 'Masukkan alamat @gmail.com yang valid.');
      return;
    }
    if (name.length < 2) {
      setState(() => _gError = 'Masukkan nama panggilan minimal 2 huruf.');
      return;
    }
    Navigator.of(context).pop();
    widget.store.signInGoogle(email: email, name: name);
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.store.palette;
    final accounts = widget.store.accounts;
    final maxH = MediaQuery.sizeOf(context).height * 0.86;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(maxHeight: maxH),
        decoration: const BoxDecoration(
          color: StriveColors.bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD6E0EE),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _offlineMode
                                ? 'Pilih akun Google'
                                : 'Konfigurasi Google OAuth',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: StriveColors.ink,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _offlineMode
                                ? 'Pilih akun tersimpan atau masuk cepat offline.'
                                : 'Simpan OAuth Client ID atau gunakan pemilih akun offline.',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: StriveColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    StriveBouncyTap(
                      scaleDown: 0.90,
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: StriveColors.line,
                            width: 1,
                          ),
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: StriveColors.inkMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, thickness: 1, color: StriveColors.line),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: _offlineMode
                        ? Column(
                            key: const ValueKey('google-offline'),
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  onPressed: () => setState(() {
                                    _gError = '';
                                    _offlineMode = false;
                                  }),
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    foregroundColor: palette.brand600,
                                  ),
                                  icon: const Icon(
                                    Icons.chevron_left_rounded,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    'Atur Google OAuth Client ID',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              if (accounts.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                ...accounts.asMap().entries.map((entry) {
                                  final idx = entry.key;
                                  final acc = entry.value;
                                  final initial = (acc.name.isNotEmpty
                                          ? acc.name[0]
                                          : acc.email.isNotEmpty
                                              ? acc.email[0]
                                              : 'S')
                                      .toUpperCase();
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: StriveBouncyTap(
                                      scaleDown: 0.98,
                                      onTap: () {
                                        Navigator.of(context).pop();
                                        widget.store.signInGoogle(
                                          email: acc.email,
                                          name: acc.name,
                                        );
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(13),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(18),
                                          border: Border.all(
                                            color: StriveColors.line,
                                            width: 1,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 36,
                                              height: 36,
                                              decoration: BoxDecoration(
                                                color: _avatarColors[idx %
                                                    _avatarColors.length],
                                                shape: BoxShape.circle,
                                              ),
                                              child: Center(
                                                child: Text(
                                                  initial,
                                                  style: const TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    acc.name,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 13.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: StriveColors.ink,
                                                    ),
                                                  ),
                                                  Text(
                                                    acc.email,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      color:
                                                          StriveColors.inkMuted,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const Icon(
                                              Icons.chevron_right_rounded,
                                              size: 18,
                                              color: StriveColors.inkLight,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                                const SizedBox(height: 8),
                              ],
                              if (_gError.isNotEmpty) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  margin: const EdgeInsets.only(bottom: 12),
                                  decoration: BoxDecoration(
                                    color: StriveColors.redSoft,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: StriveColors.redBorder,
                                    ),
                                  ),
                                  child: Text(
                                    _gError,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: StriveColors.redInk,
                                    ),
                                  ),
                                ),
                              ],
                              StriveCard(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  children: [
                                    StriveInputField(
                                      palette: palette,
                                      label: 'Alamat Gmail',
                                      placeholder: 'nama@gmail.com',
                                      controller: _gEmailCtrl,
                                      keyboardType: TextInputType.emailAddress,
                                    ),
                                    const SizedBox(height: 12),
                                    StriveInputField(
                                      palette: palette,
                                      label: 'Nama panggilan',
                                      placeholder: 'Contoh: Raka',
                                      controller: _gNameCtrl,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              StriveButton(
                                palette: palette,
                                variant: StriveButtonVariant.primary,
                                size: StriveButtonSize.lg,
                                fullWidth: true,
                                onPressed: _submitOfflineGoogle,
                                child: const Text('Masuk dengan Gmail'),
                              ),
                            ],
                          )
                        : Column(
                            key: const ValueKey('google-config'),
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              StriveCard(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const _GoogleMark(size: 16),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Cara mendapatkan Client ID',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: palette.brand700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      '1. Buka Google Cloud Console > Credentials.\n'
                                      '2. Buat OAuth Client ID (Android / Web).\n'
                                      '3. Tempel Client ID pada kolom di bawah.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: StriveColors.inkMuted,
                                        height: 1.5,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    InkWell(
                                      onTap: _openConsole,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'Buka Google Cloud Console',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: palette.brand600,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Icon(
                                            Icons.open_in_new_rounded,
                                            size: 13,
                                            color: palette.brand600,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              if (_gError.isNotEmpty) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  margin: const EdgeInsets.only(bottom: 12),
                                  decoration: BoxDecoration(
                                    color: StriveColors.redSoft,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: StriveColors.redBorder,
                                    ),
                                  ),
                                  child: Text(
                                    _gError,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: StriveColors.redInk,
                                    ),
                                  ),
                                ),
                              ],
                              StriveCard(
                                padding: const EdgeInsets.all(16),
                                child: StriveInputField(
                                  palette: palette,
                                  label: 'Google OAuth Client ID',
                                  placeholder:
                                      '1234567890-xxxx.apps.googleusercontent.com',
                                  controller: _cidCtrl,
                                  onChanged: (_) => setState(() {}),
                                ),
                              ),
                              const SizedBox(height: 16),
                              StriveButton(
                                palette: palette,
                                variant: StriveButtonVariant.primary,
                                size: StriveButtonSize.lg,
                                fullWidth: true,
                                onPressed: _cidCtrl.text.trim().isEmpty
                                    ? null
                                    : _saveClientId,
                                child: const Text('Simpan & Lanjut'),
                              ),
                              const SizedBox(height: 10),
                              Center(
                                child: TextButton(
                                  onPressed: () => setState(() {
                                    _gError = '';
                                    _offlineMode = true;
                                  }),
                                  child: const Text(
                                    'Gunakan pemilih akun offline saja',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: StriveColors.inkMuted,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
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
