import 'package:material_ui/material_ui.dart';
import 'models/reader_settings.dart';
import 'screens/books_screen.dart';
import 'screens/import_screen.dart';
import 'screens/library_screen.dart';
import 'screens/listen_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/stats_screen.dart';
import 'state/app_controller.dart';
import 'theme/arc_theme.dart';
import 'widgets/adaptive_shell.dart';
import 'widgets/reader_mini_player.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LumenShelfApp());
}

class LumenShelfApp extends StatefulWidget {
  const LumenShelfApp({super.key, this.controller});

  final AppController? controller;

  @override
  State<LumenShelfApp> createState() => _LumenShelfAppState();
}

class _LumenShelfAppState extends State<LumenShelfApp> {
  late final AppController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? AppController();
    if (!_controller.initialized) {
      _controller.init();
    }
  }

  @override
  void dispose() {
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final palette = ArcPalette.fromSettings(_controller.settings);
        final theme = buildArcTheme(palette, eInk: _controller.settings.eInkMode);

        return MaterialApp(
          title: 'LumenShelf',
          debugShowCheckedModeBanner: false,
          theme: theme,
          home: !_controller.initialized
              ? Scaffold(
                  backgroundColor: palette.background,
                  body: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: Image.asset(
                            'assets/images/app_icon.jpg',
                            width: 72,
                            height: 72,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const CircularProgressIndicator(),
                      ],
                    ),
                  ),
                )
              : AdaptiveShell(
                  controller: _controller,
                  palette: palette,
                  miniPlayer: ReaderMiniPlayer(
                    controller: _controller,
                    palette: palette,
                  ),
                  body: _buildActiveScreen(palette),
                ),
        );
      },
    );
  }

  Widget _buildActiveScreen(ArcPalette palette) {
    switch (_controller.activeTab) {
      case NavTabId.library:
        return LibraryScreen(controller: _controller, palette: palette);
      case NavTabId.books:
        return BooksScreen(controller: _controller, palette: palette);
      case NavTabId.importTab:
        return ImportScreen(controller: _controller, palette: palette);
      case NavTabId.listen:
        return ListenScreen(controller: _controller, palette: palette);
      case NavTabId.stats:
        return StatsScreen(controller: _controller, palette: palette);
      case NavTabId.settings:
        return SettingsScreen(controller: _controller, palette: palette);
    }
  }
}
