import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../models/astrology_details_model.dart';
import '../../services/astrology_details_service.dart';
import '../../services/auth_service.dart';

/// Dedicated Astrology Details Management Table rendered exclusively
/// inside the Admin Control Panel.
class AstrologyDetailsTableSection extends StatefulWidget {
  const AstrologyDetailsTableSection({super.key});

  @override
  State<AstrologyDetailsTableSection> createState() =>
      _AstrologyDetailsTableSectionState();
}

class _AstrologyDetailsTableSectionState
    extends State<AstrologyDetailsTableSection> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<AstrologyDetailsEntry> _entries = [];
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
          _errorMessage = 'Unauthorized: Admin access is required.';
        });
      }
      return;
    }

    try {
      final list = await AstrologyDetailsService.fetchEntries(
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

  Future<void> _showEntryFormDialog({AstrologyDetailsEntry? existing}) async {
    if (!AuthService.isAdmin) return;
    final isEditing = existing != null;

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (_) => _AstrologyDetailFormDialog(existing: existing),
    );

    if (saved == true) {
      await _loadEntries();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isEditing
                  ? 'Astrology detail updated.'
                  : 'Astrology detail added.',
              style: GoogleFonts.poppins(color: AppColors.lightGold),
            ),
            backgroundColor: AppColors.backgroundMid,
          ),
        );
      }
    }
  }

  Future<void> _confirmDelete(AstrologyDetailsEntry entry) async {
    if (!AuthService.isAdmin) return;

    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.backgroundMid,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Colors.redAccent, width: 1),
        ),
        title: Text(
          'Delete Astrology Detail',
          style: GoogleFonts.cinzel(
            color: Colors.redAccent,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          "Are you sure you want to delete '${entry.astrologerName}' (${entry.storeName})?",
          style: GoogleFonts.poppins(
            color: AppColors.textPrimary,
            fontSize: 13,
          ),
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
      try {
        await AstrologyDetailsService.deleteEntry(entry.id);
        await _loadEntries();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "'${entry.astrologerName}' deleted.",
                style: GoogleFonts.poppins(color: AppColors.lightGold),
              ),
              backgroundColor: AppColors.backgroundMid,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                e.toString(),
                style: GoogleFonts.poppins(color: Colors.white),
              ),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!AuthService.isAdmin) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.redAccent.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            const Icon(Icons.lock_outline_rounded, color: Colors.redAccent),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Admin access required to manage Astrology Details.',
                style: GoogleFonts.poppins(
                  color: Colors.redAccent,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Astrology Details Management Table (${_entries.length})',
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.bold,
                  color: AppColors.lightGold,
                  fontSize: 16,
                ),
              ),
            ),
            ElevatedButton.icon(
              key: const Key('add_astrology_detail_btn'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGold,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => _showEntryFormDialog(),
              icon: const Icon(
                Icons.add_rounded,
                color: AppColors.textDark,
                size: 18,
              ),
              label: Text(
                'Add Record',
                style: GoogleFonts.outfit(
                  color: AppColors.textDark,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          key: const Key('astrology_details_search_field'),
          controller: _searchCtrl,
          onChanged: (_) => _loadEntries(),
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
          decoration: InputDecoration(
            hintText: 'Search by name, place, store name, or phone number...',
            hintStyle: GoogleFonts.poppins(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppColors.lightGold,
              size: 20,
            ),
            suffixIcon: _searchCtrl.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(
                      Icons.clear_rounded,
                      color: AppColors.textSecondary,
                      size: 18,
                    ),
                    onPressed: () {
                      _searchCtrl.clear();
                      _loadEntries();
                    },
                  )
                : null,
            filled: true,
            fillColor: AppColors.cardSurface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppColors.borderGold.withValues(alpha: 0.35),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppColors.borderGold.withValues(alpha: 0.35),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(color: AppColors.primaryGold),
            ),
          )
        else if (_errorMessage != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.redAccent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.redAccent),
            ),
            child: Text(
              _errorMessage!,
              style: GoogleFonts.poppins(color: Colors.redAccent, fontSize: 12),
            ),
          )
        else if (_entries.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.cardSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.borderGold.withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.table_rows_outlined,
                  color: AppColors.lightGold,
                  size: 36,
                ),
                const SizedBox(height: 8),
                Text(
                  _searchCtrl.text.trim().isEmpty
                      ? 'No Astrology Details Recorded'
                      : 'No Matching Records Found',
                  style: GoogleFonts.cinzel(
                    color: AppColors.lightGold,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _searchCtrl.text.trim().isEmpty
                      ? "Click '+ Add Record' above to add astrologer store details."
                      : 'Try a different name, place, store name, or phone number.',
                  style: GoogleFonts.poppins(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.cardSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.borderGold.withValues(alpha: 0.35),
              ),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(
                  AppColors.backgroundMid.withValues(alpha: 0.85),
                ),
                dataTextStyle: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 12,
                ),
                headingTextStyle: GoogleFonts.outfit(
                  color: AppColors.lightGold,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
                columns: const [
                  DataColumn(label: Text('Astrologer Name')),
                  DataColumn(label: Text('Place')),
                  DataColumn(label: Text('Store Name')),
                  DataColumn(label: Text('Phone Number')),
                  DataColumn(label: Text('Actions')),
                ],
                rows: _entries.map((entry) {
                  return DataRow(
                    cells: [
                      DataCell(Text(entry.astrologerName)),
                      DataCell(Text(entry.place)),
                      DataCell(Text(entry.storeName)),
                      DataCell(Text(entry.phoneNumber)),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Edit',
                              icon: const Icon(
                                Icons.edit_outlined,
                                color: AppColors.lightGold,
                                size: 18,
                              ),
                              onPressed: () =>
                                  _showEntryFormDialog(existing: entry),
                            ),
                            IconButton(
                              tooltip: 'Delete',
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: Colors.redAccent,
                                size: 18,
                              ),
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
      ],
    );
  }
}

class _AstrologyDetailFormDialog extends StatefulWidget {
  final AstrologyDetailsEntry? existing;

  const _AstrologyDetailFormDialog({this.existing});

  @override
  State<_AstrologyDetailFormDialog> createState() =>
      _AstrologyDetailFormDialogState();
}

class _AstrologyDetailFormDialogState
    extends State<_AstrologyDetailFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _placeCtrl;
  late final TextEditingController _storeCtrl;
  late final TextEditingController _phoneCtrl;
  String? _modalError;
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _nameCtrl =
        TextEditingController(text: widget.existing?.astrologerName ?? '');
    _placeCtrl = TextEditingController(text: widget.existing?.place ?? '');
    _storeCtrl = TextEditingController(text: widget.existing?.storeName ?? '');
    _phoneCtrl =
        TextEditingController(text: widget.existing?.phoneNumber ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _placeCtrl.dispose();
    _storeCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isSaving = true;
      _modalError = null;
    });
    try {
      if (_isEditing) {
        await AstrologyDetailsService.updateEntry(
          id: widget.existing!.id,
          astrologerName: _nameCtrl.text,
          place: _placeCtrl.text,
          storeName: _storeCtrl.text,
          phoneNumber: _phoneCtrl.text,
        );
      } else {
        await AstrologyDetailsService.addEntry(
          astrologerName: _nameCtrl.text,
          place: _placeCtrl.text,
          storeName: _storeCtrl.text,
          phoneNumber: _phoneCtrl.text,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _modalError = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.backgroundMid,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.borderGold),
      ),
      title: Text(
        _isEditing ? 'Edit Astrology Detail' : 'Add Astrology Detail',
        style: GoogleFonts.cinzel(
          color: AppColors.lightGold,
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_modalError != null) ...[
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
                      _modalError!,
                      style: GoogleFonts.poppins(
                        color: Colors.redAccent,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
                TextFormField(
                  controller: _nameCtrl,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(
                    labelText: 'Astrologer Name *',
                    labelStyle: TextStyle(color: AppColors.lightGold),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Astrologer Name is required'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _placeCtrl,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(
                    labelText: 'Place *',
                    labelStyle: TextStyle(color: AppColors.lightGold),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Place is required'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _storeCtrl,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(
                    labelText: 'Store Name *',
                    labelStyle: TextStyle(color: AppColors.lightGold),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Store Name is required'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(
                    labelText: 'Phone Number *',
                    hintText: '+91 9876543210',
                    hintStyle: TextStyle(color: AppColors.textSecondary),
                    labelStyle: TextStyle(color: AppColors.lightGold),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Phone Number is required';
                    }
                    if (!AstrologyDetailsEntry.isValidPhoneNumber(v)) {
                      return 'Enter a valid 10–15 digit phone number';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: Text(
            'Cancel',
            style: GoogleFonts.poppins(color: AppColors.textSecondary),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryGold,
          ),
          onPressed: _isSaving ? null : _submit,
          child: Text(
            _isEditing ? 'Update' : 'Save',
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
