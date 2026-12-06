import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../models/daily_calendar_models.dart';
import '../screens/daily_calendar/daily_calendar_screen.dart';
import 'auth_service.dart';
import 'daily_calendar_engine.dart';
import 'local_database_service.dart';

/// Preferences for the Daily Morning Panchangam Notification.
class DailyNotificationPreferences {
  final bool enabled;
  final int hour;
  final int minute;
  final String language; // 'ta' or 'en'

  const DailyNotificationPreferences({
    this.enabled = true,
    this.hour = 6,
    this.minute = 0,
    this.language = 'ta',
  });

  TimeOfDay get timeOfDay => TimeOfDay(hour: hour, minute: minute);

  DailyNotificationPreferences copyWith({
    bool? enabled,
    int? hour,
    int? minute,
    String? language,
  }) {
    return DailyNotificationPreferences(
      enabled: enabled ?? this.enabled,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      language: language ?? this.language,
    );
  }
}

/// Generated notification title, body, and payload for a specific date.
class DailyPanchangamNotificationContent {
  final DateTime date;
  final String title;
  final String body;
  final String payload;
  final DailyCalendarData calendarData;

  const DailyPanchangamNotificationContent({
    required this.date,
    required this.title,
    required this.body,
    required this.payload,
    required this.calendarData,
  });
}

/// Manages local scheduling, tap navigation, and preferences for the
/// Daily Morning Panchangam Notification (default 06:00 AM local time).
class DailyPanchangamNotificationService {
  static final DailyPanchangamNotificationService _instance =
      DailyPanchangamNotificationService._internal();
  factory DailyPanchangamNotificationService() => _instance;
  DailyPanchangamNotificationService._internal();

  static const String channelId = 'daily_panchangam_morning';
  static const String channelName = 'Daily Morning Panchangam';
  static const String channelDescription =
      'Daily 6:00 AM Tamil Panchangam summary with Tithi, Nakshatra and Weekday';
  static const int baseNotificationId = 6000;
  static const int rollingDaysCount = 14;
  static const int maxCleanupIds = 30;
  static const int testNotificationId = 6999;
  static const String payloadPrefix = 'daily_calendar:';

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static DateTime? _pendingLaunchDate;
  static bool _initialized = false;
  static bool _tzInitialized = false;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final LocalDatabaseService _db = LocalDatabaseService();
  final Map<String, String> _memoryFallback = {};

  bool get _isPluginSupported {
    if (kIsWeb) return false;
    try {
      if (Platform.environment.containsKey('FLUTTER_TEST')) {
        return false;
      }
      return Platform.isAndroid || Platform.isIOS;
    } catch (_) {
      return false;
    }
  }

  static const List<String> _tamilMonths = [
    'ஜனவரி',
    'பிப்ரவரி',
    'மார்ச்',
    'ஏப்ரல்',
    'மே',
    'ஜூன்',
    'ஜூலை',
    'ஆகஸ்ட்',
    'செப்டம்பர்',
    'அக்டோபர்',
    'நவம்பர்',
    'டிசம்பர்',
  ];

  static const Map<String, String> _fullTamilWeekdays = {
    'ஞாயிறு': 'ஞாயிற்றுக்கிழமை',
    'திங்கள்': 'திங்கள்கிழமை',
    'செவ்வாய்': 'செவ்வாய்க்கிழமை',
    'புதன்': 'புதன்கிழமை',
    'வியாழன்': 'வியாழக்கிழமை',
    'வெள்ளி': 'வெள்ளிக்கிழமை',
    'சனி': 'சனிக்கிழமை',
  };

  String _stateKey(String name) =>
      'notif_${AuthService.currentUser?.id ?? 'default_usr'}_$name';

  Future<String?> _readState(String name) async {
    final key = _stateKey(name);
    try {
      if (_db.isSupported) {
        final v = await _db.getStateValue(key);
        if (v != null) return v;
      }
    } catch (_) {}
    return _memoryFallback[key];
  }

  Future<void> _writeState(String name, String value) async {
    final key = _stateKey(name);
    _memoryFallback[key] = value;
    try {
      if (_db.isSupported) {
        await _db.setStateValue(key, value);
      }
    } catch (_) {}
  }

  /// Loads persisted notification preferences (defaults: ON, 06:00 AM, Tamil).
  Future<DailyNotificationPreferences> loadPreferences() async {
    final enabledStr = await _readState('panchang');
    final hourStr = await _readState('panchang_hour');
    final minuteStr = await _readState('panchang_minute');
    final langStr = await _readState('panchang_lang');

    final enabled = enabledStr == null ? true : enabledStr == 'true';
    final hour = int.tryParse(hourStr ?? '') ?? 6;
    final minute = int.tryParse(minuteStr ?? '') ?? 0;
    final lang = (langStr == 'en' || langStr == 'ta') ? langStr! : 'ta';

    return DailyNotificationPreferences(
      enabled: enabled,
      hour: hour.clamp(0, 23),
      minute: minute.clamp(0, 59),
      language: lang,
    );
  }

  /// Saves preferences and reschedules or cancels rolling notifications.
  Future<void> savePreferences(DailyNotificationPreferences prefs) async {
    await _writeState('panchang', prefs.enabled.toString());
    await _writeState('panchang_hour', prefs.hour.toString());
    await _writeState('panchang_minute', prefs.minute.toString());
    await _writeState('panchang_lang', prefs.language);
    await syncSchedule();
  }

  /// Initializes timezone, notification plugin, launch details, and rolling schedule.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    if (kIsWeb || !_isPluginSupported) return;

    await _ensureTimezoneReady();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
    );

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: _onNotificationResponse,
    );

    await _createAndroidChannel();
    await _requestPermissionsIfNeeded();

    try {
      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails != null &&
          launchDetails.didNotificationLaunchApp &&
          launchDetails.notificationResponse != null) {
        final parsed =
            parseDatePayload(launchDetails.notificationResponse!.payload);
        if (parsed != null) {
          _pendingLaunchDate = parsed;
        }
      }
    } catch (_) {}

    await syncSchedule();
  }

  Future<void> _ensureTimezoneReady() async {
    if (!_tzInitialized) {
      tz_data.initializeTimeZones();
      _tzInitialized = true;
    }
    if (!_isPluginSupported) return;
    try {
      final tzInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
    } catch (_) {
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
      } catch (_) {}
    }
  }

  Future<void> _createAndroidChannel() async {
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl == null) return;
    await androidImpl.createNotificationChannel(
      const AndroidNotificationChannel(
        channelId,
        channelName,
        description: channelDescription,
        importance: Importance.high,
      ),
    );
  }

  Future<void> _requestPermissionsIfNeeded() async {
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl == null) return;
    try {
      await androidImpl.requestNotificationsPermission();
    } catch (_) {}
  }

  void _onNotificationResponse(NotificationResponse response) {
    final targetDate = parseDatePayload(response.payload);
    if (targetDate == null) return;

    final nav = navigatorKey.currentState;
    if (nav != null) {
      nav.push(
        MaterialPageRoute(
          builder: (_) => DailyCalendarScreen(initialDate: targetDate),
        ),
      );
    } else {
      _pendingLaunchDate = targetDate;
    }
  }

  /// Returns and clears any pending notification launch date.
  static DateTime? consumePendingLaunchDate() {
    final dt = _pendingLaunchDate;
    _pendingLaunchDate = null;
    return dt;
  }

  /// Parses `'daily_calendar:YYYY-MM-DD'` into a local [DateTime].
  static DateTime? parseDatePayload(String? payload) {
    if (payload == null || !payload.startsWith(payloadPrefix)) return null;
    final raw = payload.substring(payloadPrefix.length).trim();
    final parts = raw.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  /// Formats payload `'daily_calendar:YYYY-MM-DD'`.
  static String formatPayload(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$payloadPrefix$y-$m-$d';
  }

  /// Computes the next [count] upcoming local trigger [DateTime]s at [hour]:[minute].
  static List<DateTime> computeUpcomingScheduleTimes({
    required DateTime now,
    required int hour,
    required int minute,
    int count = rollingDaysCount,
  }) {
    final todayTrigger = DateTime(now.year, now.month, now.day, hour, minute);
    final startDayOffset = todayTrigger.isAfter(now) ? 0 : 1;
    return List.generate(count, (i) {
      final d = DateTime(now.year, now.month, now.day + startDayOffset + i);
      return DateTime(d.year, d.month, d.day, hour, minute);
    });
  }

  /// Builds short notification content using the existing [DailyCalendarEngine].
  static DailyPanchangamNotificationContent buildNotificationContent({
    required DateTime date,
    String language = 'ta',
    double? latitude,
    double? longitude,
    double? utcOffsetHours,
  }) {
    final user = AuthService.currentUser;
    final lat = latitude ?? user?.latitude ?? 13.0827;
    final lon = longitude ?? user?.longitude ?? 80.2707;
    final tzOffset = utcOffsetHours ?? user?.timezone ?? 5.5;

    final calData = DailyCalendarEngine.calculate(
      targetDate: DateTime(date.year, date.month, date.day),
      latitude: lat,
      longitude: lon,
      utcOffsetHours: tzOffset,
    );

    final payload = formatPayload(date);

    if (language == 'en') {
      final engDate = DateFormat('dd MMM yyyy').format(date);
      const title = '🙏 Good Morning!';
      final body = "Today's Panchangam – $engDate\n"
          '• Day: ${calData.weekdayEn}\n'
          '• Tithi: ${calData.tithiNameTa}\n'
          '• Nakshatra: ${calData.nakshatraNameTa}\n'
          'Wishing you a blessed day ahead!';
      return DailyPanchangamNotificationContent(
        date: date,
        title: title,
        body: body,
        payload: payload,
        calendarData: calData,
      );
    }

    final dayStr = date.day.toString().padLeft(2, '0');
    final monthTa = _tamilMonths[date.month - 1];
    final fullWeekday =
        _fullTamilWeekdays[calData.weekdayTa] ?? '${calData.weekdayTa}கிழமை';
    const title = '🙏 இனிய காலை வணக்கம்!';
    final body = 'இன்றைய பஞ்சாங்கம் – $dayStr $monthTa ${date.year}\n'
        '• கிழமை: $fullWeekday\n'
        '• திதி: ${calData.tithiNameTa}\n'
        '• நட்சத்திரம்: ${calData.nakshatraNameTa}\n'
        'இன்றைய நாள் சிறப்பாக அமைய வாழ்த்துகள்!';

    return DailyPanchangamNotificationContent(
      date: date,
      title: title,
      body: body,
      payload: payload,
      calendarData: calData,
    );
  }

  NotificationDetails _buildDetails(String title, String body) {
    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(
        body,
        contentTitle: title,
      ),
    );
    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    return NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );
  }

  /// Cancels any stale rolling notifications and schedules the next 14 days
  /// when enabled, or leaves them cancelled when disabled.
  Future<void> syncSchedule() async {
    if (!_isPluginSupported) return;
    await _ensureTimezoneReady();

    for (int i = 0; i < maxCleanupIds; i++) {
      try {
        await _plugin.cancel(id: baseNotificationId + i);
      } catch (_) {}
    }

    final prefs = await loadPreferences();
    if (!prefs.enabled) return;

    AndroidScheduleMode scheduleMode = AndroidScheduleMode.inexactAllowWhileIdle;
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl != null) {
      try {
        final canExact = await androidImpl.canScheduleExactNotifications();
        if (canExact == true) {
          scheduleMode = AndroidScheduleMode.exactAllowWhileIdle;
        }
      } catch (_) {}
    }

    final now = DateTime.now();
    final upcomingTimes = computeUpcomingScheduleTimes(
      now: now,
      hour: prefs.hour,
      minute: prefs.minute,
      count: rollingDaysCount,
    );

    for (int i = 0; i < upcomingTimes.length; i++) {
      final dt = upcomingTimes[i];
      final content = buildNotificationContent(
        date: dt,
        language: prefs.language,
      );
      final scheduledTz = tz.TZDateTime(
        tz.local,
        dt.year,
        dt.month,
        dt.day,
        dt.hour,
        dt.minute,
      );
      await _plugin.zonedSchedule(
        id: baseNotificationId + i,
        title: content.title,
        body: content.body,
        scheduledDate: scheduledTz,
        notificationDetails: _buildDetails(content.title, content.body),
        androidScheduleMode: scheduleMode,
        payload: content.payload,
      );
    }
  }

  /// Sends an immediate test notification for [date] (defaults to today).
  Future<DailyPanchangamNotificationContent> showTestNotification({
    DateTime? date,
  }) async {
    final prefs = await loadPreferences();
    final target = date ?? DateTime.now();
    final content = buildNotificationContent(
      date: target,
      language: prefs.language,
    );
    if (_isPluginSupported) {
      await _createAndroidChannel();
      await _requestPermissionsIfNeeded();
      await _plugin.show(
        id: testNotificationId,
        title: content.title,
        body: content.body,
        notificationDetails: _buildDetails(content.title, content.body),
        payload: content.payload,
      );
    }
    return content;
  }
}
