import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../engine/dignity_engine.dart';
import '../../models/daily_calendar_models.dart';
import '../../models/dosham_result_model.dart';
import '../../models/horoscope_calculation_result.dart';
import '../../models/jaathaga_kurippugal_model.dart';
import '../../models/planet_position.dart';
import '../../models/planet_status_model.dart';
import '../../models/user_model.dart';
import '../../models/varga_chart_model.dart';
import '../../models/yogi_calculation_result.dart';
import '../../models/nazhigai_result.dart';
import '../../services/aadhi_antha_nazhigai_calculator.dart';
import '../../services/ashtakavarga_calculator.dart';
import '../../services/astrology_calculator.dart';
import '../../services/auth_service.dart';
import '../../services/daily_calendar_engine.dart';
import '../../services/jaathaga_kurippugal_calculator.dart';
import '../../services/jathaga_eras_calculator.dart';
import '../../services/nazhigai_calculator.dart';
import '../../services/pdf_generator_service.dart';
import '../../services/planet_status_calculator.dart';
import '../../services/profile_service.dart';
import '../../services/rahu_ketu_dosham_calculator.dart';
import '../../services/sevvai_dosham_calculator.dart';
import '../../services/varga_calculator.dart';
import '../../services/yogi_calculator.dart';
import '../../widgets/astro_card.dart';
import '../../widgets/cosmic_background.dart';
import '../../widgets/south_indian_jathagam_widget.dart';
import '../../widgets/varga_chart_widget.dart';
import '../../modules/horoscope/current_age_card.dart';
import 'package:printing/printing.dart';

class JaathagaKurippugalScreen extends StatefulWidget {
  final UserModel? user;
  @visibleForTesting
  final DateTime Function()? nowProvider;

  const JaathagaKurippugalScreen({
    super.key,
    this.user,
    this.nowProvider,
  });

  @override
  State<JaathagaKurippugalScreen> createState() => _JaathagaKurippugalScreenState();
}

class _JaathagaKurippugalScreenState extends State<JaathagaKurippugalScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late UserModel _user;
  late DateTime _birthDt;
  late HoroscopeCalculationResult _astroData;
  late JaathagaKurippugalResult _notes;
  late PlanetStatusReport _planetStatusReport;
  late YogiCalculationResult _yogiResult;
  late SevvaiDoshamResult _sevvaiResult;
  late RahuKetuDoshamResult _rahuKetuResult;
  late AshtakavargaResult _ashtakavargaResult;
  late AadhiAnthaNazhigaiResult _aadhiAnthaResult;
  late NazhigaiResult _udayadhiResult;
  late DailyLagnaPeriod _syncedTransitLagna;
  late Map<String, dynamic> _erasResult;
  
  VargaType _selectedVarga = VargaType.d9;
  late VargaChartResult _currentVargaResult;

  int _selectedTabIndex = 0;
  String _selectedAshtakavargaPlanet = 'SAV';

  final List<String> _tabs = [
    'பொது பஞ்சாங்க குறிப்புகள்',
    'அஷ்டவர்க்க சக்கரம்',
    'வர்க்க சக்கரம் (D1-D60)',
  ];

  static const Map<int, int> _gridIndexToRasiIndex = {
    0: 11, // Meenam
    1: 0,  // Mesham
    2: 1,  // Rishabam
    3: 2,  // Mithunam
    7: 3,  // Kadagam
    11: 4, // Simmam
    15: 5, // Kanni
    14: 6, // Thulam
    13: 7, // Viruchigam
    12: 8, // Dhanusu
    8: 9,  // Makaram
    4: 10, // Kumbam
  };

  static const Map<String, String> _ashtavargaPlanetDisplayTa = {
    'SAV': 'சர்வாஷ்ட வர்க்கம் (SAV)',
    'Sun': 'சூரியன் (Sun BAV)',
    'Moon': 'சந்திரன் (Moon BAV)',
    'Mars': 'செவ்வாய் (Mars BAV)',
    'Mercury': 'புதன் (Mercury BAV)',
    'Jupiter': 'குரு (Jupiter BAV)',
    'Venus': 'சுக்கிரன் (Venus BAV)',
    'Saturn': 'சனி (Saturn BAV)',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ProfileService().addListener(_onProfileChanged);
    _loadAndCalculateData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ProfileService().removeListener(_onProfileChanged);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant JaathagaKurippugalScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user != widget.user || oldWidget.nowProvider != widget.nowProvider) {
      _loadAndCalculateData(widget.user);
    }
  }

  (double, double, double) _effectiveCoordinates() {
    final double lat = (_user.latitude != 0.0) ? _user.latitude : 10.3673;
    final double lon = (_user.longitude != 0.0) ? _user.longitude : 77.9803;
    final double tz = (_user.timezone != 0.0) ? _user.timezone : 5.5;
    return (lat, lon, tz);
  }

  DailyLagnaPeriod _resolveCurrentTransitLagna() {
    final (lat, lon, tz) = _effectiveCoordinates();
    return DailyCalendarEngine.resolveTransitLagna(
      dateTime: _birthDt,
      latitude: lat,
      longitude: lon,
      utcOffsetHours: tz,
      now: widget.nowProvider?.call(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {
        _syncedTransitLagna = _resolveCurrentTransitLagna();
      });
    }
  }

  void _onProfileChanged() {
    if (!mounted || widget.user != null) return;
    final updated = AuthService.currentUser ?? ProfileService().activeProfile;
    setState(() {
      _loadAndCalculateData(updated);
    });
  }

  String get _syncedTransitLagnaDisplay =>
      '${_syncedTransitLagna.rasiNameTa} (${_syncedTransitLagna.rasiNameEn}) (${_syncedTransitLagna.timeRange})';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is UserModel && args != _user) {
      setState(() {
        _loadAndCalculateData(args);
      });
    } else if (widget.user == null && AuthService.currentUser != null && AuthService.currentUser != _user) {
      setState(() {
        _loadAndCalculateData(AuthService.currentUser);
      });
    }
  }

  DateTime _parseDob(String dob) {
    final clean = dob.trim();
    final iso = DateTime.tryParse(clean);
    if (iso != null) return iso;

    final separator = clean.contains('/') ? '/' : (clean.contains('-') ? '-' : null);
    if (separator != null) {
      final parts = clean.split(separator);
      if (parts.length == 3) {
        if (parts[0].length == 4) {
          // YYYY-MM-DD
          final y = int.tryParse(parts[0]);
          final m = int.tryParse(parts[1]);
          final d = int.tryParse(parts[2]);
          if (y != null && m != null && d != null) return DateTime(y, m, d);
        } else {
          // DD-MM-YYYY
          final d = int.tryParse(parts[0]);
          final m = int.tryParse(parts[1]);
          final y = int.tryParse(parts[2]);
          if (y != null && m != null && d != null) return DateTime(y, m, d);
        }
      }
    }
    return DateTime(1999, 10, 9);
  }

  (int, int) _parseTob(String tob) {
    final clean = tob.trim();
    int hour = 9;
    int minute = 20;
    final digits = RegExp(r'(\d+):(\d+)').firstMatch(clean);
    if (digits != null) {
      hour = int.tryParse(digits.group(1)!) ?? 9;
      minute = int.tryParse(digits.group(2)!) ?? 20;
      if (clean.toUpperCase().contains('PM') && hour < 12) hour += 12;
      if (clean.toUpperCase().contains('AM') && hour == 12) hour = 0;
    }
    return (hour, minute);
  }

  void _loadAndCalculateData([UserModel? customUser]) {
    _user = customUser ??
        widget.user ??
        AuthService.currentUser ??
        UserModel(
          id: 'default_sankara',
          name: 'SANKARA NARAYANAN A',
          mobile: '+919876543210',
          gender: 'Male',
          dob: '1999-10-09',
          timeOfBirth: '09:20 AM',
          placeOfBirth: 'Dindigul',
          city: 'Dindigul',
          state: 'Tamil Nadu',
          country: 'India',
          zodiac: 'Virgo (Kanni)',
          nakshatra: 'Hasta',
          lagna: 'Scorpio',
          walletBalance: 500.0,
          profilePhoto: '',
          latitude: 10.3673,
          longitude: 77.9803,
          timezone: 5.5,
        );

    final parsedDob = _parseDob(_user.dob);
    final (hour, minute) = _parseTob(_user.timeOfBirth);

    _birthDt = DateTime(parsedDob.year, parsedDob.month, parsedDob.day, hour, minute);

    final (lat, lon, tz) = _effectiveCoordinates();

    _astroData = AstrologyCalculator.calculateHoroscope(
      dateOfBirth: _birthDt,
      latitude: lat,
      longitude: lon,
      utcOffsetHours: tz,
    );

    _notes = JaathagaKurippugalCalculator.calculateNotes(user: _user, birthDateTime: _birthDt);
    _planetStatusReport = PlanetStatusCalculator.calculatePlanetStatuses(_astroData.planets);
    _yogiResult = YogiCalculator.calculateYogi(
      sunLongitude: _astroData.sun.longitude,
      moonLongitude: _astroData.moon.longitude,
    );
    _sevvaiResult = SevvaiDoshamCalculator.calculateSevvaiDosham(_astroData.planets);
    _rahuKetuResult = RahuKetuDoshamCalculator.calculateRahuKetuDosham(_astroData.planets);
    _ashtakavargaResult = AshtakavargaCalculator.calculateAshtakavarga(_astroData.planets);
    _aadhiAnthaResult = AadhiAnthaNazhigaiCalculator.calculate(
      moonLongitude: _astroData.moon.longitude,
      nakshatraNameTa: _astroData.moon.nakshatraNameTa,
      birthDateTime: _birthDt,
      utcOffsetHours: tz,
    );
    _syncedTransitLagna = _resolveCurrentTransitLagna();
    _udayadhiResult = NazhigaiCalculator.calculateUdayadhiNazhigaiForLocation(
      eventTime: _birthDt,
      latitude: lat,
      longitude: lon,
      utcOffsetHours: tz,
    );
    _erasResult = JathagaErasCalculator.calculateAllEras(
      day: _birthDt.day,
      month: _birthDt.month,
      year: _birthDt.year,
      hour: _birthDt.hour,
      minute: _birthDt.minute,
    );

    _currentVargaResult = VargaCalculator.calculateVarga(type: _selectedVarga, planets: _astroData.planets);
  }

  void _onVargaChanged(VargaType newVarga) {
    setState(() {
      _selectedVarga = newVarga;
      _currentVargaResult = VargaCalculator.calculateVarga(type: newVarga, planets: _astroData.planets);
    });
  }

  void _printPdf() async {
    final pdfBytes = await PdfGeneratorService.generateHoroscopePdf(user: _user);
    await Printing.layoutPdf(onLayout: (format) async => pdfBytes);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CosmicBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    IconButton(
                       onPressed: () => Navigator.of(context).pop(),
                       icon: const Icon(Icons.arrow_back_ios_rounded, color: AppColors.lightGold),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'பஞ்சாங்க குறிப்புகள்',
                            style: GoogleFonts.cinzel(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.lightGold,
                              letterSpacing: 1.2,
                            ),
                          ),
                          Text(
                            '${_user.name} • ${_user.dob} • ${_user.placeOfBirth.isNotEmpty ? _user.placeOfBirth : _user.city}',
                            style: GoogleFonts.outfit(fontSize: 11, color: AppColors.textSecondary),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.sync_rounded, color: AppColors.lightGold),
                      tooltip: 'புதுப்பி (Sync with Current Profile)',
                      onPressed: () {
                        setState(() {
                          _loadAndCalculateData(AuthService.currentUser);
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: AppColors.backgroundMid,
                            duration: const Duration(seconds: 2),
                            content: Text(
                              'ஜாதக விவரங்கள் புதுப்பிக்கப்பட்டன: ${_user.name} (${_user.dob} ${_user.timeOfBirth})',
                              style: GoogleFonts.outfit(color: AppColors.lightGold),
                            ),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.picture_as_pdf_rounded, color: AppColors.primaryGold),
                      tooltip: 'PDF அச்சிடு (Print Horoscope PDF)',
                      onPressed: _printPdf,
                    ),
                    IconButton(
                      icon: const Icon(Icons.tune_rounded, color: AppColors.lightGold),
                      tooltip: 'PDF Settings',
                      onPressed: () => Navigator.of(context).pushNamed('/pdf_settings'),
                    ),
                  ],
                ),
              ),

              // Filter / Section Tabs Scrollable Horizontal Bar
              SizedBox(
                height: 44,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: _tabs.length,
                  itemBuilder: (context, idx) {
                    final isSelected = _selectedTabIndex == idx;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(
                          _tabs[idx],
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            color: isSelected ? Colors.black : AppColors.lightGold,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: AppColors.primaryGold,
                        backgroundColor: AppColors.backgroundMid,
                        side: BorderSide(
                          color: isSelected ? AppColors.primaryGold : AppColors.borderGold.withValues(alpha: 0.4),
                        ),
                        onSelected: (val) {
                          if (val) setState(() => _selectedTabIndex = idx);
                        },
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),

              // Tab Body Content
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: _buildCurrentTabContent(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentTabContent() {
    switch (_selectedTabIndex) {
      case 0:
        return _buildGeneralAndPanchangTab();
      case 1:
        return _buildAshtakavargaTab();
      case 2:
        return _buildVargaChartsTab();
      default:
        return _buildGeneralAndPanchangTab();
    }
  }

  // ---------------------------------------------------------------------------
  // Tab 0: General Panchanga Kurippugal (பொது பஞ்சாங்க குறிப்புகள்)
  // ---------------------------------------------------------------------------
  Widget _buildGeneralAndPanchangTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. பிறப்பு விவரங்கள் (Birth Profile)
        _buildSectionCard(
          title: 'பிறப்பு விவரங்கள் (Birth Profile)',
          icon: Icons.person_rounded,
          rows: [
            _InfoRow('ஜாதகர் பெயர்', _notes.personName),
            _InfoRow('பாலினம்', _notes.gender),
            _InfoRow('வயது', _notes.age),
            _InfoRow('பிறந்த ஆங்கில தேதி', _notes.englishDate),
            _InfoRow('தமிழ் தேதி', _notes.tamilDate),
            _InfoRow('கிழமை', _notes.weekday),
            _InfoRow('பிறந்த நேரம்', _notes.timeOfBirth),
            _InfoRow('பிறந்த இடம்', _notes.placeOfBirth),
          ],
        ),
        const SizedBox(height: 14),

        // நடப்பு வயது (Current Age)
        CurrentAgeCard(birthDateTime: _birthDt),
        const SizedBox(height: 14),

        // 2. பொது பஞ்சாங்க குறிப்புகள் (General Panchangam)
        _buildSectionCard(
          title: 'பொது பஞ்சாங்க குறிப்புகள் (General Panchangam)',
          icon: Icons.calendar_today_rounded,
          rows: [
            _InfoRow('தமிழ் வருடம்', _notes.tamilYearName),
            _InfoRow('அயனம்', _notes.ayanaKalam),
            _InfoRow('லக்னம்', _syncedTransitLagnaDisplay),
            _InfoRow('ராசி', _notes.rasi),
            _InfoRow('நட்சத்திரம்', '${_notes.nakshatra} (${_notes.pada})'),
            _InfoRow('நட்சத்திர நாதன்', _notes.starLord),
            _InfoRow('திதி', '${_notes.paksha} ${_notes.thithi}'),
            _InfoRow('யோகம்', _notes.yoga),
            _InfoRow('கரணம்', _notes.karanam),
            _InfoRow('அமிர்தாதி யோகம்', _notes.amirthathiYoga),
            _InfoRow('முக்குண வேளை', _notes.mukkunaVelai),
            _InfoRow('யோகி', '${_yogiResult.yogiPlanetTa} (${_yogiResult.yogiNakshatraTa} - ${_yogiResult.yogiPada} பாதம்)'),
            _InfoRow('அவ யோகி', '${_yogiResult.avaYogiPlanetTa} (${_yogiResult.avaYogiNakshatraTa})'),
            _InfoRow('செவ்வாய் தோஷம்', _sevvaiResult.hasDosham ? 'தோஷம் உள்ளது (${_sevvaiResult.severityLevel})' : (_sevvaiResult.hasExemption ? 'தோஷ நிவர்த்தி (${_sevvaiResult.summaryTamil})' : 'தோஷம் இல்லை')),
            _InfoRow('ராகு தோஷம்', _rahuKetuResult.hasSarpaDosham ? 'சர்ப்ப தோஷம் உள்ளது (${_rahuKetuResult.rahuRasiTa})' : 'தோஷம் இல்லை (${_rahuKetuResult.rahuRasiTa})'),
            _InfoRow('கேது தோஷம்', 'கேது அமர்வு: ${_rahuKetuResult.ketuRasiTa} (${_rahuKetuResult.ketuHouseFromLagna}-ஆம் இடம்)'),
          ],
        ),
        const SizedBox(height: 14),

        // 3. தினசுத்தி & வருடங்கள் (Dina Suddhi & Year/Era Details)
        _buildDinaSuddhiContent(),
        const SizedBox(height: 14),

        // 4. கிரக நிலைகள் & நட்பு (Planetary Status & Dignity)
        _buildPlanetStatusContent(),
        const SizedBox(height: 14),

        // உதயாதி நாழிகை (Udayadhi Nazhigai)
        _buildUdayadhiNazhigaiContent(),
        const SizedBox(height: 14),

        // 5. ஆதி அந்த நாழிகை & உதயாதி நாழிகை (Aadhi Antha & Udayathi Nazhigai)
        _buildNazhigaiContent(),
        const SizedBox(height: 14),

        // 6. சூரிய நேரங்கள் & விசேஷ குறிப்புகள்
        _buildSectionCard(
          title: 'சூரிய நேரங்கள் & விசேஷ குறிப்புகள்',
          icon: Icons.wb_sunny_rounded,
          rows: [
            _InfoRow('சூரிய உதயம்', _notes.sunrise),
            _InfoRow('சூரிய அஸ்தமனம்', _notes.sunset),
            _InfoRow('திதி சூன்ய ராசிகள்', _notes.thithiSunyam),
            _InfoRow('நாம எழுத்துக்கள்', _notes.nameLetters),
            _InfoRow('கணம் / யோனி', '${_notes.gana} / ${_notes.yoni}'),
            _InfoRow('ரஜ்ஜு / பறவை', '${_notes.rajju} / ${_notes.bird}'),
            _InfoRow('மரம் / வகை', '${_notes.tree} (${_notes.treeType})'),
          ],
        ),
        const SizedBox(height: 14),

        // 7. ஜாதக கட்டங்கள் (South Indian Jathagam Widget)
        SouthIndianJathagamWidget(
          user: _user,
          syncedTransitLagna: _syncedTransitLagna,
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Topic 1: Dina Suddhi & Varudangal (தினசுத்தி & வருடங்கள்)
  // ---------------------------------------------------------------------------
  Widget _buildDinaSuddhiContent() {
    return _buildSectionCard(
      title: 'தினசுத்தி வருடக் குறிப்புகள் (Dina Suddhi Year & Era Details)',
      icon: Icons.history_edu_rounded,
      rows: [
        _InfoRow('ஆங்கில வருடம்', '${_erasResult['gregorian_year']}'),
        _InfoRow('திருவள்ளுவர் ஆண்டு', '${_erasResult['thiruvalluvar_year']}'),
        _InfoRow('சாலிவாகன வருடம் / சகாப்தம்', '${_erasResult['salivahana_year']}'),
        _InfoRow('கலியுகாதி வருடம்', '${_erasResult['kaliyugadhi_year']}'),
        _InfoRow('கொல்லம் வருடம்', '${_erasResult['kollam_year']}'),
        _InfoRow('பசலி ஆண்டு', '${_erasResult['fasli_year']}'),
        _InfoRow('ஹிஜ்ரி வருடம்', '${_erasResult['hijri_year']}'),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Topic 2: Detailed Planet Status (கிரக நிலைகள் & நட்பு)
  // ---------------------------------------------------------------------------
  Widget _buildPlanetStatusContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Summary metrics
        Row(
          children: [
            Expanded(child: _buildMetricMiniCard('ஆட்சி / உச்சம்', '${_planetStatusReport.ownHouseCount + _planetStatusReport.exaltedCount}', Colors.greenAccent)),
            const SizedBox(width: 8),
            Expanded(child: _buildMetricMiniCard('அஸ்தமனம்', '${_planetStatusReport.combustCount}', Colors.orangeAccent)),
            const SizedBox(width: 8),
            Expanded(child: _buildMetricMiniCard('நீசம்', '${_planetStatusReport.debilitatedCount}', Colors.redAccent)),
            const SizedBox(width: 8),
            Expanded(child: _buildMetricMiniCard('வக்ரம்', '${_planetStatusReport.retrogradeCount}', Colors.cyanAccent)),
          ],
        ),
        const SizedBox(height: 14),

        // Structured Table
        Container(
          decoration: BoxDecoration(
            color: AppColors.cardSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 14, right: 14, top: 14, bottom: 6),
                child: Row(
                  children: [
                    const Icon(Icons.stars_rounded, color: AppColors.primaryGold, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'கிரக நிலைகள் & நட்பு (Planet Status & Dignity)',
                        style: GoogleFonts.cinzel(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.lightGold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: AppColors.borderGold, height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowHeight: 38,
                  dataRowMinHeight: 34,
                  dataRowMaxHeight: 38,
                  columnSpacing: 14,
                  horizontalMargin: 12,
                  headingRowColor: WidgetStateProperty.all(AppColors.backgroundMid),
                  columns: [
                    DataColumn(label: Text('கிரகம்', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppColors.lightGold, fontSize: 11))),
                    DataColumn(label: Text('ராசி', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppColors.lightGold, fontSize: 11))),
                    DataColumn(label: Text('நிலை / நட்பு', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppColors.lightGold, fontSize: 11))),
                    DataColumn(label: Text('அஸ்தமனம்', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppColors.lightGold, fontSize: 11))),
                    DataColumn(label: Text('நீசம் / உச்சம்', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppColors.lightGold, fontSize: 11))),
                    DataColumn(label: Text('வக்ரம்', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppColors.lightGold, fontSize: 11))),
                  ],
                  rows: _planetStatusReport.planetStatuses.map((s) {
                    final pos = PlanetPosition.fromKey(s.planetKey, s.degreeInRasi, rasiIndex: s.rasiIndex);
                    final dignityRes = DignityEngine.get(pos);
                    String dignityText = 'இயல்பு';
                    Color dignityColor = Colors.white60;
                    FontWeight dignityWeight = FontWeight.normal;

                    if (dignityRes != null) {
                      dignityText = '${dignityRes.symbol} ${dignityRes.name}';
                      dignityColor = dignityRes.name == 'உச்சம்' ? Colors.greenAccent : Colors.redAccent;
                      dignityWeight = FontWeight.bold;
                    } else if (s.isExalted) {
                      dignityText = '↑ உச்சம்';
                      dignityColor = Colors.greenAccent;
                      dignityWeight = FontWeight.bold;
                    } else if (s.isDebilitated) {
                      dignityText = '↓ நீசம்';
                      dignityColor = Colors.redAccent;
                      dignityWeight = FontWeight.bold;
                    }

                    return DataRow(
                      cells: [
                        DataCell(Text(s.nameTa, style: GoogleFonts.outfit(color: AppColors.lightGold, fontWeight: FontWeight.bold, fontSize: 11))),
                        DataCell(Text(s.rasiNameTa, style: GoogleFonts.outfit(color: Colors.white, fontSize: 11))),
                        DataCell(Text(s.dignity.tamilLabel, style: GoogleFonts.outfit(color: Colors.white70, fontSize: 11))),
                        DataCell(Text(s.isCombust ? '☀ அஸ்தமனம்' : 'இல்லை', style: GoogleFonts.outfit(color: s.isCombust ? Colors.orangeAccent : Colors.white60, fontWeight: s.isCombust ? FontWeight.bold : FontWeight.normal, fontSize: 11))),
                        DataCell(Text(dignityText, style: GoogleFonts.outfit(color: dignityColor, fontWeight: dignityWeight, fontSize: 11))),
                        DataCell(Text(s.isRetrograde ? 'வக்ரம்' : 'நேர்கதி', style: GoogleFonts.outfit(color: s.isRetrograde ? Colors.cyanAccent : Colors.white60, fontSize: 11))),
                      ],
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Udayadhi Nazhigai (உதயாதினாழிகை)
  // ---------------------------------------------------------------------------
  Widget _buildUdayadhiNazhigaiContent() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderGold.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.timer_rounded, color: AppColors.primaryGold, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'உதயாதினாழிகை (Udayadhi Nazhigai)',
                  style: GoogleFonts.cinzel(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.lightGold,
                  ),
                ),
              ),
            ],
          ),
          const Divider(color: AppColors.borderGold, height: 16),
          const SizedBox(height: 8),
          Center(
            child: Column(
              children: [
                Text(
                  _udayadhiResult.formattedValueTa,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cinzel(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryGold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _udayadhiResult.formattedValueEn,
                  style: GoogleFonts.outfit(fontSize: 13, color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Divider(color: Colors.white12),
          const SizedBox(height: 10),

          // Grid Breakdown
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    Text('நாழிகை', style: GoogleFonts.outfit(fontSize: 11, color: AppColors.textSecondary)),
                    const SizedBox(height: 4),
                    Text(
                      '${_udayadhiResult.nazhigai}',
                      style: GoogleFonts.cinzel(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.lightGold),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 36, color: Colors.white12),
              Expanded(
                child: Column(
                  children: [
                    Text('விநாழிகை', style: GoogleFonts.outfit(fontSize: 11, color: AppColors.textSecondary)),
                    const SizedBox(height: 4),
                    Text(
                      '${_udayadhiResult.vinazhigai}',
                      style: GoogleFonts.cinzel(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.lightGold),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Topic 3: Nazhigai (ஆதி அந்த நாழிகை & உதயாதி நாழிகை)
  // ---------------------------------------------------------------------------
  Widget _buildNazhigaiContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionCard(
          title: 'ஆதி அந்த பரம நாழிகை (Nakshatra Duration Metrics)',
          icon: Icons.timer_rounded,
          rows: [
            _InfoRow('நட்சத்திரம்', '${_aadhiAnthaResult.nakshatraNameTa} (${_aadhiAnthaResult.pada}-ஆம் பாதம்)'),
            _InfoRow('கோச்சார லக்னம் (Transit Lagna)', _syncedTransitLagnaDisplay),
            if (_aadhiAnthaResult.nakshatraStartTimeFormatted.isNotEmpty)
              _InfoRow('நட்சத்திர ஆரம்ப நேரம்', _aadhiAnthaResult.nakshatraStartTimeFormatted),
            if (_aadhiAnthaResult.nakshatraEndTimeFormatted.isNotEmpty)
              _InfoRow('நட்சத்திர முடிவு நேரம்', _aadhiAnthaResult.nakshatraEndTimeFormatted),
            if (_aadhiAnthaResult.originalDurationFormatted.isNotEmpty)
              _InfoRow('நட்சத்திர கால அளவு', _aadhiAnthaResult.originalDurationFormatted),
            _InfoRow('பரம நாழிகை (மொத்த அளவு)', _aadhiAnthaResult.paramaNazhigaiFormatted),
            if (_aadhiAnthaResult.padaDurationFormatted.isNotEmpty)
              _InfoRow('ஒரு பாத அளவு', _aadhiAnthaResult.padaDurationFormatted),
            _InfoRow('ஆதி நாழிகை (சென்ற நாழிகை)', _aadhiAnthaResult.aadhiNazhigaiFormatted),
            _InfoRow('அந்த நாழிகை (இருப்பு நாழிகை)', _aadhiAnthaResult.andhaNazhigaiFormatted),
            _InfoRow('நட்சத்திர முன்னேற்றம்', '${_aadhiAnthaResult.progressPercent.toStringAsFixed(1)}%'),
          ],
        ),
        const SizedBox(height: 6),

        // குறிப்பு (Note)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.backgroundMid.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.35)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline_rounded, color: AppColors.primaryGold, size: 15),
              const SizedBox(width: 8),
              Expanded(
                child: RichText(
                  text: TextSpan(
                    style: GoogleFonts.outfit(fontSize: 11.5, color: AppColors.lightGold),
                    children: [
                      TextSpan(
                        text: 'குறிப்பு: ',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppColors.primaryGold),
                      ),
                      const TextSpan(
                        text: 'நட்சத்திர பரம நாழிகை கணிதம் பாரம்பரிய முறைப்படி (Hours × 2.5, Minutes × 2.5) துல்லியமாக கணக்கிடப்பட்டுள்ளது',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        _buildSectionCard(
          title: 'உதயாதி நாழிகை (Udayathi Nazhigai)',
          icon: Icons.alarm_on_rounded,
          rows: [
            _InfoRow('சூரிய உதயம்', _notes.sunrise),
            _InfoRow('பிறந்த நேரம்', _notes.timeOfBirth),
            _InfoRow('உதயாதி நாழிகை முடிவு', _notes.udayathiNazhi),
            _InfoRow('பிறந்த நேர ஓரை', _notes.hora),
            _InfoRow('அகஸ் (பகல் அளவு)', _notes.akas),
            _InfoRow('நேந்திரம் / ஜீவன்', '${_notes.nendhiram} / ${_notes.jeevan}'),
          ],
        ),
      ],
    );
  }



  // ---------------------------------------------------------------------------
  // Tab 1: Ashtakavarga Chakkaram (அஷ்டவர்க்க சக்கரம்)
  // ---------------------------------------------------------------------------
  Widget _buildAshtakavargaTab() {
    List<int> currentScores;
    if (_selectedAshtakavargaPlanet == 'SAV') {
      currentScores = _ashtakavargaResult.sarvashtakavarga;
    } else {
      currentScores = _ashtakavargaResult.bhinnashtakavarga[_selectedAshtakavargaPlanet] ?? List.filled(12, 0);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // SAV summary banner
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.backgroundMid,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primaryGold),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'சர்வ அஷ்டவர்க்க மொத்த புள்ளிகள் (Total SAV):',
                  style: GoogleFonts.outfit(color: AppColors.lightGold, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${_ashtakavargaResult.totalSavPoints} / 337',
                style: GoogleFonts.outfit(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Planet Filter Tabs Horizontal Scroll
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _ashtavargaPlanetDisplayTa.keys.map((key) {
              final isSel = _selectedAshtakavargaPlanet == key;
              return GestureDetector(
                onTap: () => setState(() => _selectedAshtakavargaPlanet = key),
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSel ? AppColors.primaryGold.withValues(alpha: 0.25) : AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSel ? AppColors.primaryGold : Colors.white12,
                      width: isSel ? 1.5 : 0.8,
                    ),
                  ),
                  child: Text(
                    key == 'SAV' ? 'SAV (மொத்தம்)' : key,
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isSel ? AppColors.lightGold : Colors.white70,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),

        // Ashtakavarga South Indian Chart Card
        AstroCard(
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.grid_on_rounded, color: AppColors.primaryGold, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _ashtavargaPlanetDisplayTa[_selectedAshtakavargaPlanet] ?? '',
                        style: GoogleFonts.cinzel(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.lightGold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.backgroundDeep,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.primaryGold, width: 1.5),
                    ),
                    child: Stack(
                      children: [
                        Center(
                          child: Container(
                            width: 100,
                            height: 50,
                            alignment: Alignment.center,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _selectedAshtakavargaPlanet == 'SAV' ? 'சர்வாஷ்டம்' : 'அஷ்டவர்க்கம்',
                                  style: GoogleFonts.cinzel(
                                    color: AppColors.primaryGold.withValues(alpha: 0.9),
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  _selectedAshtakavargaPlanet == 'SAV' ? 'Total: 337' : _selectedAshtakavargaPlanet,
                                  style: GoogleFonts.outfit(
                                    color: AppColors.textSecondary,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: GridView.builder(
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                            ),
                            itemCount: 16,
                            itemBuilder: (context, index) {
                              final isCenter = (index == 5 || index == 6 || index == 9 || index == 10);
                              if (isCenter) return const SizedBox.shrink();

                              final rasiIdx = _gridIndexToRasiIndex[index] ?? 0;
                              final rasiName = AstrologyCalculator.rasiNamesTa[rasiIdx];
                              final bindu = currentScores[rasiIdx];
                              final isLagna = _astroData.lagna.rasiIndex == rasiIdx;

                              final bool isGood = _selectedAshtakavargaPlanet == 'SAV' ? bindu >= 28 : bindu >= 4;

                              return Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: isLagna
                                      ? AppColors.primaryGold.withValues(alpha: 0.18)
                                      : (isGood
                                          ? Colors.green.shade900.withValues(alpha: 0.25)
                                          : Colors.red.shade900.withValues(alpha: 0.15)),
                                  border: Border.all(
                                    color: isLagna
                                        ? AppColors.primaryGold
                                        : (isGood ? Colors.greenAccent.withValues(alpha: 0.5) : Colors.brown.shade400),
                                    width: isLagna ? 1.5 : 0.6,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          rasiName,
                                          style: GoogleFonts.outfit(
                                            fontSize: 8.5,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                        if (isLagna)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 0.5),
                                            decoration: BoxDecoration(
                                              color: Colors.red.shade900,
                                              borderRadius: BorderRadius.circular(3),
                                            ),
                                            child: Text(
                                              'லக்',
                                              style: GoogleFonts.outfit(
                                                fontSize: 7,
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    Center(
                                      child: Text(
                                        '$bindu',
                                        style: GoogleFonts.cinzel(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: isGood ? Colors.greenAccent : AppColors.lightGold,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      'பிந்து',
                                      style: GoogleFonts.outfit(fontSize: 7, color: Colors.white38),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // SAV Points Row
        _buildSectionCard(
          title: 'ராசி வாரியாக சர்வ அஷ்டவர்க்க பரல்கள் (SAV)',
          icon: Icons.grid_view_rounded,
          rows: List.generate(12, (i) {
            final rasiName = AstrologyCalculator.rasiNamesTa[i];
            final points = _ashtakavargaResult.sarvashtakavarga[i];
            return _InfoRow(rasiName, '$points பரல்கள் ${points >= 28 ? "(சுபம்)" : "(மத்திமம்)"}');
          }),
        ),
        const SizedBox(height: 14),

        // Full Ashtakavarga Matrix Table
        AstroCard(
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'அனைத்து கிரக பிந்து அட்டவணை (Full Ashtakavarga Matrix)',
                  style: GoogleFonts.cinzel(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.lightGold,
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowHeight: 34,
                    dataRowMinHeight: 30,
                    dataRowMaxHeight: 34,
                    horizontalMargin: 8,
                    columnSpacing: 12,
                    headingRowColor: WidgetStateProperty.all(AppColors.backgroundMid),
                    columns: [
                      DataColumn(label: Text('ராசி', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppColors.lightGold, fontSize: 11))),
                      DataColumn(label: Text('சூ', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppColors.lightGold, fontSize: 11))),
                      DataColumn(label: Text('சந்', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppColors.lightGold, fontSize: 11))),
                      DataColumn(label: Text('செவ்', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppColors.lightGold, fontSize: 11))),
                      DataColumn(label: Text('பு', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppColors.lightGold, fontSize: 11))),
                      DataColumn(label: Text('குரு', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppColors.lightGold, fontSize: 11))),
                      DataColumn(label: Text('சுக்', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppColors.lightGold, fontSize: 11))),
                      DataColumn(label: Text('சனி', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppColors.lightGold, fontSize: 11))),
                      DataColumn(label: Text('SAV', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.greenAccent, fontSize: 11))),
                    ],
                    rows: List.generate(12, (idx) {
                      final rasiName = AstrologyCalculator.rasiNamesTa[idx];
                      final sunB = _ashtakavargaResult.bhinnashtakavarga['Sun']![idx];
                      final moonB = _ashtakavargaResult.bhinnashtakavarga['Moon']![idx];
                      final marsB = _ashtakavargaResult.bhinnashtakavarga['Mars']![idx];
                      final mercB = _ashtakavargaResult.bhinnashtakavarga['Mercury']![idx];
                      final jupB = _ashtakavargaResult.bhinnashtakavarga['Jupiter']![idx];
                      final venB = _ashtakavargaResult.bhinnashtakavarga['Venus']![idx];
                      final satB = _ashtakavargaResult.bhinnashtakavarga['Saturn']![idx];
                      final savB = _ashtakavargaResult.sarvashtakavarga[idx];
                      final isLagna = _astroData.lagna.rasiIndex == idx;

                      return DataRow(
                        color: isLagna ? WidgetStateProperty.all(AppColors.primaryGold.withValues(alpha: 0.12)) : null,
                        cells: [
                          DataCell(Text(rasiName, style: GoogleFonts.outfit(color: isLagna ? AppColors.lightGold : Colors.white, fontWeight: isLagna ? FontWeight.bold : FontWeight.normal, fontSize: 11))),
                          DataCell(Text('$sunB', style: GoogleFonts.outfit(color: Colors.white70, fontSize: 11))),
                          DataCell(Text('$moonB', style: GoogleFonts.outfit(color: Colors.white70, fontSize: 11))),
                          DataCell(Text('$marsB', style: GoogleFonts.outfit(color: Colors.white70, fontSize: 11))),
                          DataCell(Text('$mercB', style: GoogleFonts.outfit(color: Colors.white70, fontSize: 11))),
                          DataCell(Text('$jupB', style: GoogleFonts.outfit(color: Colors.white70, fontSize: 11))),
                          DataCell(Text('$venB', style: GoogleFonts.outfit(color: Colors.white70, fontSize: 11))),
                          DataCell(Text('$satB', style: GoogleFonts.outfit(color: Colors.white70, fontSize: 11))),
                          DataCell(Text('$savB', style: GoogleFonts.outfit(color: savB >= 28 ? Colors.greenAccent : Colors.amberAccent, fontWeight: FontWeight.bold, fontSize: 11))),
                        ],
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Tab 2: Varga Divisional Charts (D1 to D60)
  // ---------------------------------------------------------------------------
  Widget _buildVargaChartsTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.cardSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderGold.withValues(alpha: 0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'வர்க்க சக்கர தேர்வு (Select Divisional Chart)',
                style: GoogleFonts.cinzel(color: AppColors.lightGold, fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppColors.backgroundMid,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.primaryGold),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<VargaType>(
                    value: _selectedVarga,
                    isExpanded: true,
                    dropdownColor: AppColors.backgroundDeep,
                    icon: const Icon(Icons.arrow_drop_down_rounded, color: AppColors.primaryGold),
                    items: VargaType.values.map((v) {
                      return DropdownMenuItem<VargaType>(
                        value: v,
                        child: Text(
                          '${v.code} - ${v.tamilName} (${v.englishName})',
                          style: GoogleFonts.outfit(fontSize: 13, color: AppColors.lightGold, fontWeight: FontWeight.w600),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) _onVargaChanged(val);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'முக்கியத்துவம்: ${_selectedVarga.significance}',
                style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        VargaChartWidget(vargaResult: _currentVargaResult),
        const SizedBox(height: 16),

        // Table of planetary placements in current Varga
        _buildSectionCard(
          title: '${_selectedVarga.code} கிரக அமைப்புகள்',
          icon: Icons.list_alt_rounded,
          rows: _currentVargaResult.planets.values.map((p) {
            return _InfoRow(p.tamilName, '${p.rasiNameTa} (${p.rasiNameEn}) - ${p.degreeInVarga.toStringAsFixed(2)}°');
          }).toList(),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<_InfoRow> rows,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderGold.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primaryGold, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.cinzel(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.lightGold,
                  ),
                ),
              ),
            ],
          ),
          const Divider(color: AppColors.borderGold, height: 16),
          ...rows.map((r) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 155,
                      child: Text(
                        r.label,
                        style: GoogleFonts.outfit(fontSize: 11.5, color: AppColors.textSecondary),
                      ),
                    ),
                    const Text(' :  ', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                    Expanded(
                      child: Text(
                        r.value,
                        style: GoogleFonts.outfit(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }



  Widget _buildMetricMiniCard(String label, String val, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.backgroundMid,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          Text(label, style: GoogleFonts.outfit(fontSize: 9, color: AppColors.textSecondary)),
          const SizedBox(height: 2),
          Text(val, style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }
}

class _InfoRow {
  final String label;
  final String value;
  _InfoRow(this.label, this.value);
}
