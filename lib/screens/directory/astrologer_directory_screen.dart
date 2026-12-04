import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../models/astrologer_directory_model.dart';
import '../../services/astrologer_directory_service.dart';
import '../../utils/directory_media_helper.dart';
import '../../widgets/astrologer_directory_avatar.dart';
import '../../widgets/cosmic_background.dart';

/// Read-only Public Astrologer Directory screen for registered users.
class AstrologerDirectoryScreen extends StatefulWidget {
  const AstrologerDirectoryScreen({super.key});

  @override
  State<AstrologerDirectoryScreen> createState() =>
      _AstrologerDirectoryScreenState();
}

class _AstrologerDirectoryScreenState extends State<AstrologerDirectoryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<AstrologerDirectoryEntry> _entries = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadEntries() async {
    final list = await AstrologerDirectoryService.fetchPublicActiveEntries(
      query: _searchCtrl.text,
    );
    if (mounted) {
      setState(() {
        _entries = list;
        _isLoading = false;
      });
    }
  }

  Future<void> _dial(String phone) async {
    final ok = await launchPhoneDialer(phone);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open dialer for $phone'),
          backgroundColor: AppColors.backgroundMid,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.backgroundMid,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.lightGold, size: 18),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'ASTROLOGER DIRECTORY',
          style: GoogleFonts.cinzel(
            color: AppColors.lightGold,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
      ),
      body: CosmicBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                TextField(
                  key: const Key('dir_public_search_field'),
                  controller: _searchCtrl,
                  onChanged: (_) => _loadEntries(),
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Search by name, place, store, or phone...',
                    hintStyle: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 12),
                    prefixIcon: const Icon(Icons.search_rounded, color: AppColors.lightGold),
                    filled: true,
                    fillColor: AppColors.cardSurface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: AppColors.borderGold.withValues(alpha: 0.4)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: AppColors.borderGold.withValues(alpha: 0.4)),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator(color: AppColors.primaryGold))
                      : _entries.isEmpty
                          ? Center(
                              child: Text(
                                'No active astrologer profiles found.',
                                style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 13),
                              ),
                            )
                          : ListView.builder(
                              itemCount: _entries.length,
                              itemBuilder: (context, index) {
                                final entry = _entries[index];
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: AppColors.cardSurface,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: AppColors.borderGold.withValues(alpha: 0.35)),
                                  ),
                                  child: Row(
                                    children: [
                                      AstrologerDirectoryAvatar(
                                        imageUrl: entry.imageUrl ?? '',
                                        radius: 26,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              entry.name,
                                              style: GoogleFonts.outfit(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                              ),
                                            ),
                                            Text(
                                              entry.storeName,
                                              style: GoogleFonts.poppins(
                                                color: AppColors.textSecondary,
                                                fontSize: 12,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Row(
                                              children: [
                                                const Icon(Icons.location_on_outlined, color: AppColors.lightGold, size: 14),
                                                const SizedBox(width: 4),
                                                Expanded(
                                                  child: Text(
                                                    entry.place,
                                                    style: GoogleFonts.poppins(color: Colors.white70, fontSize: 12),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      InkWell(
                                        onTap: () => _dial(entry.phoneNumber),
                                        borderRadius: BorderRadius.circular(10),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(10),
                                            border: Border.all(color: AppColors.primaryGold),
                                            color: AppColors.primaryGold.withValues(alpha: 0.1),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.call_outlined, color: AppColors.lightGold, size: 15),
                                              const SizedBox(width: 5),
                                              Text(
                                                entry.phoneNumber,
                                                style: GoogleFonts.outfit(
                                                  color: AppColors.lightGold,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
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
      ),
    );
  }
}
