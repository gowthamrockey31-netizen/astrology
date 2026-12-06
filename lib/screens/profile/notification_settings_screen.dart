import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../services/auth_service.dart';
import '../../services/daily_panchangam_notification_service.dart';
import '../../services/local_database_service.dart';
import '../../widgets/astro_card.dart';
import '../../widgets/cosmic_background.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  final LocalDatabaseService _db = LocalDatabaseService();
  final DailyPanchangamNotificationService _notifService =
      DailyPanchangamNotificationService();

  bool _dailyPanchangamAlerts = true;
  int _notifHour = 6;
  int _notifMinute = 0;
  String _notifLanguage = 'ta';
  bool _rahuKalamReminders = true;
  bool _consultationUpdates = true;
  bool _transitAlerts = false;
  bool _loading = true;

  String _stateKey(String name) =>
      'notif_${AuthService.currentUser?.id ?? 'default_usr'}_$name';

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final dailyPrefs = await _notifService.loadPreferences();
      String? rahu;
      String? consult;
      String? transit;
      if (_db.isSupported) {
        rahu = await _db.getStateValue(_stateKey('rahu'));
        consult = await _db.getStateValue(_stateKey('consult'));
        transit = await _db.getStateValue(_stateKey('transit'));
      }
      if (mounted) {
        setState(() {
          _dailyPanchangamAlerts = dailyPrefs.enabled;
          _notifHour = dailyPrefs.hour;
          _notifMinute = dailyPrefs.minute;
          _notifLanguage = dailyPrefs.language;
          if (rahu != null) _rahuKalamReminders = rahu == 'true';
          if (consult != null) _consultationUpdates = consult == 'true';
          if (transit != null) _transitAlerts = transit == 'true';
          _loading = false;
        });
        return;
      }
    } catch (_) {}
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _saveDailyPreferences() async {
    await _notifService.savePreferences(
      DailyNotificationPreferences(
        enabled: _dailyPanchangamAlerts,
        hour: _notifHour,
        minute: _notifMinute,
        language: _notifLanguage,
      ),
    );
  }

  Future<void> _pickNotificationTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _notifHour, minute: _notifMinute),
    );
    if (picked != null && mounted) {
      setState(() {
        _notifHour = picked.hour;
        _notifMinute = picked.minute;
      });
      await _saveDailyPreferences();
    }
  }

  String _formatTimeOfDay(int hour, int minute) {
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    final mStr = minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    return '${h12.toString().padLeft(2, '0')}:$mStr $period';
  }

  Future<void> _sendTestNotification() async {
    final content = await _notifService.showTestNotification();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.backgroundMid,
        content: Text(
          '${content.title}\n${content.body}',
          style: GoogleFonts.poppins(color: AppColors.textPrimary, fontSize: 12),
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _savePreference(String name, bool value) async {
    try {
      if (_db.isSupported) {
        await _db.setStateValue(_stateKey(name), value.toString());
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDeep,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundMid,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.lightGold,
            size: 20,
          ),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'Notification Settings',
          style: GoogleFonts.cinzel(
            color: AppColors.lightGold,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: CosmicBackground(
        child: SafeArea(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primaryGold),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildToggleCard(
                      icon: Icons.wb_sunny_outlined,
                      title: 'Daily Panchangam & Sunrise Alerts',
                      subtitle:
                          'Morning sunrise, tithi, nakshatra & nalla neram updates',
                      value: _dailyPanchangamAlerts,
                      onChanged: (val) {
                        setState(() => _dailyPanchangamAlerts = val);
                        _saveDailyPreferences();
                      },
                    ),
                    _buildDailyScheduleCard(),
                    _buildToggleCard(
                      icon: Icons.access_time_rounded,
                      title: 'Rahu Kalam & Yamagandam Reminders',
                      subtitle:
                          'Timely reminders before daily inauspicious periods',
                      value: _rahuKalamReminders,
                      onChanged: (val) {
                        setState(() => _rahuKalamReminders = val);
                        _savePreference('rahu', val);
                      },
                    ),
                    _buildToggleCard(
                      icon: Icons.support_agent_rounded,
                      title: 'Consultation & Queue Updates',
                      subtitle:
                          'Alerts when an astrologer accepts or updates your session',
                      value: _consultationUpdates,
                      onChanged: (val) {
                        setState(() => _consultationUpdates = val);
                        _savePreference('consult', val);
                      },
                    ),
                    _buildToggleCard(
                      icon: Icons.auto_awesome_outlined,
                      title: 'Planetary Transit Alerts',
                      subtitle:
                          'Major Gochara (Jupiter, Saturn, Rahu-Ketu) transit notices',
                      value: _transitAlerts,
                      onChanged: (val) {
                        setState(() => _transitAlerts = val);
                        _savePreference('transit', val);
                      },
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildDailyScheduleCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: AstroCard(
        hasGlow: false,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.schedule_rounded,
                    color: AppColors.lightGold, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Notification Time',
                    style: GoogleFonts.poppins(
                      color: AppColors.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                OutlinedButton(
                  onPressed:
                      _dailyPanchangamAlerts ? _pickNotificationTime : null,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: AppColors.primaryGold.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Text(
                    _formatTimeOfDay(_notifHour, _notifMinute),
                    style: GoogleFonts.poppins(
                      color: AppColors.lightGold,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.translate_rounded,
                    color: AppColors.lightGold, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Notification Language',
                    style: GoogleFonts.poppins(
                      color: AppColors.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                ChoiceChip(
                  label: const Text('தமிழ்'),
                  selected: _notifLanguage == 'ta',
                  selectedColor: AppColors.primaryGold,
                  labelStyle: TextStyle(
                    color: _notifLanguage == 'ta'
                        ? Colors.black
                        : AppColors.lightGold,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) {
                    setState(() => _notifLanguage = 'ta');
                    _saveDailyPreferences();
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('English'),
                  selected: _notifLanguage == 'en',
                  selectedColor: AppColors.primaryGold,
                  labelStyle: TextStyle(
                    color: _notifLanguage == 'en'
                        ? Colors.black
                        : AppColors.lightGold,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) {
                    setState(() => _notifLanguage = 'en');
                    _saveDailyPreferences();
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _sendTestNotification,
                icon: const Icon(Icons.notifications_active_outlined, size: 18),
                label: const Text('Send Test Notification'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGold,
                  foregroundColor: AppColors.textDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToggleCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: AstroCard(
        hasGlow: false,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        onTap: () => onChanged(!value),
        child: Row(
          children: [
            Icon(icon, color: AppColors.lightGold, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: AppColors.primaryGold,
            ),
          ],
        ),
      ),
    );
  }
}
