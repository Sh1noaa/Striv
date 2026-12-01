import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'analytics_engine.dart';

/// Safe local notification engine for Android (daily anti-streak-break reminders,
/// focus session completion alerts, and H-30 / H-7 exam milestone countdowns).
/// Gracefully no-ops in headless tests or unsupported platforms.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const int _idStreakGuard = 1001;
  static const int _idFocusEnd = 1002;
  static const int _idInstant = 1003;
  static const int _idUtbkH30 = 2001;
  static const int _idUtbkH7 = 2002;
  static const int _idKedH30 = 2003;
  static const int _idKedH7 = 2004;

  static const AndroidNotificationChannel _focusChannel =
      AndroidNotificationChannel(
    'strive_focus_channel',
    'Sesi Fokus & Alarm Strive',
    description: 'Notifikasi selesai sesi fokus dan pengingat istirahat.',
    importance: Importance.high,
  );

  static const AndroidNotificationChannel _streakChannel =
      AndroidNotificationChannel(
    'strive_streak_channel',
    'Pengingat Streak & Ujian 2027',
    description: 'Pengingat harian anti-putus streak dan hitung mundur ujian.',
    importance: Importance.defaultImportance,
  );

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      tz_data.initializeTimeZones();
      _configureLocalTimezone();

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidInit);
      await _plugin.initialize(settings: initSettings);

      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(_focusChannel);
      await android?.createNotificationChannel(_streakChannel);
      _initialized = true;
    } catch (_) {
      // Safe no-op in widget tests or platforms without notification channel.
    }
  }

  void _configureLocalTimezone() {
    try {
      final offsetHours = DateTime.now().timeZoneOffset.inHours;
      String locName = 'Asia/Jakarta';
      if (offsetHours == 8) {
        locName = 'Asia/Makassar';
      } else if (offsetHours == 9) {
        locName = 'Asia/Jayapura';
      }
      tz.setLocalLocation(tz.getLocation(locName));
    } catch (_) {
      try {
        tz.setLocalLocation(tz.UTC);
      } catch (_) {}
    }
  }

  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    try {
      if (!_initialized) await init();
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? true;
    } catch (_) {
      return false;
    }
  }

  NotificationDetails _details({required bool isFocus}) {
    final ch = isFocus ? _focusChannel : _streakChannel;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        ch.id,
        ch.name,
        channelDescription: ch.description,
        importance: ch.importance,
        priority: isFocus ? Priority.high : Priority.defaultPriority,
        playSound: true,
        enableVibration: true,
      ),
    );
  }

  Future<void> showInstant({
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    try {
      if (!_initialized) await init();
      await _plugin.show(
        id: _idInstant,
        title: title,
        body: body,
        notificationDetails: _details(isFocus: true),
      );
    } catch (_) {}
  }

  /// Schedules a completion notification when a Focus/Samapta timer finishes,
  /// ensuring the student gets alerted even if the phone screen is locked.
  Future<void> scheduleFocusEnd({
    required Duration after,
    required String label,
  }) async {
    if (kIsWeb || after.inSeconds < 5) return;
    try {
      if (!_initialized) await init();
      await _plugin.cancel(id: _idFocusEnd);
      final target = tz.TZDateTime.now(tz.local).add(after);
      await _plugin.zonedSchedule(
        id: _idFocusEnd,
        title: 'Sesi Fokus Selesai!',
        body: 'Keren! Sesi $label telah rampung. Buka Strive untuk klaim EXP & koinmu.',
        scheduledDate: target,
        notificationDetails: _details(isFocus: true),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {}
  }

  Future<void> cancelFocusEnd() async {
    if (kIsWeb) return;
    try {
      await _plugin.cancel(id: _idFocusEnd);
    } catch (_) {}
  }

  /// Smart daily anti-streak-break reminder:
  /// - If user already studied today, schedules starting TOMORROW at hour:minute.
  /// - If user has NOT studied today and hour:minute is still ahead, fires TODAY.
  Future<void> scheduleStreakGuard({
    required bool enabled,
    required int streak,
    required int hour,
    required int minute,
    required bool studiedToday,
  }) async {
    if (kIsWeb) return;
    try {
      if (!_initialized) await init();
      await _plugin.cancel(id: _idStreakGuard);
      if (!enabled) return;

      final now = tz.TZDateTime.now(tz.local);
      var scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        hour.clamp(5, 23),
        minute.clamp(0, 59),
      );
      if (studiedToday || !scheduled.isAfter(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }

      final title = streak > 0
          ? 'Jaga Streak $streak Harimu!'
          : 'Waktunya 1 Sesi Fokus Singkat';
      final body = streak > 0
          ? 'Naga Birumu menunggu 15 menit fokus atau Micro-Drill 60 detik agar streakmu tetap menyala.'
          : 'Yuk mulai 1 sesi fokus 15 menit hari ini untuk membangun ritme menuju target 2027.';

      await _plugin.zonedSchedule(
        id: _idStreakGuard,
        title: title,
        body: body,
        scheduledDate: scheduled,
        notificationDetails: _details(isFocus: false),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {}
  }

  /// Schedules H-30 and H-7 countdown reminders for UTBK-SNBT and Kedinasan dates.
  Future<void> scheduleExamMilestones({
    required bool enabled,
    String? utbkIso,
    String? kedinasanIso,
  }) async {
    if (kIsWeb) return;
    try {
      if (!_initialized) await init();
      for (final id in [_idUtbkH30, _idUtbkH7, _idKedH30, _idKedH7]) {
        await _plugin.cancel(id: id);
      }
      if (!enabled) return;

      Future<void> plan(int id, String label, String? iso, int daysBefore) async {
        if (iso == null || iso.isEmpty) return;
        final d = DateHelper.parse(iso).subtract(Duration(days: daysBefore));
        final target = tz.TZDateTime(tz.local, d.year, d.month, d.day, 8, 0);
        if (!target.isAfter(tz.TZDateTime.now(tz.local))) return;
        await _plugin.zonedSchedule(
          id: id,
          title: 'H-$daysBefore Menuju $label 2027',
          body: daysBefore <= 7
              ? 'Tinggal 1 minggu lagi! Review catatan salah, jaga stamina, dan percaya diri.'
              : 'Sebulan lagi menuju $label. Cek Gap Analyzer & latihan rutin tiap hari.',
          scheduledDate: target,
          notificationDetails: _details(isFocus: false),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }

      await plan(_idUtbkH30, 'UTBK-SNBT', utbkIso, 30);
      await plan(_idUtbkH7, 'UTBK-SNBT', utbkIso, 7);
      await plan(_idKedH30, 'Seleksi Kedinasan', kedinasanIso, 30);
      await plan(_idKedH7, 'Seleksi Kedinasan', kedinasanIso, 7);
    } catch (_) {}
  }
}
