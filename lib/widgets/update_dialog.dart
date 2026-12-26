import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/update_service.dart';
import '../state/app_state.dart';

/// Opens a luxury Scentora dialog presenting the latest GitHub Release details,
/// streaming the signed `Scentora.apk` download with live progress on Android,
/// and triggering Android's native in-place package installer.
Future<void> showUpdateDialog(
  BuildContext context,
  AppUpdateInfo update,
) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _UpdateDialog(update: update),
  );
}

class _UpdateDialog extends StatefulWidget {
  final AppUpdateInfo update;

  const _UpdateDialog({required this.update});

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  bool _downloading = false;
  bool _launchedInstaller = false;
  double _progress = 0.0;
  String? _error;

  Future<void> _startUpdate() async {
    final update = widget.update;

    // On Web (or if release has no APK attachment), open the download/release URL
    if (kIsWeb || update.apkDownloadUrl == null || update.apkDownloadUrl!.isEmpty) {
      final uri = Uri.parse(update.apkDownloadUrl ?? update.htmlReleaseUrl);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }

    setState(() {
      _downloading = true;
      _launchedInstaller = false;
      _progress = 0.0;
      _error = null;
    });

    try {
      final ok = await UpdateService.downloadAndInstall(
        update,
        onProgress: (p) {
          if (!mounted) return;
          setState(() => _progress = p);
        },
      );
      if (!mounted) return;
      if (ok) {
        setState(() {
          _downloading = false;
          _launchedInstaller = true;
        });
      } else {
        setState(() {
          _downloading = false;
          _error = 'Could not launch Android installer. Try opening in browser.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);
    final update = widget.update;
    final percent = (_progress * 100).round();

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
      contentPadding: const EdgeInsets.fromLTRB(22, 6, 22, 12),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      title: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.system_update_rounded,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.t('New Update Available', 'تحديث جديد متاح'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  update.releaseName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Version comparison badge row
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'v${update.currentVersion}',
                    style: theme.textTheme.labelMedium,
                  ),
                ),
                Icon(
                  state.isArabic
                      ? Icons.arrow_back_rounded
                      : Icons.arrow_forward_rounded,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: theme.colorScheme.primary.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    'v${update.latestVersion}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (update.apkSizeLabel.isNotEmpty)
                  Text(
                    '• ${update.apkSizeLabel}',
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),

            const SizedBox(height: 14),

            // Changelog / What's New
            if (update.changelog.isNotEmpty) ...[
              Text(
                strings.t("What's New", 'الجديد في التحديث'),
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 170),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: theme.colorScheme.outline.withValues(alpha: 0.5),
                  ),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    update.changelog,
                    style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Data safety reassurance
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.verified_user_outlined,
                    size: 17,
                    color: Colors.green,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      strings.t(
                        'Your perfumes, photos & layering combos stay safe when updating.',
                        'كل عطورك وصورك وكومبوهاتك هتفضل محفوظة بأمان بعد التحديث.',
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Live Download Progress
            if (_downloading) ...[
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    strings.t(
                      'Downloading Scentora.apk...',
                      'جاري تحميل التحديث...',
                    ),
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '$percent%',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: _progress > 0 ? _progress : null,
                  minHeight: 8,
                ),
              ),
            ],

            if (_launchedInstaller) ...[
              const SizedBox(height: 12),
              Text(
                strings.t(
                  '✅ Download complete! Confirm "Update" in the Android installer prompt.',
                  '✅ تم التحميل! اضغطي "تحديث / Update" في شاشة التثبيت اللي فتحت.',
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.green.shade700,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],

            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                '⚠️ $_error',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _downloading ? null : () => Navigator.pop(context),
          child: Text(strings.t('Later', 'لاحقاً')),
        ),
        TextButton(
          onPressed: () async {
            final uri = Uri.parse(update.htmlReleaseUrl);
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          },
          child: Text(strings.t('GitHub ↗', 'جيت هاب ↗')),
        ),
        FilledButton.icon(
          onPressed: _downloading ? null : _startUpdate,
          icon: Icon(
            kIsWeb ? Icons.open_in_new_rounded : Icons.download_rounded,
            size: 18,
          ),
          label: Text(
            _downloading
                ? strings.t('Downloading...', 'جاري التحميل...')
                : kIsWeb
                    ? strings.t('Download APK', 'تحميل APK')
                    : strings.t('Update Now', 'تحديث الآن'),
          ),
        ),
      ],
    );
  }
}
