import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../models/kp2_birth_data.dart';
import '../models/kp2_planet.dart';
import '../models/kp2_ruling_planet.dart';

/// KP Ruling Planets Widget (ஆளும் கிரகங்கள்)
/// Displays the 10 ruling planet calculation positions matching the reference layout
/// plus detailed position breakdowns and deduplicated unique ruling planets.
class KP2RulingPlanetsWidget extends StatelessWidget {
  final KP2RulingPlanets rulingPlanets;
  final KP2BirthData? birthData;
  final VoidCallback? onEditTransit;

  const KP2RulingPlanetsWidget({
    super.key,
    required this.rulingPlanets,
    this.birthData,
    this.onEditTransit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryGold.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Reference Table Layout (ஆளும் கிரகங்கள் Table)
          _buildReferenceTable(context),

          if (rulingPlanets.transitAscendant != null &&
              rulingPlanets.transitMoon != null) ...[
            const SizedBox(height: 20),
            const Divider(color: Colors.white24, height: 1),
            const SizedBox(height: 16),

            // 2. Complete Transit Ascendant & Transit Moon Details
            _buildTransitDetailsSection(),
          ],

          if (rulingPlanets.birthAscendant != null &&
              rulingPlanets.transitAscendant != null &&
              rulingPlanets.birthMoon != null &&
              rulingPlanets.transitMoon != null) ...[
            const SizedBox(height: 20),
            const Divider(color: Colors.white24, height: 1),
            const SizedBox(height: 16),

            // 3. Birth Ascendant vs Transit Ascendant Comparison Table
            _buildComparisonTable(
              title: 'பிறப்பு லக்னம் vs கோச்சார லக்னம் ஒப்பீடு (Birth vs Transit Ascendant)',
              birth: rulingPlanets.birthAscendant!,
              transit: rulingPlanets.transitAscendant!,
              accentColor: Colors.tealAccent,
            ),

            const SizedBox(height: 18),

            // 4. Birth Moon vs Transit Moon Comparison Table
            _buildComparisonTable(
              title: 'பிறப்பு சந்திரன் vs கோச்சார சந்திரன் ஒப்பீடு (Birth vs Transit Moon)',
              birth: rulingPlanets.birthMoon!,
              transit: rulingPlanets.transitMoon!,
              accentColor: Colors.lightBlueAccent,
            ),
          ],

          const SizedBox(height: 20),
          const Divider(color: Colors.white24, height: 1),
          const SizedBox(height: 16),

          // 5. Detailed 10 Position List (Cards)
          _buildDetailedPositionsList(),

          const SizedBox(height: 18),
          const Divider(color: Colors.white12, height: 1),
          const SizedBox(height: 16),

          // 6. Deduplicated Unique Ruling Planets
          _buildUniquePlanetsSection(),
        ],
      ),
    );
  }

  /// Builds the 6-column reference table exactly matching the user's reference image
  Widget _buildReferenceTable(BuildContext context) {
    final activeTransit = rulingPlanets.transitData ?? birthData;
    final String dateStr = activeTransit != null
        ? DateFormat('dd-MM-yyyy').format(activeTransit.date)
        : DateFormat('dd-MM-yyyy').format(DateTime.now());
    final String timeStr = activeTransit?.time ?? '08:49:22 AM';
    final String placeStr = activeTransit?.place.isNotEmpty == true
        ? activeTransit!.place
        : 'Chennai, Kundrathur';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.black87, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Header: Title & Transit DateTime
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'ஆளும் கிரகங்கள்',
                style: GoogleFonts.notoSansTamil(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF7C1010), // Maroon / deep red
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$dateStr  $timeStr',
                    style: GoogleFonts.roboto(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF7C1010),
                    ),
                  ),
                  if (onEditTransit != null) ...[
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: onEditTransit,
                      child: const Padding(
                        padding: EdgeInsets.all(2.0),
                        child: Icon(Icons.edit_calendar, size: 16, color: Color(0xFF7C1010)),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Sub-bar: Location & Day Lord (Grey bar)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFBDBDBD), // Medium Grey matching image
              border: Border.all(color: Colors.black87, width: 1.2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    placeStr,
                    style: GoogleFonts.notoSansTamil(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  'நாள் அதிபதி: ${rulingPlanets.dayLord.shortNameTa}',
                  style: GoogleFonts.notoSansTamil(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),

          // 6-Column Ruling Planets Table
          Table(
            border: TableBorder.all(
              color: Colors.black87,
              width: 1.2,
            ),
            columnWidths: const {
              0: FlexColumnWidth(1.4), // கிரகம் (Planet / Lagna)
              1: FlexColumnWidth(1.0), // ரா.அ (Sign Lord)
              2: FlexColumnWidth(1.0), // ந.அ (Star Lord)
              3: FlexColumnWidth(1.0), // உ.அ (Sub Lord)
              4: FlexColumnWidth(1.0), // உ.உ (Sub-Sub Lord)
              5: FlexColumnWidth(1.0), // உ.உ.உ (Sub-Sub-Sub Lord)
            },
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              // Header Row
              TableRow(
                children: [
                  _buildTableCell('கிரகம்', isHeader: true, isGrey: true),
                  _buildTableCell('ரா.அ', isHeader: true),
                  _buildTableCell('ந.அ', isHeader: true),
                  _buildTableCell('உ.அ', isHeader: true),
                  _buildTableCell('உ.உ', isHeader: true),
                  _buildTableCell('உ.உ.உ', isHeader: true),
                ],
              ),

              // Row 1: Lagna (லக்னம்) — 5 Ruling Planets
              TableRow(
                children: [
                  _buildTableCell('லக்னம்', isHeader: true, isGrey: true),
                  _buildTableCell(rulingPlanets.ascSignLord.shortNameTa),
                  _buildTableCell(rulingPlanets.ascStarLord.shortNameTa),
                  _buildTableCell(rulingPlanets.ascSubLord.shortNameTa),
                  _buildTableCell(rulingPlanets.ascSubSubLord.shortNameTa),
                  _buildTableCell(rulingPlanets.ascSubSubSubLord.shortNameTa),
                ],
              ),

              // Row 2: Moon (சந்திரன்) — 5 Ruling Planets
              TableRow(
                children: [
                  _buildTableCell('சந்திரன்', isHeader: true, isGrey: true),
                  _buildTableCell(rulingPlanets.moonSignLord.shortNameTa),
                  _buildTableCell(rulingPlanets.moonStarLord.shortNameTa),
                  _buildTableCell(rulingPlanets.moonSubLord.shortNameTa),
                  // Highlight 4th & 5th levels in blue as shown in reference image
                  _buildTableCell(
                    rulingPlanets.moonSubSubLord.shortNameTa,
                    textColor: const Color(0xFF0000CC),
                  ),
                  _buildTableCell(
                    rulingPlanets.moonSubSubSubLord.shortNameTa,
                    textColor: const Color(0xFF0000CC),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 8),
          // Sub-heading Legends
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _buildLegendTag('ரா.அ', 'ராசி அதிபதி (Sign Lord)'),
              _buildLegendTag('ந.அ', 'நட்சத்திர அதிபதி (Star Lord)'),
              _buildLegendTag('உ.அ', 'உப அதிபதி (Sub Lord)'),
              _buildLegendTag('உ.உ', 'உப உப அதிபதி (Sub-Sub Lord)'),
              _buildLegendTag('உ.உ.உ', 'உப உப உப அதிபதி (Sub-Sub-Sub Lord)'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTableCell(
    String text, {
    bool isHeader = false,
    bool isGrey = false,
    Color textColor = Colors.black,
  }) {
    return Container(
      height: 38,
      alignment: Alignment.center,
      color: isGrey ? const Color(0xFFBDBDBD) : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: GoogleFonts.notoSansTamil(
          fontSize: isHeader ? 14 : 15,
          fontWeight: FontWeight.bold,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildLegendTag(String code, String meaning) {
    return Text(
      '$code: $meaning',
      style: GoogleFonts.notoSansTamil(
        fontSize: 10.5,
        fontWeight: FontWeight.w600,
        color: Colors.black87,
      ),
    );
  }

  /// Complete Transit Ascendant & Transit Moon Details (8 attributes each)
  Widget _buildTransitDetailsSection() {
    final tAsc = rulingPlanets.transitAscendant!;
    final tMoon = rulingPlanets.transitMoon!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'கோச்சார லக்னம் & சந்திரன் முழு விவரங்கள் (Transit Ascendant & Moon Details):',
          style: GoogleFonts.notoSansTamil(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: AppColors.lightGold,
          ),
        ),
        const SizedBox(height: 10),
        _buildPointDetailsCard(
          title: 'கோச்சார லக்னம் (Transit Ascendant)',
          details: tAsc,
          accentColor: Colors.tealAccent,
        ),
        const SizedBox(height: 12),
        _buildPointDetailsCard(
          title: 'கோச்சார சந்திரன் (Transit Moon)',
          details: tMoon,
          accentColor: Colors.lightBlueAccent,
        ),
      ],
    );
  }

  Widget _buildPointDetailsCard({
    required String title,
    required KP2PointDetails details,
    required Color accentColor,
  }) {
    final rows = [
      ('ராசி (Rasi)', '${details.rasiNameTa} (${details.rasiNameEn}) — ${details.formattedDms}'),
      ('நட்சத்திரம் (Nakshatra)', details.nakshatraNameTa),
      ('பாதம் (Pada)', 'பாதம் ${details.pada}'),
      ('ராசி அதிபதி (Sign Lord)', '${details.signLord.nameTa} (${details.signLord.nameEn})'),
      ('நட்சத்திர அதிபதி (Star Lord)', '${details.starLord.nameTa} (${details.starLord.nameEn})'),
      ('உப அதிபதி (Sub Lord)', '${details.subLord.nameTa} (${details.subLord.nameEn})'),
      ('உப உப அதிபதி (Sub-Sub Lord)', '${details.subSubLord.nameTa} (${details.subSubLord.nameEn})'),
      ('உப உப உப அதிபதி (Sub-Sub-Sub Lord)', '${details.subSubSubLord.nameTa} (${details.subSubSubLord.nameEn})'),
    ];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.backgroundDeep,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withValues(alpha: 0.35), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.notoSansTamil(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: accentColor,
            ),
          ),
          const SizedBox(height: 8),
          ...rows.map(
            (r) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 3.5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(
                      r.$1,
                      style: GoogleFonts.notoSansTamil(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 6,
                    child: Text(
                      r.$2,
                      textAlign: TextAlign.right,
                      style: GoogleFonts.notoSansTamil(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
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

  /// Birth vs Transit Comparison Table (8 attributes)
  Widget _buildComparisonTable({
    required String title,
    required KP2PointDetails birth,
    required KP2PointDetails transit,
    required Color accentColor,
  }) {
    final rows = [
      ('ராசி (Rasi)', birth.rasiNameTa, transit.rasiNameTa),
      ('நட்சத்திரம் (Nakshatra)', birth.nakshatraNameTa, transit.nakshatraNameTa),
      ('பாதம் (Pada)', '${birth.pada}', '${transit.pada}'),
      ('ரா.அ (Sign Lord)', '${birth.signLord.nameTa} (${birth.signLord.shortNameTa})', '${transit.signLord.nameTa} (${transit.signLord.shortNameTa})'),
      ('ந.அ (Star Lord)', '${birth.starLord.nameTa} (${birth.starLord.shortNameTa})', '${transit.starLord.nameTa} (${transit.starLord.shortNameTa})'),
      ('உ.அ (Sub Lord)', '${birth.subLord.nameTa} (${birth.subLord.shortNameTa})', '${transit.subLord.nameTa} (${transit.subLord.shortNameTa})'),
      ('உ.உ (Sub-Sub Lord)', '${birth.subSubLord.nameTa} (${birth.subSubLord.shortNameTa})', '${transit.subSubLord.nameTa} (${transit.subSubLord.shortNameTa})'),
      ('உ.உ.உ (Sub-Sub-Sub Lord)', '${birth.subSubSubLord.nameTa} (${birth.subSubSubLord.shortNameTa})', '${transit.subSubSubLord.nameTa} (${transit.subSubSubLord.shortNameTa})'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.notoSansTamil(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: accentColor,
          ),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Table(
            border: TableBorder.all(
              color: Colors.white24,
              width: 0.8,
            ),
            columnWidths: const {
              0: FlexColumnWidth(1.3),
              1: FlexColumnWidth(1.1),
              2: FlexColumnWidth(1.1),
            },
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              TableRow(
                decoration: BoxDecoration(
                  color: AppColors.primaryGold.withValues(alpha: 0.2),
                ),
                children: [
                  _buildCmpCell('அம்சம் (Attribute)', isHeader: true),
                  _buildCmpCell('பிறப்பு (Birth)', isHeader: true),
                  _buildCmpCell('கோச்சாரம் (Transit)', isHeader: true),
                ],
              ),
              ...rows.map((r) {
                final bool isMatch = r.$2 == r.$3;
                return TableRow(
                  decoration: BoxDecoration(
                    color: isMatch
                        ? Colors.greenAccent.withValues(alpha: 0.08)
                        : AppColors.backgroundDeep,
                  ),
                  children: [
                    _buildCmpCell(r.$1, isLabel: true),
                    _buildCmpCell(r.$2, highlight: isMatch),
                    _buildCmpCell(r.$3, highlight: isMatch),
                  ],
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCmpCell(
    String text, {
    bool isHeader = false,
    bool isLabel = false,
    bool highlight = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
      child: Text(
        text,
        textAlign: isLabel ? TextAlign.left : TextAlign.center,
        style: GoogleFonts.notoSansTamil(
          fontSize: isHeader ? 11.5 : 11,
          fontWeight: isHeader || highlight ? FontWeight.bold : FontWeight.w500,
          color: isHeader
              ? AppColors.lightGold
              : (highlight
                  ? Colors.greenAccent
                  : (isLabel ? AppColors.textSecondary : Colors.white)),
        ),
      ),
    );
  }

  /// Detailed 10 Position List
  Widget _buildDetailedPositionsList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Day Lord
        _buildRulingRow(
          icon: Icons.calendar_month_rounded,
          title: 'கிழமை நாதன் (Day Lord)',
          planet: rulingPlanets.dayLord,
          color: Colors.amber,
        ),
        const SizedBox(height: 14),

        // 1. Transit Ascendant — Five Ruling Planets
        Text(
          'லக்ன ஆளும் கிரகங்கள் (Transit Ascendant - 5 Ruling Planets):',
          style: GoogleFonts.notoSansTamil(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: AppColors.lightGold,
          ),
        ),
        const SizedBox(height: 8),
        _buildRulingRow(
          icon: Icons.accessibility_new_rounded,
          title: '1. லக்னம் நின்ற ராசி நாதன் (Ascendant Sign Lord)',
          planet: rulingPlanets.ascSignLord,
          color: Colors.tealAccent,
        ),
        const SizedBox(height: 8),
        _buildRulingRow(
          icon: Icons.star_rounded,
          title: '2. லக்னம் நின்ற நட்சத்திர நாதன் (Ascendant Star Lord)',
          planet: rulingPlanets.ascStarLord,
          color: Colors.purpleAccent,
        ),
        const SizedBox(height: 8),
        _buildRulingRow(
          icon: Icons.filter_tilt_shift_rounded,
          title: '3. லக்னம் நின்ற உப நாதன் (Ascendant Sub Lord)',
          planet: rulingPlanets.ascSubLord,
          color: Colors.orangeAccent,
        ),
        const SizedBox(height: 8),
        _buildRulingRow(
          icon: Icons.lens_blur_rounded,
          title: '4. லக்னம் நின்ற உப-உப நாதன் (Ascendant Sub-Sub Lord)',
          planet: rulingPlanets.ascSubSubLord,
          color: Colors.deepOrangeAccent,
        ),
        const SizedBox(height: 8),
        _buildRulingRow(
          icon: Icons.grain_rounded,
          title: '5. லக்னம் நின்ற உப-உப-உப நாதன் (Ascendant Sub-Sub-Sub Lord)',
          planet: rulingPlanets.ascSubSubSubLord,
          color: Colors.amberAccent,
        ),

        const SizedBox(height: 14),

        // 2. Transit Moon — Five Ruling Planets
        Text(
          'சந்திர ஆளும் கிரகங்கள் (Transit Moon - 5 Ruling Planets):',
          style: GoogleFonts.notoSansTamil(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: AppColors.lightGold,
          ),
        ),
        const SizedBox(height: 8),
        _buildRulingRow(
          icon: Icons.nightlight_round,
          title: '1. சந்திரன் நின்ற ராசி நாதன் (Moon Sign Lord)',
          planet: rulingPlanets.moonSignLord,
          color: Colors.lightBlueAccent,
        ),
        const SizedBox(height: 8),
        _buildRulingRow(
          icon: Icons.star_border_rounded,
          title: '2. சந்திரன் நின்ற நட்சத்திர நாதன் (Moon Star Lord)',
          planet: rulingPlanets.moonStarLord,
          color: Colors.cyanAccent,
        ),
        const SizedBox(height: 8),
        _buildRulingRow(
          icon: Icons.subdirectory_arrow_right_rounded,
          title: '3. சந்திரன் நின்ற உப நாதன் (Moon Sub Lord)',
          planet: rulingPlanets.moonSubLord,
          color: AppColors.primaryGold,
        ),
        const SizedBox(height: 8),
        _buildRulingRow(
          icon: Icons.fiber_manual_record_rounded,
          title: '4. சந்திரன் நின்ற உப-உப நாதன் (Moon Sub-Sub Lord)',
          planet: rulingPlanets.moonSubSubLord,
          color: Colors.pinkAccent,
        ),
        const SizedBox(height: 8),
        _buildRulingRow(
          icon: Icons.blur_on_rounded,
          title: '5. சந்திரன் நின்ற உப-உப-உப நாதன் (Moon Sub-Sub-Sub Lord)',
          planet: rulingPlanets.moonSubSubSubLord,
          color: Colors.greenAccent,
        ),
      ],
    );
  }

  /// Deduplicated Unique Ruling Planets
  Widget _buildUniquePlanetsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'தனித்துவமான ஆளும் கிரகங்கள் (Unique Deduplicated Ruling Planets):',
          style: GoogleFonts.notoSansTamil(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: AppColors.lightGold,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: rulingPlanets.uniquePlanets.map((planet) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primaryGold.withValues(alpha: 0.25),
                    AppColors.purpleAccent.withValues(alpha: 0.3),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.primaryGold.withValues(alpha: 0.6),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryGold.withValues(alpha: 0.15),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AppColors.primaryGold,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      planet.symbol,
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    planet.nameTa,
                    style: GoogleFonts.notoSansTamil(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.lightGold,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '(${planet.nameEn})',
                    style: GoogleFonts.roboto(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildRulingRow({
    required IconData icon,
    required String title,
    required KP2Planet planet,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.backgroundLight.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white10, width: 1),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.notoSansTamil(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: color.withValues(alpha: 0.4), width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  planet.symbol,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  planet.nameTa,
                  style: GoogleFonts.notoSansTamil(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
