import 'package:flutter/material.dart';
import 'kp_ruling_planets_model.dart';

class KPRulingPlanetsScreen extends StatelessWidget {
  final KPRulingPlanetsResult result;

  const KPRulingPlanetsScreen({
    super.key,
    required this.result,
  });

  static const Color backgroundColor = Color(0xFF100D24);
  static const Color cardColor = Color(0xFF211B3D);
  static const Color goldColor = Color(0xFFFFD36A);
  static const Color whiteColor = Colors.white;

  String _twoDigits(int value) =>
      value.toString().padLeft(2, '0');

  String _formatDate(DateTime date) {
    return '${_twoDigits(date.day)}/'
        '${_twoDigits(date.month)}/${date.year}';
  }

  String _formatTime(DateTime date) {
    return '${_twoDigits(date.hour)}:'
        '${_twoDigits(date.minute)}:'
        '${_twoDigits(date.second)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: const Color(0xFF211B3D),
        foregroundColor: goldColor,
        title: const Text(
          'AstroDashaCare - KP ஆளும் கிரகங்கள்',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _headerCard(),

            const SizedBox(height: 14),

            _positionCard(
              title: '1. கோச்சார லக்ன நிலை',
              subtitle: 'Transit Ascendant',
              info: result.transitLagna,
            ),

            const SizedBox(height: 12),

            _positionCard(
              title: '2. கோச்சார சந்திரன் நிலை',
              subtitle: 'Transit Moon',
              info: result.transitMoon,
            ),

            const SizedBox(height: 16),

            _comparisonCard(
              title: '3. கோச்சார சந்திரன் / பிறந்த நேர லக்னம்',
              firstLabel: 'கோச்சார சந்திரன்',
              first: result.transitMoon,
              secondLabel: 'பிறந்த நேர லக்னம்',
              second: result.birthLagna,
            ),

            const SizedBox(height: 12),

            _comparisonCard(
              title: '4. கோச்சார லக்னம் / பிறந்த நேர சந்திரன்',
              firstLabel: 'ஆளும் கிரக லக்னம்',
              first: result.transitLagna,
              secondLabel: 'பிறந்த நேர சந்திரன்',
              second: result.birthMoon,
            ),

            const SizedBox(height: 16),

            _rulingPlanetsCard(),

            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }

  Widget _headerCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF49336F),
            Color(0xFF241B45),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: goldColor,
          width: 1,
        ),
      ),
      child: Column(
        children: [
          const Text(
            'ஆளும் கிரக நிலைகள்',
            style: TextStyle(
              color: goldColor,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _headerRow('கணிப்பு தேதி', _formatDate(result.queryTime)),
          _headerRow('கணிப்பு நேரம்', _formatTime(result.queryTime)),
          _headerRow('கணிப்பு இடம்', result.place),
        ],
      ),
    );
  }

  Widget _headerRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
              ),
            ),
          ),
          const Text(
            ': ',
            style: TextStyle(color: goldColor),
          ),
          Expanded(
            flex: 6,
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _positionCard({
    required String title,
    required String subtitle,
    required KPLordInfo info,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: goldColor.withValues(alpha: 0.65),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: Color(0xFF392B5C),
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(12),
              ),
            ),
            child: Column(
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: goldColor,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: _detailTable(info),
          ),
        ],
      ),
    );
  }

  Widget _detailTable(KPLordInfo info) {
    final rows = <List<String>>[
      ['ராசி', info.rasi],
      ['ராசி அதிபதி', info.rasiLord],
      ['நட்சத்திரம்', info.star],
      ['நட்சத்திர பாதம்', '${info.pada}'],
      ['நட்சத்திர அதிபதி', info.starLord],
      ['உப நட்சத்திர அதிபதி', info.subLord],
      ['உப உப அதிபதி', info.subSubLord],
      ['உப உப உப அதிபதி', info.subSubSubLord],
      ['நிராயண தீர்க்கரேகை', info.longitude.toStringAsFixed(6)],
    ];

    return Table(
      border: TableBorder.all(
        color: goldColor.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(5),
      ),
      columnWidths: const {
        0: FlexColumnWidth(5),
        1: FlexColumnWidth(4),
      },
      children: rows.map((row) {
        return TableRow(
          children: [
            _tableCell(row[0], isLabel: true),
            _tableCell(row[1]),
          ],
        );
      }).toList(),
    );
  }

  Widget _tableCell(
    String value, {
    bool isLabel = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 10,
        horizontal: 7,
      ),
      child: Text(
        value,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: isLabel ? goldColor : whiteColor,
          fontSize: 12,
          fontWeight:
              isLabel ? FontWeight.w600 : FontWeight.bold,
        ),
      ),
    );
  }

  Widget _comparisonCard({
    required String title,
    required String firstLabel,
    required KPLordInfo first,
    required String secondLabel,
    required KPLordInfo second,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF9E83D1),
        ),
      ),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: goldColor,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _miniPosition(
                  firstLabel,
                  first,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _miniPosition(
                  secondLabel,
                  second,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniPosition(
    String title,
    KPLordInfo info,
  ) {
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: const Color(0xFF30264F),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: goldColor.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: goldColor,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Divider(color: Colors.white24),
          _miniRow('ராசி', info.rasi),
          _miniRow('ராசி அதிபதி', info.rasiLord),
          _miniRow('நட்சத்திரம்', info.star),
          _miniRow('பாதம்', '${info.pada}'),
          _miniRow('நட்சத்திர அதிபதி', info.starLord),
          _miniRow('உப அதிபதி', info.subLord),
          _miniRow('உப உப', info.subSubLord),
          _miniRow('உப உப உப', info.subSubSubLord),
        ],
      ),
    );
  }

  Widget _miniRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 10,
            ),
          ),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _rulingPlanetsCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF49336F),
            Color(0xFF211B3D),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: goldColor,
          width: 1.2,
        ),
      ),
      child: Column(
        children: [
          const Text(
            'இறுதி ஆளும் கிரகங்கள்',
            style: TextStyle(
              color: goldColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: result.combinedRulingPlanets
                .map(
                  (planet) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFD36A),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      planet,
                      style: const TextStyle(
                        color: Color(0xFF241B45),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}
