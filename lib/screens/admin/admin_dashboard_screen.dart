import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../utils/file_picker_helper.dart' as filePicker;
import '../../core/theme/app_colors.dart';
import '../../models/astrologer_model.dart';
import '../../models/astrology_details_model.dart';
import '../../services/firestore_service.dart';
import '../../widgets/cosmic_background.dart';
import '../../widgets/cosmic_drawer.dart';

class AdminDashboardScreen extends StatefulWidget {
  final Function(String route) onNavigate;

  const AdminDashboardScreen({
    super.key,
    required this.onNavigate,
  });

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  List<AstrologerModel> _astrologers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final list = await FirestoreService.fetchAstrologers();
    if (mounted) {
      setState(() {
        _astrologers = list;
        _isLoading = false;
      });
    }
  }

  void _confirmDeleteAstrologer(AstrologerModel ast) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.backgroundMid,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Colors.redAccent, width: 1),
        ),
        title: Text("Delete Astrologer", style: GoogleFonts.cinzel(color: Colors.redAccent, fontWeight: FontWeight.bold)),
        content: Text("Are you sure you want to delete '${ast.name}' from the system?", style: GoogleFonts.poppins(color: AppColors.textPrimary, fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text("Cancel", style: GoogleFonts.poppins(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text("Delete", style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirestoreService.deleteAstrologer(ast.id);
      _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("'${ast.name}' has been deleted.", style: GoogleFonts.poppins(color: AppColors.lightGold)),
            backgroundColor: AppColors.backgroundMid,
          ),
        );
      }
    }
  }

  void _pickImageFile(Function(String photoDataUrl) onPicked) {
    if (kIsWeb) {
      filePicker.pickImageFile(onPicked);
    }
  }

  void _showAddAstrologerDialog() => _showAstrologerFormDialog();

  void _showAstrologerFormDialog({AstrologerModel? astToEdit}) async {
    final isEditing = astToEdit != null;
    final AstrologerModel? savedAst = await showDialog<AstrologerModel>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AstrologerFormDialog(
        astToEdit: astToEdit,
        existingAstrologers: _astrologers,
        onPickImage: _pickImageFile,
      ),
    );

    if (savedAst != null) {
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isEditing
                  ? "Astrologer '${savedAst.name}' updated successfully!"
                  : "Astrologer '${savedAst.name}' added successfully!",
              style: GoogleFonts.poppins(color: AppColors.lightGold),
            ),
            backgroundColor: AppColors.backgroundMid,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _astrologers.where((a) => a.verificationStatus == 'pending').length;

    return Scaffold(
      key: _scaffoldKey,
      drawer: CosmicDrawer(
        onSelectRoute: (route) {
          Navigator.of(context).pop();
          widget.onNavigate(route);
        },
      ),
      appBar: AppBar(
        backgroundColor: AppColors.backgroundMid,
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded, color: AppColors.lightGold),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: Text('Admin Control Panel', style: GoogleFonts.cinzel(color: AppColors.lightGold, fontWeight: FontWeight.bold)),
      ),
      body: CosmicBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Revenue Summary Banner
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.purpleAccent, AppColors.backgroundMid],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.borderGold),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'TOTAL PLATFORM REVENUE',
                              style: GoogleFonts.outfit(fontSize: 10, color: AppColors.textSecondary, letterSpacing: 0.8),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('₹1,240,500', style: GoogleFonts.cinzel(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.lightGold)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'COMMISSION (20%)',
                            style: GoogleFonts.outfit(fontSize: 10, color: AppColors.textSecondary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('₹248,100', style: GoogleFonts.cinzel(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.greenAccent)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // CMS & Management Suite (Compact Tiles)
                Text('Admin Management Suite', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppColors.lightGold, fontSize: 13)),
                const SizedBox(height: 8),

                _buildCmsTile(
                  title: 'Manage Dynamic T&C',
                  subtitle: 'Firestore Terms CRUD',
                  icon: Icons.gavel_rounded,
                  onTap: () => widget.onNavigate('/admin_terms'),
                ),
                _buildCmsTile(
                  title: 'AstroDashaCare Magazine CMS',
                  subtitle: 'Articles, Images & Videos',
                  icon: Icons.menu_book_rounded,
                  onTap: () => widget.onNavigate('/admin_magazine'),
                ),
                _buildCmsTile(
                  title: 'Live Panchangam CMS',
                  subtitle: 'Add, Edit & Delete Daily Tithi, Rahu Kalam',
                  icon: Icons.calendar_month_rounded,
                  onTap: () => widget.onNavigate('/admin_panchang'),
                ),
                _buildCmsTile(
                  title: 'சுப முகூர்த்த நேரம் CMS',
                  subtitle: 'Add, Edit, Delete & Reorder Suba Muhurtham Table Rows',
                  icon: Icons.event_available_rounded,
                  onTap: () => widget.onNavigate('/admin_suba_muhurtham'),
                ),
                _buildCmsTile(
                  title: 'Daily Planet Chart CMS',
                  subtitle: 'Add, Edit & Delete Rasi, Degrees & Retrograde',
                  icon: Icons.public_rounded,
                  onTap: () => widget.onNavigate('/admin_planet_positions'),
                ),
                _buildCmsTile(
                  title: 'Daily Horoscope Predictions',
                  subtitle: 'Daily Transits & Predictions',
                  icon: Icons.brightness_7_rounded,
                  onTap: () => widget.onNavigate('/horoscope'),
                ),
                _buildCmsTile(
                  title: 'உலகியல் ஜோதிடம் (Mundane Astrology)',
                  subtitle: 'Global Transits, Mundane Aspects & National Predictions',
                  icon: Icons.public_rounded,
                  onTap: () => widget.onNavigate('/mundane_astrology'),
                ),
                _buildCmsTile(
                  title: 'ஜாமக்கோள் பிரசன்னம் (Jamakkol Prasannam)',
                  subtitle: 'உதயம், ஆருடம், கவிப்பு, ஜாம கிரகங்கள் & சக்கரம்',
                  icon: Icons.explore_rounded,
                  onTap: () => widget.onNavigate('/jamakkol_prasannam'),
                ),
                _buildCmsTile(
                  title: 'Astrology Details Management Table',
                  subtitle: 'Add, Edit, Search & Delete Astrologer, Place, Store & Phone',
                  icon: Icons.contact_phone_rounded,
                  onTap: () => widget.onNavigate('/admin_astrologer_directory'),
                ),

                const SizedBox(height: 24),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Astrologers List (${_astrologers.length})', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppColors.lightGold, fontSize: 16)),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGold,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _showAddAstrologerDialog,
                      icon: const Icon(Icons.add_rounded, color: AppColors.textDark, size: 18),
                      label: Text(
                        "Add Astrologer",
                        style: GoogleFonts.outfit(color: AppColors.textDark, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                _isLoading
                    ? const Center(child: CircularProgressIndicator(color: AppColors.primaryGold))
                    : _astrologers.isEmpty
                        ? Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: AppColors.cardSurface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.borderGold.withOpacity(0.3)),
                            ),
                            child: Column(
                              children: [
                                const Icon(Icons.psychology_outlined, color: AppColors.lightGold, size: 42),
                                const SizedBox(height: 8),
                                Text("No Astrologers Listed", style: GoogleFonts.cinzel(color: AppColors.lightGold, fontWeight: FontWeight.bold, fontSize: 15)),
                                const SizedBox(height: 4),
                                Text("Click '+ Add Astrologer' above to create new astrologers.", style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 12), textAlign: TextAlign.center),
                              ],
                            ),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _astrologers.length,
                            itemBuilder: (context, index) {
                              final ast = _astrologers[index];
                              final isPending = ast.verificationStatus == 'pending';
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.cardSurface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: isPending ? Colors.orangeAccent : Colors.white12),
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 20,
                                      backgroundColor: AppColors.backgroundMid,
                                      backgroundImage: AstrologerModel.imageProviderFor(ast.photoUrl),
                                      onBackgroundImageError: AstrologerModel.imageProviderFor(ast.photoUrl) != null ? (_, _) {} : null,
                                      child: AstrologerModel.imageProviderFor(ast.photoUrl) == null
                                          ? const Icon(Icons.person_rounded, color: AppColors.lightGold, size: 20)
                                          : null,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(ast.name, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white), maxLines: 1, overflow: TextOverflow.ellipsis),
                                          Text('${ast.specializations.join(", ")} • ₹${ast.consultationFee}/min', style: GoogleFonts.outfit(fontSize: 11, color: AppColors.textSecondary), maxLines: 1, overflow: TextOverflow.ellipsis),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined, color: AppColors.lightGold, size: 20),
                                      onPressed: () => _showAstrologerFormDialog(astToEdit: ast),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                                      onPressed: () => _confirmDeleteAstrologer(ast),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCmsTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderGold.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primaryGold.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.lightGold, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.outfit(fontSize: 10, color: AppColors.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.lightGold, size: 18),
          ],
        ),
      ),
    );
  }
}

class _AstrologerFormDialog extends StatefulWidget {
  final AstrologerModel? astToEdit;
  final List<AstrologerModel> existingAstrologers;
  final void Function(void Function(String photoDataUrl) onPicked) onPickImage;

  const _AstrologerFormDialog({
    required this.astToEdit,
    required this.existingAstrologers,
    required this.onPickImage,
  });

  @override
  State<_AstrologerFormDialog> createState() => _AstrologerFormDialogState();
}

class _AstrologerFormDialogState extends State<_AstrologerFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _storeCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _passwordCtrl;
  late final TextEditingController _specCtrl;
  late final TextEditingController _langCtrl;
  late final TextEditingController _expCtrl;
  late final TextEditingController _feeCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _phoneCtrl;

  late String _selectedPhotoUrl;
  late bool _isActive;
  bool _isSaving = false;
  String? _errorBanner;

  static const List<String> _presetAvatars = [
    'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=300&q=80',
    'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?auto=format&fit=crop&w=300&q=80',
    'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=300&q=80',
    'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?auto=format&fit=crop&w=300&q=80',
    'https://images.unsplash.com/photo-1544005313-94ddf0286df2?auto=format&fit=crop&w=300&q=80',
    'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?auto=format&fit=crop&w=300&q=80',
  ];

  bool get _isEditing => widget.astToEdit != null;

  @override
  void initState() {
    super.initState();
    final ast = widget.astToEdit;
    _nameCtrl = TextEditingController(text: ast?.name ?? '');
    _storeCtrl = TextEditingController(text: ast?.storeName ?? '');
    _emailCtrl = TextEditingController(text: ast?.email ?? '');
    _passwordCtrl = TextEditingController(text: ast?.password ?? 'password123');
    _specCtrl = TextEditingController(text: ast != null ? ast.specializations.join(', ') : 'Vedic Astrology, Nadi');
    _langCtrl = TextEditingController(text: ast != null ? ast.languages.join(', ') : 'Tamil, English');
    _expCtrl = TextEditingController(text: ast != null ? '${ast.experienceYears}' : '10');
    _feeCtrl = TextEditingController(text: ast != null ? '${ast.consultationFee}' : '30.0');
    _cityCtrl = TextEditingController(text: ast?.city ?? 'Chennai');
    _phoneCtrl = TextEditingController(text: ast?.mobile ?? '+919876543211');
    _selectedPhotoUrl = ast?.photoUrl ?? _presetAvatars.first;
    _isActive = ast?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _storeCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _specCtrl.dispose();
    _langCtrl.dispose();
    _expCtrl.dispose();
    _feeCtrl.dispose();
    _cityCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final emailInput = _emailCtrl.text.trim().toLowerCase();
    final isDuplicate = widget.existingAstrologers.any(
      (a) => a.email.trim().toLowerCase() == emailInput && (!_isEditing || a.id != widget.astToEdit!.id),
    );
    if (isDuplicate) {
      setState(() {
        _errorBanner = "Email '$emailInput' is already assigned to another astrologer.";
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorBanner = null;
    });

    try {
      final ast = widget.astToEdit;
      final specs = _specCtrl.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
      final langs = _langCtrl.text.split(',').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();

      final updatedAst = AstrologerModel(
        id: _isEditing ? ast!.id : 'ast_${DateTime.now().millisecondsSinceEpoch}',
        name: _nameCtrl.text.trim(),
        photoUrl: _selectedPhotoUrl,
        mobile: _phoneCtrl.text.trim(),
        email: emailInput,
        password: _passwordCtrl.text.trim().isNotEmpty ? _passwordCtrl.text.trim() : 'password123',
        gender: _isEditing ? ast!.gender : 'Male',
        city: _cityCtrl.text.trim(),
        state: _isEditing && ast!.state.isNotEmpty ? ast.state : 'Tamil Nadu',
        experienceYears: int.tryParse(_expCtrl.text.trim()) ?? 10,
        qualification: _isEditing ? ast!.qualification : 'Certified Vedic Astrologer',
        specializations: specs.isNotEmpty ? specs : ['Vedic Astrology'],
        languages: langs.isNotEmpty ? langs : ['Tamil', 'English'],
        consultationFee: double.tryParse(_feeCtrl.text.trim()) ?? 30.0,
        rating: _isEditing ? ast!.rating : 5.0,
        totalReviews: _isEditing ? ast!.totalReviews : 1,
        status: _isEditing ? ast!.status : 'online',
        estimatedWaitMinutes: 0,
        verificationStatus: 'approved',
        storeName: _storeCtrl.text.trim(),
        isActive: _isActive,
      );

      final ok = _isEditing
          ? await FirestoreService.editAstrologer(updatedAst)
          : await FirestoreService.addAstrologer(updatedAst);

      if (!ok) {
        if (mounted) {
          setState(() {
            _isSaving = false;
            _errorBanner = 'Failed to save astrologer profile. Please try again.';
          });
        }
        return;
      }

      if (mounted) {
        Navigator.of(context).pop(updatedAst);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorBanner = e.toString().replaceFirst('Bad state: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final avatarProvider = AstrologerModel.imageProviderFor(_selectedPhotoUrl);

    return AlertDialog(
      backgroundColor: AppColors.backgroundMid,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      titlePadding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.borderGold, width: 1.5),
      ),
      title: Row(
        children: [
          Icon(
            _isEditing ? Icons.edit_note_rounded : Icons.person_add_alt_1_rounded,
            color: AppColors.lightGold,
            size: 26,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _isEditing ? 'Edit Astrologer Details' : 'Add New Astrologer',
              style: GoogleFonts.cinzel(color: AppColors.lightGold, fontWeight: FontWeight.bold, fontSize: 15),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_errorBanner != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.redAccent),
                    ),
                    child: Text(
                      _errorBanner!,
                      style: GoogleFonts.poppins(color: Colors.redAccent, fontSize: 12),
                    ),
                  ),
                ],
                Text('Astrologer Photo', style: GoogleFonts.outfit(color: AppColors.lightGold, fontWeight: FontWeight.bold, fontSize: 12)),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: _isSaving
                      ? null
                      : () {
                          widget.onPickImage((dataUrl) {
                            if (mounted) {
                              setState(() {
                                _selectedPhotoUrl = dataUrl;
                              });
                            }
                          });
                        },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.primaryGold, width: 1.2),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: AppColors.backgroundMid,
                          backgroundImage: avatarProvider,
                          onBackgroundImageError: avatarProvider != null ? (_, _) {} : null,
                          child: avatarProvider == null
                              ? const Icon(Icons.person_rounded, color: AppColors.lightGold, size: 24)
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.cloud_upload_rounded, color: AppColors.lightGold, size: 16),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Drag & Drop / Upload Photo',
                                    style: GoogleFonts.outfit(color: AppColors.lightGold, fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                ],
                              ),
                              Text(
                                'Click to pick photo file from device',
                                style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios_rounded, color: AppColors.textSecondary, size: 14),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text('Or Select Preset Avatar:', style: GoogleFonts.outfit(color: AppColors.textSecondary, fontSize: 11)),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _presetAvatars.map((url) {
                      final isSel = _selectedPhotoUrl == url;
                      return GestureDetector(
                        onTap: _isSaving
                            ? null
                            : () {
                                setState(() {
                                  _selectedPhotoUrl = url;
                                });
                              },
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSel ? AppColors.lightGold : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 16,
                            backgroundColor: AppColors.backgroundMid,
                            backgroundImage: NetworkImage(url),
                            onBackgroundImageError: (_, _) {},
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('astrologer_form_name'),
                  controller: _nameCtrl,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(labelText: 'Astrologer Full Name *', labelStyle: TextStyle(color: AppColors.lightGold)),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Astrologer Name is required' : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  key: const Key('astrologer_form_store'),
                  controller: _storeCtrl,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(labelText: 'Store Name', labelStyle: TextStyle(color: AppColors.lightGold)),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  key: const Key('astrologer_form_email'),
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(
                    labelText: 'Unique Email Address *',
                    labelStyle: TextStyle(color: AppColors.lightGold),
                    hintText: 'astrologer@astrodashacare.com',
                    hintStyle: TextStyle(color: AppColors.textSecondary),
                  ),
                  validator: (v) {
                    final email = v?.trim() ?? '';
                    if (email.isEmpty || !email.contains('@')) {
                      return 'Please enter a valid unique email address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: true,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(
                    labelText: 'Login Password',
                    labelStyle: TextStyle(color: AppColors.lightGold),
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _specCtrl,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(labelText: 'Specializations (comma separated)', labelStyle: TextStyle(color: AppColors.lightGold)),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _langCtrl,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(labelText: 'Languages (comma separated)', labelStyle: TextStyle(color: AppColors.lightGold)),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _expCtrl,
                        keyboardType: TextInputType.number,
                        style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                        decoration: const InputDecoration(labelText: 'Exp (Years)', labelStyle: TextStyle(color: AppColors.lightGold)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _feeCtrl,
                        keyboardType: TextInputType.number,
                        style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                        decoration: const InputDecoration(labelText: 'Fee (₹/min)', labelStyle: TextStyle(color: AppColors.lightGold)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextFormField(
                  key: const Key('astrologer_form_place'),
                  controller: _cityCtrl,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(labelText: 'Place / City *', labelStyle: TextStyle(color: AppColors.lightGold)),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Place is required' : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  key: const Key('astrologer_form_phone'),
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(labelText: 'Mobile Number *', labelStyle: TextStyle(color: AppColors.lightGold)),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Mobile Number is required';
                    if (!AstrologyDetailsEntry.isValidPhoneNumber(v)) {
                      return 'Enter a valid 10–15 digit phone number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: AppColors.primaryGold,
                  title: Text('Active Profile (Visible to Users)', style: GoogleFonts.poppins(color: Colors.white, fontSize: 12)),
                  value: _isActive,
                  onChanged: _isSaving ? null : (val) => setState(() => _isActive = val),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(null),
          child: Text('Cancel', style: GoogleFonts.poppins(color: AppColors.textSecondary)),
        ),
        ElevatedButton(
          key: const Key('astrologer_form_save_btn'),
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryGold),
          onPressed: _isSaving ? null : _handleSave,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textDark),
                )
              : Text(
                  _isEditing ? 'Save Changes' : 'Add Astrologer',
                  style: GoogleFonts.poppins(color: AppColors.textDark, fontWeight: FontWeight.bold),
                ),
        ),
      ],
    );
  }
}
