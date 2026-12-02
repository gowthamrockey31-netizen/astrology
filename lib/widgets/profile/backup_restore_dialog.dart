import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../services/encrypted_backup_service.dart';
import '../../services/profile_service.dart';

/// Minimal modal dialog for local encrypted Backup & Restore of the active user's
/// horoscope records.
class BackupRestoreDialog extends StatefulWidget {
  const BackupRestoreDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      builder: (_) => const BackupRestoreDialog(),
    );
  }

  @override
  State<BackupRestoreDialog> createState() => _BackupRestoreDialogState();
}

class _BackupRestoreDialogState extends State<BackupRestoreDialog> {
  final EncryptedBackupService _backupService = EncryptedBackupService();
  final TextEditingController _passphraseCtrl = TextEditingController();
  final TextEditingController _pasteBackupCtrl = TextEditingController();

  bool _busy = false;
  String? _statusMessage;
  bool _isError = false;
  List<File> _localFiles = [];

  @override
  void initState() {
    super.initState();
    _loadLocalFiles();
  }

  @override
  void dispose() {
    _passphraseCtrl.dispose();
    _pasteBackupCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadLocalFiles() async {
    final files = await _backupService.listLocalBackupFiles();
    if (mounted) {
      setState(() => _localFiles = files);
    }
  }

  Future<void> _handleExport() async {
    final pass = _passphraseCtrl.text.trim();
    if (pass.length < 4) {
      setState(() {
        _isError = true;
        _statusMessage = 'Enter a passphrase (at least 4 characters).';
      });
      return;
    }

    setState(() {
      _busy = true;
      _statusMessage = null;
    });

    final ownerId = ProfileService().currentOwnerUserId;
    final res = await _backupService.exportUserBackup(
      ownerUserId: ownerId,
      passphrase: pass,
    );

    await _loadLocalFiles();

    if (mounted) {
      setState(() {
        _busy = false;
        _isError = !res.isSuccess;
        _statusMessage = res.isSuccess
            ? '${res.message}${res.filePath != null ? '\nSaved: ${res.filePath}' : ''}'
            : res.message;
        if (res.isSuccess && res.encryptedContent != null) {
          _pasteBackupCtrl.text = res.encryptedContent!;
        }
      });
    }
  }

  Future<void> _handleRestoreFromContent(String encryptedContent) async {
    final pass = _passphraseCtrl.text.trim();
    if (pass.length < 4) {
      setState(() {
        _isError = true;
        _statusMessage = 'Enter the backup passphrase to restore.';
      });
      return;
    }

    setState(() {
      _busy = true;
      _statusMessage = null;
    });

    final ownerId = ProfileService().currentOwnerUserId;
    final preview = await _backupService.inspectBackup(
      encryptedContent: encryptedContent,
      passphrase: pass,
      targetOwnerUserId: ownerId,
    );

    if (!mounted) return;
    if (!preview.isValid) {
      setState(() {
        _busy = false;
        _isError = true;
        _statusMessage = preview.message;
      });
      return;
    }

    bool overwrite = false;
    if (preview.duplicateCount > 0) {
      final choice = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.backgroundMid,
          title: Text(
            'Confirm Restore',
            style: GoogleFonts.cinzel(
              color: AppColors.lightGold,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          content: Text(
            'Backup contains ${preview.totalInBackup} record(s):\n'
            '• ${preview.newRecordCount} new record(s)\n'
            '• ${preview.duplicateCount} matching existing record(s)\n\n'
            'Skip duplicates to protect existing data, or overwrite matching records?',
            style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('cancel'),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('skip'),
              child: const Text('Skip Duplicates'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGold,
                foregroundColor: AppColors.backgroundDeep,
              ),
              onPressed: () => Navigator.of(ctx).pop('overwrite'),
              child: const Text('Overwrite'),
            ),
          ],
        ),
      );

      if (choice == null || choice == 'cancel') {
        if (mounted) setState(() => _busy = false);
        return;
      }
      overwrite = choice == 'overwrite';
    }

    final result = await _backupService.restoreBackup(
      encryptedContent: encryptedContent,
      passphrase: pass,
      targetOwnerUserId: ownerId,
      overwriteExisting: overwrite,
    );

    if (mounted) {
      setState(() {
        _busy = false;
        _isError = !result.isSuccess;
        _statusMessage = result.message;
      });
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
        'Encrypted Backup & Restore',
        style: GoogleFonts.cinzel(
          color: AppColors.lightGold,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '100% Offline Encrypted Backup (.adcbak). No cloud or AWS upload.',
                style: GoogleFonts.outfit(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passphraseCtrl,
                obscureText: true,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Backup Passphrase (min 4 chars)',
                  labelStyle: const TextStyle(color: Colors.white60, fontSize: 12),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.borderGold),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.primaryGold),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGold,
                        foregroundColor: AppColors.backgroundDeep,
                      ),
                      onPressed: _busy ? null : _handleExport,
                      icon: const Icon(Icons.lock_outline_rounded, size: 16),
                      label: const Text('Export Backup'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (_pasteBackupCtrl.text.isNotEmpty)
                    IconButton(
                      tooltip: 'Copy encrypted backup',
                      icon: const Icon(Icons.copy_rounded, color: AppColors.lightGold),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: _pasteBackupCtrl.text));
                        setState(() {
                          _isError = false;
                          _statusMessage = 'Encrypted backup copied to clipboard.';
                        });
                      },
                    ),
                ],
              ),
              if (_localFiles.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Saved Local Backups (${_localFiles.length})',
                  style: GoogleFonts.outfit(
                    color: AppColors.lightGold,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 6),
                ..._localFiles.take(5).map((file) {
                  final name = file.uri.pathSegments.last;
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      name,
                      style: const TextStyle(color: Colors.white, fontSize: 11),
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: TextButton(
                      onPressed: _busy
                          ? null
                          : () async {
                              final content = await file.readAsString();
                              await _handleRestoreFromContent(content);
                            },
                      child: const Text('Restore'),
                    ),
                  );
                }),
              ],
              const SizedBox(height: 10),
              TextField(
                controller: _pasteBackupCtrl,
                maxLines: 3,
                style: const TextStyle(color: Colors.white70, fontSize: 11),
                decoration: InputDecoration(
                  labelText: 'Or paste encrypted backup data to restore',
                  labelStyle: const TextStyle(color: Colors.white60, fontSize: 12),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Colors.white24),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.primaryGold),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.lightGold,
                  side: const BorderSide(color: AppColors.borderGold),
                ),
                onPressed: _busy || _pasteBackupCtrl.text.trim().isEmpty
                    ? null
                    : () => _handleRestoreFromContent(_pasteBackupCtrl.text.trim()),
                icon: const Icon(Icons.restore_rounded, size: 16),
                label: const Text('Restore From Backup Text'),
              ),
              if (_statusMessage != null) ...[
                const SizedBox(height: 10),
                Text(
                  _statusMessage!,
                  style: TextStyle(
                    color: _isError ? Colors.redAccent : Colors.greenAccent,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
