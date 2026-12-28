import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../models/reader_settings.dart';
import '../state/app_controller.dart';
import '../theme/arc_theme.dart';
import '../widgets/adaptive_shell.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    required this.palette,
    this.asStandalonePage = false,
  });

  final AppController controller;
  final ArcPalette palette;
  final bool asStandalonePage;

  Future<void> _exportBackup(BuildContext context, String scope) async {
    final raw = controller.exportBackup(scope: scope);
    await SharePlus.instance.share(
      ShareParams(
        text: raw,
        subject: 'LumenShelf Backup ($scope)',
      ),
    );
  }

  Future<void> _importBackup(BuildContext context, {required bool replace}) async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (files.isEmpty) return;
      final bytes = await files.first.readAsBytes();
      final raw = utf8.decode(bytes, allowMalformed: true);
      final count = await controller.restoreBackup(raw, replace: replace);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Restored $count title${count == 1 ? '' : 's'} (${replace ? "Replace" : "Merge"} mode).',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restore failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final c = controller;
        final s = c.settings;
        final p = ArcPalette.fromSettings(s);

        final content = ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 36),
          children: [
            if (!asStandalonePage) ...[
              Text(
                'Settings',
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Themes, tab bar, translation & portable backups',
                style: TextStyle(color: p.textSecondary, fontSize: 12.5),
              ),
              const SizedBox(height: 16),
            ],

            // Appearance & Theme
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Appearance',
                        style: TextStyle(
                            color: p.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ReaderThemeId.values.map((t) {
                        final label = switch (t) {
                          ReaderThemeId.light => 'Light',
                          ReaderThemeId.sepia => 'Sepia',
                          ReaderThemeId.dark => 'Dark',
                          ReaderThemeId.amoled => 'Black AMOLED',
                          ReaderThemeId.custom => 'Custom Mix',
                        };
                        return ChoiceChip(
                          label: Text(label),
                          selected: !s.eInkMode && s.themeId == t,
                          onSelected: (_) => c.updateSettings((cfg) {
                            cfg.eInkMode = false;
                            cfg.themeId = t;
                          }),
                        );
                      }).toList(),
                    ),
                    if (s.themeId == ReaderThemeId.custom && !s.eInkMode) ...[
                      const SizedBox(height: 12),
                      Text('Custom Background Presets',
                          style: TextStyle(color: p.textSecondary, fontSize: 12)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final preset in const [
                            ('Forest', 0xFF1A2420, 0xFFE6E4D9),
                            ('Plum', 0xFF231926, 0xFFEEE4F0),
                            ('Slate', 0xFF1C232B, 0xFFE1E8F0),
                            ('Parchment', 0xFFF7F0DE, 0xFF33281C),
                          ])
                            ActionChip(
                              avatar: CircleAvatar(
                                backgroundColor: Color(preset.$2),
                                radius: 10,
                              ),
                              label: Text(preset.$1),
                              onPressed: () => c.updateSettings((cfg) {
                                cfg.customBgHex = preset.$2;
                                cfg.customTextHex = preset.$3;
                              }),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 6),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('E-ink Mode'),
                      subtitle: const Text('High contrast white/black with zero animations'),
                      value: s.eInkMode,
                      onChanged: (v) => c.updateSettings((cfg) => cfg.eInkMode = v),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),
            // Customizable Tab Bar (4, 5, or 6 tabs)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Navigation Tabs (${s.visibleTabs.length} selected)',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Choose 4, 5, or 6 tabs to show on the navigation bar.',
                      style: TextStyle(color: p.textSecondary, fontSize: 12),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: NavTabId.values.map((id) {
                        final meta = kNavTabCatalog[id]!;
                        final selected = s.visibleTabs.contains(id);
                        return FilterChip(
                          label: Text(meta.label),
                          selected: selected,
                          onSelected: (on) {
                            final next = List<NavTabId>.from(s.visibleTabs);
                            if (on && !next.contains(id) && next.length < 6) {
                              next.add(id);
                              c.updateSettings((cfg) => cfg.visibleTabs = next);
                            } else if (!on && next.contains(id) && next.length > 4) {
                              next.remove(id);
                              c.updateSettings((cfg) => cfg.visibleTabs = next);
                            }
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),
            // Translation Providers
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Translation Engine',
                        style: TextStyle(
                            color: p.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5)),
                    const SizedBox(height: 10),
                    SegmentedButton<TranslationProvider>(
                      segments: const [
                        ButtonSegment(
                          value: TranslationProvider.myMemoryFree,
                          label: Text('Free'),
                        ),
                        ButtonSegment(
                          value: TranslationProvider.openAiCompatible,
                          label: Text('OpenAI API'),
                        ),
                        ButtonSegment(
                          value: TranslationProvider.gemini,
                          label: Text('Gemini'),
                        ),
                      ],
                      selected: {s.translationProvider},
                      onSelectionChanged: (sel) => c.updateSettings(
                        (cfg) => cfg.translationProvider = sel.first,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Text('Target language:'),
                        const Spacer(),
                        DropdownButton<String>(
                          value: s.targetLanguageCode,
                          underline: const SizedBox.shrink(),
                          items: const [
                            DropdownMenuItem(value: 'en', child: Text('English')),
                            DropdownMenuItem(value: 'es', child: Text('Spanish')),
                            DropdownMenuItem(value: 'fr', child: Text('French')),
                            DropdownMenuItem(value: 'de', child: Text('German')),
                            DropdownMenuItem(value: 'ja', child: Text('Japanese')),
                            DropdownMenuItem(value: 'ko', child: Text('Korean')),
                            DropdownMenuItem(value: 'zh', child: Text('Chinese')),
                            DropdownMenuItem(value: 'hi', child: Text('Hindi')),
                          ],
                          onChanged: (code) {
                            if (code == null) return;
                            const names = {
                              'en': 'English',
                              'es': 'Spanish',
                              'fr': 'French',
                              'de': 'German',
                              'ja': 'Japanese',
                              'ko': 'Korean',
                              'zh': 'Chinese',
                              'hi': 'Hindi',
                            };
                            c.updateSettings((cfg) {
                              cfg.targetLanguageCode = code;
                              cfg.targetLanguage = names[code] ?? 'English';
                            });
                          },
                        ),
                      ],
                    ),
                    if (s.translationProvider != TranslationProvider.myMemoryFree) ...[
                      const SizedBox(height: 10),
                      TextFormField(
                        initialValue: s.aiApiKey,
                        obscureText: true,
                        onChanged: (v) => c.updateSettings((cfg) => cfg.aiApiKey = v),
                        decoration: const InputDecoration(
                          labelText: 'API Key (stored locally on device)',
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        initialValue: s.aiModel,
                        onChanged: (v) => c.updateSettings((cfg) => cfg.aiModel = v),
                        decoration: const InputDecoration(
                          labelText: 'Model Name',
                          isDense: true,
                        ),
                      ),
                      if (s.translationProvider == TranslationProvider.openAiCompatible) ...[
                        const SizedBox(height: 8),
                        TextFormField(
                          initialValue: s.aiEndpoint,
                          onChanged: (v) =>
                              c.updateSettings((cfg) => cfg.aiEndpoint = v),
                          decoration: const InputDecoration(
                            labelText: 'Endpoint URL',
                            isDense: true,
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),
            // Online Reading & Scraper Backend Settings
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Online Reading & Scraper',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Save chapters while reading online'),
                      subtitle: const Text(
                        'Automatically cache streamed chapters for offline access',
                      ),
                      value: s.autoCacheOnlineChapters,
                      onChanged: (v) => c.updateSettings(
                        (cfg) => cfg.autoCacheOnlineChapters = v,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      initialValue: s.corsProxyUrl,
                      onChanged: (v) =>
                          c.updateSettings((cfg) => cfg.corsProxyUrl = v),
                      decoration: const InputDecoration(
                        labelText: 'Optional Proxy URL (for Web CORS)',
                        hintText: 'e.g. https://your-proxy/?url={url}',
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Android, iOS, and Windows fetch websites directly. Leave blank unless you use the Web build with restricted sites.',
                      style: TextStyle(color: p.textSecondary, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),
            // Scoped Backup & Restore
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Backup & Restore',
                        style: TextStyle(
                            color: p.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5)),
                    const SizedBox(height: 4),
                    Text(
                      'Export full library, novels only, or imported books only. Books-only backups never clear web novels.',
                      style: TextStyle(color: p.textSecondary, fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => _exportBackup(context, 'all'),
                          icon: const Icon(Icons.backup_outlined, size: 16),
                          label: const Text('Export All'),
                        ),
                        OutlinedButton(
                          onPressed: () => _exportBackup(context, 'novels'),
                          child: const Text('Novels Only'),
                        ),
                        OutlinedButton(
                          onPressed: () => _exportBackup(context, 'books'),
                          child: const Text('Books Only'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: () => _importBackup(context, replace: false),
                          icon: const Icon(Icons.restore, size: 16),
                          label: const Text('Restore (Merge)'),
                        ),
                        OutlinedButton(
                          onPressed: () => _importBackup(context, replace: true),
                          child: const Text('Restore (Replace Scope)'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),
            Card(
              child: ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset('assets/images/app_icon.jpg', width: 42, height: 42),
                ),
                title: const Text('LumenShelf v1.0.0',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(
                  'Clean-room, offline-first cross-platform reader built with Flutter for Android, iOS, Windows & Web.',
                  style: TextStyle(color: p.textSecondary, fontSize: 12),
                ),
              ),
            ),
          ],
        );

        if (asStandalonePage) {
          return Scaffold(
            backgroundColor: p.background,
            appBar: AppBar(title: const Text('Settings')),
            body: content,
          );
        }
        return SafeArea(child: content);
      },
    );
  }
}
