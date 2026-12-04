import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../models/astrologer_directory_model.dart';
import '../../services/astrologer_directory_service.dart';
import '../../services/auth_service.dart';
import '../../utils/directory_media_helper.dart';
import '../../widgets/astrologer_directory_avatar.dart';
import '../../widgets/cosmic_background.dart';

/// Dedicated Admin screen for managing the Astrologer Directory
/// (Image, Astrologer Name, Place, Store Name, Phone Number, Active).
class AstrologerDirectoryAdminScreen extends StatefulWidget {
  const AstrologerDirectoryAdminScreen({super.key});

  @override
  State<AstrologerDirectoryAdminScreen> createState() =>
      _AstrologerDirectoryAdminScreenState();
}

class _AstrologerDirectoryAdminScreenState
    extends State<AstrologerDirectoryAdminScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<AstrologerDirectoryEntry> _entries = [];
  bool _isLoading = true;
  String? _errorMessage;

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
    if (!AuthService.isAdmin) {
      if (mounted) {
        setState(() {
          _entries = [];
          _isLoading = false;
          _errorMessage = 'Unauthorized: Admin access required.';
        });
      }
      return;
    }

    try {
      final list = await AstrologerDirectoryService.fetchAllAdminEntries(
        query: _searchCtrl.text,
      );
      if (mounted) {
        setState(() {
          _entries = list;
          _isLoading = false;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  Future<void> _openFormDialog({AstrologerDirectoryEntry? existing}) async {
    if (!AuthService.isAdmin) return;
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AstrologerDirectoryFormDialog(existing: existing),
    );
    if (saved == true) {
      await _loadEntries();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              existing == null
                  ? 'Astrologer profile saved.'
                  : 'Astrologer profile updated.',
              style: GoogleFonts.poppins(color: AppColors.lightGold),
            ),
            backgroundColor: AppColors.backgroundMid,
          ),
        );
      }
    }
  }

  Future<void> _confirmDelete(AstrologerDirectoryEntry entry) async {
    if (!AuthService.isAdmin) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.backgroundMid,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Colors.redAccent),
        ),
        title: Text(
          'Delete Astrologer Profile',
          style: GoogleFonts.cinzel(
            color: Colors.redAccent,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        content: Text(
          "Are you sure you want to delete '${entry.name}' (${entry.storeName})?",
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Cancel',
              style: GoogleFonts.poppins(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'Delete',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await AstrologerDirectoryService.deleteEntry(entry.id);
      await _loadEntries();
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
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (AuthService.isAdmin)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: ElevatedButton.icon(
                key: const Key('dir_add_record_btn'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGold,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => _openFormDialog(),
                icon: const Icon(Icons.add_rounded, color: AppColors.textDark, size: 18),
                label: Text(
                  'Add Record',
                  style: GoogleFonts.outfit(
                    color: AppColors.textDark,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: CosmicBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: !AuthService.isAdmin
                ? Center(
                    child: Text(
                      'Admin access required.',
                      style: GoogleFonts.poppins(color: Colors.redAccent, fontSize: 14),
                    ),
                  )
                : Column(
                    children: [
                      TextField(
                        key: const Key('dir_admin_search_field'),
                        controller: _searchCtrl,
                        onChanged: (_) => _loadEntries(),
                        style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Search by Astrologer Name, Place, Store...',
                          hintStyle: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 12),
                          prefixIcon: const Icon(Icons.search_rounded, color: AppColors.lightGold),
                          suffixIcon: _searchCtrl.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded, color: AppColors.textSecondary, size: 18),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    _loadEntries();
                                  },
                                )
                              : null,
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
                            : _errorMessage != null
                                ? Center(
                                    child: Text(
                                      _errorMessage!,
                                      style: GoogleFonts.poppins(color: Colors.redAccent, fontSize: 13),
                                    ),
                                  )
                                : _entries.isEmpty
                                    ? Center(
                                        child: Text(
                                          "No astrologer profiles yet. Tap '+ Add Record' to add one.",
                                          style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 13),
                                          textAlign: TextAlign.center,
                                        ),
                                      )
                                    : Container(
                                        width: double.infinity,
                                        decoration: BoxDecoration(
                                          color: AppColors.cardSurface,
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(color: AppColors.borderGold.withValues(alpha: 0.35)),
                                        ),
                                        child: SingleChildScrollView(
                                          child: SingleChildScrollView(
                                            scrollDirection: Axis.horizontal,
                                            child: DataTable(
                                              headingRowColor: WidgetStateProperty.all(
                                                AppColors.backgroundMid.withValues(alpha: 0.9),
                                              ),
                                              headingTextStyle: GoogleFonts.outfit(
                                                color: AppColors.lightGold,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                              ),
                                              dataTextStyle: GoogleFonts.poppins(
                                                color: Colors.white,
                                                fontSize: 12,
                                              ),
                                              columns: const [
                                                DataColumn(label: Text('Image')),
                                                DataColumn(label: Text('Astrologer Name')),
                                                DataColumn(label: Text('Place')),
                                                DataColumn(label: Text('Store Name')),
                                                DataColumn(label: Text('Phone Number')),
                                                DataColumn(label: Text('Active')),
                                                DataColumn(label: Text('Actions')),
                                              ],
                                              rows: _entries.map((entry) {
                                                return DataRow(
                                                  cells: [
                                                    DataCell(
                                                      AstrologerDirectoryAvatar(
                                                        imageUrl: entry.imageUrl ?? '',
                                                        radius: 16,
                                                      ),
                                                    ),
                                                    DataCell(Text(entry.name)),
                                                    DataCell(Text(entry.place)),
                                                    DataCell(Text(entry.storeName)),
                                                    DataCell(Text(entry.phoneNumber)),
                                                    DataCell(
                                                      Switch(
                                                        value: entry.isActive,
                                                        activeThumbColor: AppColors.primaryGold,
                                                        onChanged: (val) async {
                                                          await AstrologerDirectoryService.toggleActive(entry.id, val);
                                                          await _loadEntries();
                                                        },
                                                      ),
                                                    ),
                                                    DataCell(
                                                      Row(
                                                        mainAxisSize: MainAxisSize.min,
                                                        children: [
                                                          IconButton(
                                                            tooltip: 'Edit',
                                                            icon: const Icon(Icons.edit_outlined, color: AppColors.lightGold, size: 18),
                                                            onPressed: () => _openFormDialog(existing: entry),
                                                          ),
                                                          IconButton(
                                                            tooltip: 'Delete',
                                                            icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 18),
                                                            onPressed: () => _confirmDelete(entry),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                );
                                              }).toList(),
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
    );
  }
}

class _AstrologerDirectoryFormDialog extends StatefulWidget {
  final AstrologerDirectoryEntry? existing;

  const _AstrologerDirectoryFormDialog({this.existing});

  @override
  State<_AstrologerDirectoryFormDialog> createState() =>
      _AstrologerDirectoryFormDialogState();
}

class _AstrologerDirectoryFormDialogState
    extends State<_AstrologerDirectoryFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _placeCtrl;
  late final TextEditingController _storeCtrl;
  late final TextEditingController _phoneCtrl;
  String? _imageUrl;
  late bool _isActive;
  bool _isSaving = false;
  String? _errorText;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _placeCtrl = TextEditingController(text: widget.existing?.place ?? '');
    _storeCtrl = TextEditingController(text: widget.existing?.storeName ?? '');
    _phoneCtrl = TextEditingController(text: widget.existing?.phoneNumber ?? '');
    _imageUrl = widget.existing?.imageUrl;
    _isActive = widget.existing?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _placeCtrl.dispose();
    _storeCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await pickOptimizedProfileImage();
    if (picked != null && picked.trim().isNotEmpty && mounted) {
      setState(() {
        _imageUrl = picked;
      });
    }
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    try {
      if (_isEditing) {
        await AstrologerDirectoryService.updateEntry(
          id: widget.existing!.id,
          name: _nameCtrl.text,
          place: _placeCtrl.text,
          storeName: _storeCtrl.text,
          phoneNumber: _phoneCtrl.text,
          imageUrl: _imageUrl,
          isActive: _isActive,
        );
      } else {
        await AstrologerDirectoryService.addEntry(
          name: _nameCtrl.text,
          place: _placeCtrl.text,
          storeName: _storeCtrl.text,
          phoneNumber: _phoneCtrl.text,
          imageUrl: _imageUrl,
          isActive: _isActive,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorText = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.backgroundMid,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.borderGold),
      ),
      title: Text(
        _isEditing ? 'Edit Astrologer Profile' : 'Add Astrologer Profile',
        style: GoogleFonts.outfit(
          color: AppColors.lightGold,
          fontWeight: FontWeight.bold,
          fontSize: 17,
        ),
      ),
      content: SizedBox(
        width: 380,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_errorText != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.redAccent),
                    ),
                    child: Text(
                      _errorText!,
                      style: GoogleFonts.poppins(color: Colors.redAccent, fontSize: 12),
                    ),
                  ),
                Row(
                  children: [
                    AstrologerDirectoryAvatar(imageUrl: _imageUrl ?? '', radius: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.borderGold),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: _isSaving ? null : _pickImage,
                        icon: const Icon(Icons.photo_library_outlined, color: AppColors.lightGold, size: 18),
                        label: Text(
                          'Upload Profile Image',
                          style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('dir_form_name'),
                  controller: _nameCtrl,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'Astrologer Name',
                    labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Astrologer Name is required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('dir_form_place'),
                  controller: _placeCtrl,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'Place (City / Town)',
                    labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Place is required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('dir_form_store'),
                  controller: _storeCtrl,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'Store Name',
                    labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Store Name is required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('dir_form_phone'),
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'Phone Number',
                    labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Phone Number is required';
                    if (!AstrologerDirectoryService.isValidPhoneNumber(v)) {
                      return 'Enter a valid 10–15 digit phone number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: AppColors.primaryGold,
                  title: Text(
                    'Active in Public Directory',
                    style: GoogleFonts.poppins(color: Colors.white, fontSize: 12),
                  ),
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
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.white70)),
        ),
        ElevatedButton(
          key: const Key('dir_form_save_btn'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryGold,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          ),
          onPressed: _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textDark),
                )
              : Text(
                  'Save',
                  style: GoogleFonts.poppins(
                    color: AppColors.textDark,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
      ],
    );
  }
}
