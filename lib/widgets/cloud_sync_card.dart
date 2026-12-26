import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../services/google_drive_sync_service.dart';
import '../state/app_state.dart';

/// Luxury Google Account Sign-In & Private Google Drive (`appDataFolder`) Cloud
/// Backup / Photo Sync card rendered inside Settings.
class CloudSyncCard extends StatefulWidget {
  const CloudSyncCard({super.key});

  @override
  State<CloudSyncCard> createState() => _CloudSyncCardState();
}

class _CloudSyncCardState extends State<CloudSyncCard> {
  bool _busy = false;
  bool _showWebClientField = false;
  late TextEditingController _webClientCtrl;

  @override
  void initState() {
    super.initState();
    _webClientCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _webClientCtrl.dispose();
    super.dispose();
  }

  String _formatLastSync(DateTime? dt, bool isArabic) {
    if (dt == null) {
      return isArabic ? 'لم تتم المزامنة بعد' : 'Not synced yet';
    }
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) {
      return isArabic ? 'الآن' : 'Just now';
    }
    if (diff.inMinutes < 60) {
      return isArabic
          ? 'منذ ${diff.inMinutes} دقيقة'
          : '${diff.inMinutes}m ago';
    }
    if (diff.inHours < 24) {
      return isArabic ? 'منذ ${diff.inHours} ساعة' : '${diff.inHours}h ago';
    }
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$m-$d';
  }

  Future<void> _runRestoreWithProgress(
    BuildContext context,
    AppState state,
    CloudBackupSummary summary, {
    required bool replaceLocal,
  }) async {
    final s = state.strings;
    int donePhotos = 0;
    int totalPhotos = summary.photoCount;
    StateSetter? dialogSetState;

    // Show clean non-dismissible progress modal while downloading photos
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dCtx) => StatefulBuilder(
        builder: (dCtx, setModal) {
          dialogSetState = setModal;
          final pct = totalPhotos > 0 ? donePhotos / totalPhotos : null;
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              s.t('Restoring from Google Drive...', 'جاري الاستعادة من Google Drive...'),
              style: Theme.of(dCtx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  totalPhotos > 0
                      ? s.t(
                          'Downloading personal photos ($donePhotos / $totalPhotos)...',
                          'جاري استعادة الصور الشخصية ($donePhotos / $totalPhotos)...',
                        )
                      : s.t(
                          'Restoring your perfumes & closet shelves...',
                          'جاري استعادة عطورك وأرفف دولابك...',
                        ),
                  style: Theme.of(dCtx).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(value: pct, minHeight: 7),
                ),
              ],
            ),
          );
        },
      ),
    );

    try {
      final count = await state.restoreFromCloudBackup(
        summary,
        replaceLocal: replaceLocal,
        onPhotoProgress: (done, total) {
          donePhotos = done;
          totalPhotos = total;
          dialogSetState?.call(() {});
        },
      );
      if (!replaceLocal) {
        await state.syncNowToCloud(silent: true);
      }
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              replaceLocal
                  ? s.t(
                      '✅ Restored $count perfume(s) + photos & shelves from Google Drive!',
                      '✅ تم استعادة $count عطر مع الصور والأرفف من Google Drive!',
                    )
                  : s.t(
                      '✅ Merged $count new perfume(s) from Google Drive!',
                      '✅ تم دمج $count عطر جديد من Google Drive!',
                    ),
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              s.t('Restore failed: $e', 'فشلت الاستعادة: $e'),
            ),
          ),
        );
      }
    }
  }

  Future<void> _showRestoreChoiceDialog(
    BuildContext context,
    AppState state,
    CloudBackupSummary summary,
  ) async {
    final s = state.strings;
    final hasLocal = state.perfumes.isNotEmpty;
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            const Text('☁️', style: TextStyle(fontSize: 24)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                s.t('Cloud Backup Found!', 'تم العثور على نسختك السحابية!'),
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.t(
                'Found your private Scentora backup on Google Drive:',
                'لقينا نسختك الخاصة المحفوظة على Google Drive:',
              ),
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(
                    '🧴 ${summary.perfumeCount} ${s.t("perfumes", "عطر")}',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                ),
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(
                    '🗄️ ${summary.shelfCount} ${s.t("shelves", "رف")}',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                ),
                if (summary.photoCount > 0)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      '📸 ${summary.photoCount} ${s.t("photos", "صورة")}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
              ],
            ),
            if (hasLocal) ...[
              const SizedBox(height: 10),
              Text(
                s.t(
                  'You also have ${state.perfumes.length} perfume(s) on this device. How would you like to sync?',
                  'عندك كمان ${state.perfumes.length} عطر على الجهاز ده — تحبي تعملي إيه؟',
                ),
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
            ],
          ],
        ),
        actions: [
          if (hasLocal) ...[
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'upload'),
              child: Text(s.t('Upload Local', 'رفع المحلي')),
            ),
            OutlinedButton(
              onPressed: () => Navigator.pop(ctx, 'merge'),
              child: Text(s.t('Merge Both', 'دمج الاثنين')),
            ),
          ] else
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'cancel'),
              child: Text(s.cancel),
            ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, 'restore'),
            icon: const Icon(Icons.cloud_download_outlined, size: 18),
            label: Text(s.t('Restore', 'استعادة الآن')),
          ),
        ],
      ),
    );

    if (!context.mounted || choice == null || choice == 'cancel') return;
    if (choice == 'restore') {
      await _runRestoreWithProgress(context, state, summary, replaceLocal: true);
    } else if (choice == 'merge') {
      await _runRestoreWithProgress(context, state, summary, replaceLocal: false);
    } else if (choice == 'upload') {
      await _handleManualSync(context, state);
    }
  }

  Future<void> _handleSignIn(BuildContext context, AppState state) async {
    final s = state.strings;
    setState(() => _busy = true);
    try {
      final (profile, summary) = await state.signInWithGoogle();
      if (!context.mounted) return;
      if (profile == null) return; // User dismissed account chooser

      if (summary != null && summary.perfumeCount > 0) {
        await _showRestoreChoiceDialog(context, state, summary);
      } else {
        // First time ever -> upload current wardrobe & photos immediately
        final stats = await state.syncNowToCloud(silent: false);
        if (context.mounted && stats != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(s.t(
                '✅ Signed in as ${profile.email} & backed up ${stats.perfumeCount} perfume(s) + ${stats.photosUploaded} photo(s)!',
                '✅ تم الدخول بـ ${profile.email} وحفظ ${stats.perfumeCount} عطر و${stats.photosUploaded} صورة على Google Drive!',
              )),
            ),
          );
        }
      }
    } catch (e) {
      if (!context.mounted) return;
      final msg = e.toString();
      if (msg.contains('WEB_CLIENT_ID_MISSING')) {
        setState(() => _showWebClientField = true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.t(
              'On Web, paste your Google Web OAuth Client ID below first (on Android APK it works natively!).',
              'في نسخة الويب، حط Web OAuth Client ID تحت الأول (أما على الموبايل APK بيشتغل أوتوماتيك بدونها!).',
            )),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              s.t(
                'Google Sign-In failed: ${msg.replaceFirst("Exception: ", "")}',
                'تعذر تسجيل الدخول بجوجل: ${msg.replaceFirst("Exception: ", "")}',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleManualSync(BuildContext context, AppState state) async {
    final s = state.strings;
    setState(() => _busy = true);
    try {
      final stats = await state.syncNowToCloud(silent: false);
      if (!context.mounted || stats == null) return;
      final totalPhotos = stats.photosUploaded + stats.photosReused;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            totalPhotos > 0
                ? s.t(
                    '☁️ Synced ${stats.perfumeCount} perfume(s) & $totalPhotos photo(s) to Google Drive!',
                    '☁️ تمت مزامنة ${stats.perfumeCount} عطر و$totalPhotos صورة على Google Drive!',
                  )
                : s.t(
                    '☁️ Synced ${stats.perfumeCount} perfume(s) & closet shelves to Google Drive!',
                    '☁️ تمت مزامنة ${stats.perfumeCount} عطر وأرفف الدولاب على Google Drive!',
                  ),
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.t(
            'Sync failed: ${e.toString().replaceFirst("Exception: ", "")}',
            'فشلت المزامنة: ${e.toString().replaceFirst("Exception: ", "")}',
          )),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleCheckAndRestore(
    BuildContext context,
    AppState state,
  ) async {
    final s = state.strings;
    setState(() => _busy = true);
    try {
      final summary = await state.checkCloudBackup();
      if (!context.mounted) return;
      if (summary == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.t(
              'No backup found yet on your Google Drive.',
              'مفيش نسخة احتياطية محفوظة لسه على Google Drive.',
            )),
          ),
        );
        return;
      }
      await _showRestoreChoiceDialog(context, state, summary);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.t(
            'Could not read cloud backup: $e',
            'تعذر قراءة النسخة السحابية: $e',
          )),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final s = state.strings;
    final theme = Theme.of(context);
    final user = state.cloudUser;
    final isSyncing = _busy || state.isCloudSyncing;

    if (_webClientCtrl.text.isEmpty && state.googleWebClientId.isNotEmpty) {
      _webClientCtrl.text = state.googleWebClientId;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.32),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (user != null)
                CircleAvatar(
                  radius: 19,
                  backgroundColor:
                      theme.colorScheme.primary.withValues(alpha: 0.2),
                  backgroundImage: (user.photoUrl != null &&
                          user.photoUrl!.isNotEmpty)
                      ? NetworkImage(user.photoUrl!)
                      : null,
                  child: (user.photoUrl == null || user.photoUrl!.isEmpty)
                      ? Text(
                          user.displayName.substring(0, 1).toUpperCase(),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.primary,
                          ),
                        )
                      : null,
                )
              else
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.colorScheme.outline),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'G',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF4285F4),
                    ),
                  ),
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user != null
                          ? user.displayName
                          : s.t(
                              'Google Account & Cloud Sync',
                              'حساب Google والمزامنة السحابية',
                            ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      user != null
                          ? '${user.email} • ${_formatLastSync(state.lastCloudSyncAt, state.isArabic)}'
                          : s.t(
                              'Auto-save perfumes, closet map & personal photos privately to your Google Drive.',
                              'احفظ عطورك وخريطة دولابك وصورك الشخصية تلقائياً في مجلد سري على Google Drive.',
                            ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          if (user == null) ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: isSyncing ? null : () => _handleSignIn(context, state),
                icon: isSyncing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.cloud_upload_outlined, size: 18),
                label: Text(
                  isSyncing
                      ? s.t('Connecting to Google...', 'جاري الاتصال بجوجل...')
                      : s.t(
                          'Continue with Google',
                          'تسجيل الدخول بحساب Google',
                        ),
                ),
              ),
            ),
            if (kIsWeb && GoogleDriveSyncService.defaultWebClientId.isEmpty) ...[
              const SizedBox(height: 6),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: const Size(0, 28),
                  ),
                  onPressed: () =>
                      setState(() => _showWebClientField = !_showWebClientField),
                  child: Text(
                    s.t(
                      _showWebClientField
                          ? 'Hide Web Client ID'
                          : 'Web Preview Setup (Optional)',
                      _showWebClientField
                          ? 'إخفاء إعداد الويب'
                          : 'إعداد الويب (اختياري)',
                    ),
                    style: const TextStyle(fontSize: 11.5),
                  ),
                ),
              ),
              if (_showWebClientField)
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _webClientCtrl,
                        decoration: const InputDecoration(
                          hintText: 'xxxx.apps.googleusercontent.com',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      onPressed: () async {
                        await state.setGoogleWebClientId(_webClientCtrl.text);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(s.save)),
                          );
                        }
                      },
                      child: Text(s.save),
                    ),
                  ],
                ),
            ],
          ] else ...[
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(
                s.t(
                  'Auto-Sync Changes & Photos',
                  'مزامنة تلقائية للبيانات والصور',
                ),
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              value: state.cloudAutoSyncEnabled,
              onChanged: state.setCloudAutoSyncEnabled,
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: isSyncing
                        ? null
                        : () => _handleManualSync(context, state),
                    icon: isSyncing
                        ? const SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.sync_rounded, size: 17),
                    label: Text(
                      isSyncing
                          ? s.t('Syncing...', 'جاري المزامنة...')
                          : s.t('Sync Now', 'مزامنة الآن'),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isSyncing
                        ? null
                        : () => _handleCheckAndRestore(context, state),
                    icon: const Icon(Icons.cloud_download_outlined, size: 17),
                    label: Text(s.t('Restore', 'استعادة')),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: isSyncing
                    ? null
                    : () async {
                        await state.signOutFromGoogle();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(s.t(
                                'Signed out from Google.',
                                'تم تسجيل الخروج من حساب Google.',
                              )),
                            ),
                          );
                        }
                      },
                child: Text(
                  s.t('Sign Out', 'تسجيل الخروج'),
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            ),
          ],

          if (state.cloudSyncError != null &&
              state.cloudSyncError!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              '⚠️ ${state.cloudSyncError}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
