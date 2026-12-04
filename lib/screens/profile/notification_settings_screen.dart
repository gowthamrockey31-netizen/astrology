import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../services/local_database_service.dart';
import '../../services/profile_service.dart';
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

  bool _dailyPanchangamAlerts = true;
  bool _rahuKalamReminders = true;
  bool _consultationUpdates = true;
  bool _transitAlerts = false;
  bool _loading = true;

  String _stateKey(String name) =>
      'notif_${ProfileService().currentOwnerUserId}_$name';

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      if (_db.isSupported) {
        final panchang = await _db.getStateValue(_stateKey('panchang'));
        final rahu = await _db.getStateValue(_stateKey('rahu'));
        final consult = await _db.getStateValue(_stateKey('consult'));
        final transit = await _db.getStateValue(_stateKey('transit'));
        if (mounted) {
          setState(() {
            if (panchang != null) _dailyPanchangamAlerts = panchang == 'true';
            if (rahu != null) _rahuKalamReminders = rahu == 'true';
            if (consult != null) _consultationUpdates = consult == 'true';
            if (transit != null) _transitAlerts = transit == 'true';
            _loading = false;
          });
          return;
        }
      }
    } catch (_) {}
    if (mounted) {
      setState(() => _loading = false);
    }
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
                        _savePreference('panchang', val);
                      },
                    ),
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
