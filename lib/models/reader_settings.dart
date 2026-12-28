enum ReaderThemeId { light, sepia, dark, amoled, custom }

enum ReaderMode { scroll, slidePage, curlPage }

enum ReaderFontFamily { serif, sans, mono, humanist }

enum ReaderAlign { left, justify }

enum AmbientSoundType { none, rain, fireplace, softPiano }

enum TranslationProvider { myMemoryFree, openAiCompatible, gemini }

enum NavTabId { library, books, importTab, listen, stats, settings }

class ReaderSettings {
  ReaderSettings({
    this.themeId = ReaderThemeId.dark,
    this.eInkMode = false,
    this.customBgHex = 0xFF1F2421,
    this.customTextHex = 0xFFEAE5D9,
    this.mode = ReaderMode.scroll,
    this.fontFamily = ReaderFontFamily.serif,
    this.fontSize = 18.5,
    this.lineHeight = 1.65,
    this.paragraphSpacing = 14.0,
    this.horizontalMargin = 22.0,
    this.verticalMargin = 20.0,
    this.textAlign = ReaderAlign.left,
    this.showReadingProgress = true,
    this.autoTurnEnabled = false,
    this.wordsPerMinute = 240,
    this.speedReadWpm = 320,
    // TTS settings
    this.ttsRate = 1.0,
    this.ttsPitch = 1.0,
    this.ttsVoiceName = 'System Default',
    this.ttsParagraphPauseMs = 350,
    this.ttsAutoAdvance = true,
    this.ambientSound = AmbientSoundType.none,
    this.ambientVolume = 0.35,
    // Translation settings
    this.translationProvider = TranslationProvider.myMemoryFree,
    this.targetLanguage = 'English',
    this.targetLanguageCode = 'en',
    this.sourceLanguageCode = 'auto',
    this.aiEndpoint = 'https://api.openai.com/v1/chat/completions',
    this.aiModel = 'gpt-4o-mini',
    this.aiApiKey = '',
    // Scraper / online reading settings
    this.autoCacheOnlineChapters = true,
    this.corsProxyUrl = '',
    // Navigation customization (4, 5, or 6 tabs)
    List<NavTabId>? visibleTabs,
  }) : visibleTabs = visibleTabs ??
            [
              NavTabId.library,
              NavTabId.books,
              NavTabId.importTab,
              NavTabId.listen,
              NavTabId.stats,
            ];

  ReaderThemeId themeId;
  bool eInkMode;
  int customBgHex;
  int customTextHex;
  ReaderMode mode;
  ReaderFontFamily fontFamily;
  double fontSize;
  double lineHeight;
  double paragraphSpacing;
  double horizontalMargin;
  double verticalMargin;
  ReaderAlign textAlign;
  bool showReadingProgress;
  bool autoTurnEnabled;
  int wordsPerMinute;
  int speedReadWpm;

  double ttsRate;
  double ttsPitch;
  String ttsVoiceName;
  int ttsParagraphPauseMs;
  bool ttsAutoAdvance;
  AmbientSoundType ambientSound;
  double ambientVolume;

  TranslationProvider translationProvider;
  String targetLanguage;
  String targetLanguageCode;
  String sourceLanguageCode;
  String aiEndpoint;
  String aiModel;
  String aiApiKey;
  bool autoCacheOnlineChapters;
  String corsProxyUrl;

  List<NavTabId> visibleTabs;

  Map<String, dynamic> toJson() => {
        'themeId': themeId.name,
        'eInkMode': eInkMode,
        'customBgHex': customBgHex,
        'customTextHex': customTextHex,
        'mode': mode.name,
        'fontFamily': fontFamily.name,
        'fontSize': fontSize,
        'lineHeight': lineHeight,
        'paragraphSpacing': paragraphSpacing,
        'horizontalMargin': horizontalMargin,
        'verticalMargin': verticalMargin,
        'textAlign': textAlign.name,
        'showReadingProgress': showReadingProgress,
        'autoTurnEnabled': autoTurnEnabled,
        'wordsPerMinute': wordsPerMinute,
        'speedReadWpm': speedReadWpm,
        'ttsRate': ttsRate,
        'ttsPitch': ttsPitch,
        'ttsVoiceName': ttsVoiceName,
        'ttsParagraphPauseMs': ttsParagraphPauseMs,
        'ttsAutoAdvance': ttsAutoAdvance,
        'ambientSound': ambientSound.name,
        'ambientVolume': ambientVolume,
        'translationProvider': translationProvider.name,
        'targetLanguage': targetLanguage,
        'targetLanguageCode': targetLanguageCode,
        'sourceLanguageCode': sourceLanguageCode,
        'aiEndpoint': aiEndpoint,
        'aiModel': aiModel,
        'aiApiKey': aiApiKey,
        'autoCacheOnlineChapters': autoCacheOnlineChapters,
        'corsProxyUrl': corsProxyUrl,
        'visibleTabs': visibleTabs.map((e) => e.name).toList(),
      };

  factory ReaderSettings.fromJson(Map<String, dynamic> json) {
    final rawTabs = (json['visibleTabs'] as List?)
        ?.map((t) => NavTabId.values.firstWhere(
              (e) => e.name == t,
              orElse: () => NavTabId.library,
            ))
        .toList();
    return ReaderSettings(
      themeId: ReaderThemeId.values.firstWhere(
        (e) => e.name == json['themeId'],
        orElse: () => ReaderThemeId.dark,
      ),
      eInkMode: json['eInkMode'] as bool? ?? false,
      customBgHex: json['customBgHex'] as int? ?? 0xFF1F2421,
      customTextHex: json['customTextHex'] as int? ?? 0xFFEAE5D9,
      mode: ReaderMode.values.firstWhere(
        (e) => e.name == json['mode'],
        orElse: () => ReaderMode.scroll,
      ),
      fontFamily: ReaderFontFamily.values.firstWhere(
        (e) => e.name == json['fontFamily'],
        orElse: () => ReaderFontFamily.serif,
      ),
      fontSize: (json['fontSize'] as num?)?.toDouble() ?? 18.5,
      lineHeight: (json['lineHeight'] as num?)?.toDouble() ?? 1.65,
      paragraphSpacing: (json['paragraphSpacing'] as num?)?.toDouble() ?? 14.0,
      horizontalMargin: (json['horizontalMargin'] as num?)?.toDouble() ?? 22.0,
      verticalMargin: (json['verticalMargin'] as num?)?.toDouble() ?? 20.0,
      textAlign: ReaderAlign.values.firstWhere(
        (e) => e.name == json['textAlign'],
        orElse: () => ReaderAlign.left,
      ),
      showReadingProgress: json['showReadingProgress'] as bool? ?? true,
      autoTurnEnabled: json['autoTurnEnabled'] as bool? ?? false,
      wordsPerMinute: json['wordsPerMinute'] as int? ?? 240,
      speedReadWpm: json['speedReadWpm'] as int? ?? 320,
      ttsRate: (json['ttsRate'] as num?)?.toDouble() ?? 1.0,
      ttsPitch: (json['ttsPitch'] as num?)?.toDouble() ?? 1.0,
      ttsVoiceName: json['ttsVoiceName'] as String? ?? 'System Default',
      ttsParagraphPauseMs: json['ttsParagraphPauseMs'] as int? ?? 350,
      ttsAutoAdvance: json['ttsAutoAdvance'] as bool? ?? true,
      ambientSound: AmbientSoundType.values.firstWhere(
        (e) => e.name == json['ambientSound'],
        orElse: () => AmbientSoundType.none,
      ),
      ambientVolume: (json['ambientVolume'] as num?)?.toDouble() ?? 0.35,
      translationProvider: TranslationProvider.values.firstWhere(
        (e) => e.name == json['translationProvider'],
        orElse: () => TranslationProvider.myMemoryFree,
      ),
      targetLanguage: json['targetLanguage'] as String? ?? 'English',
      targetLanguageCode: json['targetLanguageCode'] as String? ?? 'en',
      sourceLanguageCode: json['sourceLanguageCode'] as String? ?? 'auto',
      aiEndpoint: json['aiEndpoint'] as String? ??
          'https://api.openai.com/v1/chat/completions',
      aiModel: json['aiModel'] as String? ?? 'gpt-4o-mini',
      aiApiKey: json['aiApiKey'] as String? ?? '',
      autoCacheOnlineChapters: json['autoCacheOnlineChapters'] as bool? ?? true,
      corsProxyUrl: json['corsProxyUrl'] as String? ?? '',
      visibleTabs: (rawTabs != null && rawTabs.length >= 4 && rawTabs.length <= 6)
          ? rawTabs
          : null,
    );
  }
}
