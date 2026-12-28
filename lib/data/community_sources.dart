enum ScraperFamily {
  novelFull,
  freeWebNovel,
  royalRoad,
  scribbleHub,
  madaraWp,
  lightNovelWp,
  syosetu,
  wtrLab,
  novelBuddy,
  fanMtl,
  projectGutenberg,
  ao3,
  chireads,
  ranobeRu,
  generic,
}

class CommunitySource {
  const CommunitySource({
    required this.host,
    required this.name,
    required this.baseUrl,
    required this.language,
    required this.family,
    this.tags = const [],
    this.estimatedNovels,
    this.searchUrlTemplate,
  });

  final String host;
  final String name;
  final String baseUrl;
  final String language; // ar, en, fr, id, ja, ru, multi
  final ScraperFamily family;
  final List<String> tags;
  final String? estimatedNovels;
  final String? searchUrlTemplate;

  bool get supportsSearch => searchUrlTemplate != null;

  String? buildSearchUrl(String query) {
    if (searchUrlTemplate == null) return null;
    return searchUrlTemplate!
        .replaceAll('{query}', Uri.encodeQueryComponent(query.trim()));
  }

  String get languageLabel {
    switch (language) {
      case 'ar':
        return 'Arabic';
      case 'en':
        return 'English';
      case 'fr':
        return 'French';
      case 'id':
        return 'Indonesian';
      case 'ja':
        return 'Japanese';
      case 'ru':
        return 'Russian';
      case 'multi':
        return 'Multilingual';
      default:
        return language.toUpperCase();
    }
  }
}

/// All 42 community sources from ss-studio-vn/community-sources-list across 7 languages.
const List<CommunitySource> kCommunitySources = [
  // Arabic (ar) — 3
  CommunitySource(
    host: 'kolnovel.com',
    name: 'KolNovel',
    baseUrl: 'https://kolnovel.com',
    language: 'ar',
    family: ScraperFamily.lightNovelWp,
    tags: ['arabic', 'xianxia', 'fantasy', 'translated'],
    estimatedNovels: '~5,000',
    searchUrlTemplate: 'https://kolnovel.com/?s={query}',
  ),
  CommunitySource(
    host: 'free.kolnovel.com',
    name: 'KolNovel Free',
    baseUrl: 'https://free.kolnovel.com',
    language: 'ar',
    family: ScraperFamily.lightNovelWp,
    tags: ['arabic', 'xianxia', 'fantasy', 'free'],
    estimatedNovels: '~5,000',
    searchUrlTemplate: 'https://free.kolnovel.com/?s={query}',
  ),
  CommunitySource(
    host: 'rewayat.club',
    name: 'Rewayat',
    baseUrl: 'https://rewayat.club',
    language: 'ar',
    family: ScraperFamily.generic,
    tags: ['arabic', 'fantasy', 'romance', 'translated'],
    estimatedNovels: '~3,000',
    searchUrlTemplate: 'https://rewayat.club/search/{query}',
  ),

  // English (en) — 31 (+ Gutenberg)
  CommunitySource(
    host: 'allnovel.org',
    name: 'AllNovel',
    baseUrl: 'https://allnovel.org',
    language: 'en',
    family: ScraperFamily.novelFull,
    tags: ['xianxia', 'fantasy', 'action'],
    estimatedNovels: '~6,000',
    searchUrlTemplate: 'https://allnovel.org/search?keyword={query}',
  ),
  CommunitySource(
    host: 'allnovelfull.net',
    name: 'AllNovelFull',
    baseUrl: 'https://allnovelfull.net',
    language: 'en',
    family: ScraperFamily.novelFull,
    tags: ['xianxia', 'fantasy', 'romance'],
    estimatedNovels: '~8,000',
    searchUrlTemplate: 'https://allnovelfull.net/search?keyword={query}',
  ),
  CommunitySource(
    host: 'asianovel.net',
    name: 'AsianNovel',
    baseUrl: 'https://www.asianovel.net',
    language: 'en',
    family: ScraperFamily.madaraWp,
    tags: ['korean', 'japanese', 'chinese', 'fantasy'],
    estimatedNovels: '~4,000',
    searchUrlTemplate: 'https://www.asianovel.net/?s={query}&post_type=wp-manga',
  ),
  CommunitySource(
    host: 'ckandawrites.online',
    name: 'CKandaWrites',
    baseUrl: 'https://ckandawrites.online',
    language: 'en',
    family: ScraperFamily.madaraWp,
    tags: ['transmigration', 'romance', 'comedy'],
    estimatedNovels: '~300',
    searchUrlTemplate: 'https://ckandawrites.online/?s={query}',
  ),
  CommunitySource(
    host: 'creativenovels.com',
    name: 'Creative Novels',
    baseUrl: 'https://creativenovels.com',
    language: 'en',
    family: ScraperFamily.madaraWp,
    tags: ['fantasy', 'original', 'action'],
    estimatedNovels: '~3,500',
    searchUrlTemplate: 'https://creativenovels.com/?s={query}',
  ),
  CommunitySource(
    host: 'fanmtl.com',
    name: 'FanMTL',
    baseUrl: 'https://www.fanmtl.com',
    language: 'en',
    family: ScraperFamily.fanMtl,
    tags: ['mtl', 'chinese', 'xianxia', 'fantasy'],
    estimatedNovels: '~20,000',
    searchUrlTemplate: 'https://www.fanmtl.com/e/search/index.php?show=title&keyboard={query}',
  ),
  CommunitySource(
    host: 'freewebnovel.com',
    name: 'Free Web Novel',
    baseUrl: 'https://freewebnovel.com',
    language: 'en',
    family: ScraperFamily.freeWebNovel,
    tags: ['webnovel', 'fantasy', 'romance', 'english'],
    estimatedNovels: '~20,000',
    searchUrlTemplate: 'https://freewebnovel.com/search/?searchkey={query}',
  ),
  CommunitySource(
    host: 'inkitt.com',
    name: 'Inkitt',
    baseUrl: 'https://www.inkitt.com',
    language: 'en',
    family: ScraperFamily.generic,
    tags: ['original', 'romance', 'fantasy', 'thriller'],
    estimatedNovels: '~150,000',
    searchUrlTemplate: 'https://www.inkitt.com/search?q={query}',
  ),
  CommunitySource(
    host: 'libread.com',
    name: 'LibRead',
    baseUrl: 'https://libread.com',
    language: 'en',
    family: ScraperFamily.freeWebNovel,
    tags: ['webnovel', 'fantasy', 'romance', 'english'],
    estimatedNovels: '~10,000',
    searchUrlTemplate: 'https://libread.com/search/?searchkey={query}',
  ),
  CommunitySource(
    host: 'lightnovelpub.org',
    name: 'Light Novel Pub',
    baseUrl: 'https://www.lightnovelpub.org',
    language: 'en',
    family: ScraperFamily.novelFull,
    tags: ['light novel', 'xianxia', 'fantasy'],
    estimatedNovels: '~8,000',
    searchUrlTemplate: 'https://www.lightnovelpub.org/search?keyword={query}',
  ),
  CommunitySource(
    host: 'lightnovelstranslations.com',
    name: 'Light Novel Translations',
    baseUrl: 'https://lightnovelstranslations.com',
    language: 'en',
    family: ScraperFamily.madaraWp,
    tags: ['light novel', 'translated', 'japanese', 'korean'],
    estimatedNovels: '~2,000',
    searchUrlTemplate: 'https://lightnovelstranslations.com/?s={query}',
  ),
  CommunitySource(
    host: 'lncrawler.monster',
    name: 'LNCrawler',
    baseUrl: 'https://lncrawler.monster',
    language: 'en',
    family: ScraperFamily.generic,
    tags: ['light novel', 'directory', 'english'],
  ),
  CommunitySource(
    host: 'mtlverse.com',
    name: 'MTL Verse',
    baseUrl: 'https://mtlverse.com',
    language: 'en',
    family: ScraperFamily.fanMtl,
    tags: ['mtl', 'chinese', 'xianxia', 'fantasy'],
    estimatedNovels: '~500',
    searchUrlTemplate: 'https://mtlverse.com/?s={query}',
  ),
  CommunitySource(
    host: 'novelfire.net',
    name: 'Novel Fire',
    baseUrl: 'https://novelfire.net',
    language: 'en',
    family: ScraperFamily.novelFull,
    tags: ['webnovel', 'fantasy', 'romance', 'english'],
    estimatedNovels: '~8,000',
    searchUrlTemplate: 'https://novelfire.net/search?keyword={query}',
  ),
  CommunitySource(
    host: 'novel-bin.com',
    name: 'Novel-Bin',
    baseUrl: 'https://novel-bin.com',
    language: 'en',
    family: ScraperFamily.novelFull,
    tags: ['fantasy', 'xianxia', 'action'],
    estimatedNovels: '~10,000',
    searchUrlTemplate: 'https://novel-bin.com/search?keyword={query}',
  ),
  CommunitySource(
    host: 'novelbuddy.io',
    name: 'NovelBuddy',
    baseUrl: 'https://novelbuddy.io',
    language: 'en',
    family: ScraperFamily.novelBuddy,
    tags: ['fantasy', 'xianxia', 'action', 'romance'],
    estimatedNovels: '~9,000',
    searchUrlTemplate: 'https://novelbuddy.io/search?q={query}',
  ),
  CommunitySource(
    host: 'novelfull.com',
    name: 'NovelFull',
    baseUrl: 'https://novelfull.com',
    language: 'en',
    family: ScraperFamily.novelFull,
    tags: ['chinese', 'fantasy', 'xianxia', 'romance'],
    estimatedNovels: '~6,000',
    searchUrlTemplate: 'https://novelfull.com/search?keyword={query}',
  ),
  CommunitySource(
    host: 'novelhi.com',
    name: 'NovelHi',
    baseUrl: 'https://novelhi.com',
    language: 'en',
    family: ScraperFamily.novelBuddy,
    tags: ['chinese', 'fantasy', 'xianxia'],
    estimatedNovels: '~7,000',
    searchUrlTemplate: 'https://novelhi.com/book/searchByPageInShelf?keyword={query}',
  ),
  CommunitySource(
    host: 'novelight.net',
    name: 'Novelight',
    baseUrl: 'https://novelight.net',
    language: 'en',
    family: ScraperFamily.novelBuddy,
    tags: ['fantasy', 'xianxia', 'romance'],
    estimatedNovels: '~3,500',
    searchUrlTemplate: 'https://novelight.net/catalog/?search={query}',
  ),
  CommunitySource(
    host: 'novelnice.com',
    name: 'NovelNice',
    baseUrl: 'https://novelnice.com',
    language: 'en',
    family: ScraperFamily.novelFull,
    tags: ['english', 'fantasy', 'romance', 'translated'],
    estimatedNovels: '~3,000',
    searchUrlTemplate: 'https://novelnice.com/search?keyword={query}',
  ),
  CommunitySource(
    host: 'novelrare.com',
    name: 'NovelRare',
    baseUrl: 'https://novelrare.com',
    language: 'en',
    family: ScraperFamily.novelFull,
    tags: ['fantasy', 'romance', 'action'],
    estimatedNovels: '~4,000',
    searchUrlTemplate: 'https://novelrare.com/search?keyword={query}',
  ),
  CommunitySource(
    host: 'novgo.net',
    name: 'NovGo',
    baseUrl: 'https://novgo.net',
    language: 'en',
    family: ScraperFamily.novelFull,
    tags: ['fantasy', 'xianxia', 'action'],
    estimatedNovels: '~5,000',
    searchUrlTemplate: 'https://novgo.net/search?keyword={query}',
  ),
  CommunitySource(
    host: 'gutenberg.org',
    name: 'Project Gutenberg',
    baseUrl: 'https://www.gutenberg.org',
    language: 'en',
    family: ScraperFamily.projectGutenberg,
    tags: ['classic', 'public-domain', 'literature'],
    estimatedNovels: '~75,000',
    searchUrlTemplate: 'https://www.gutenberg.org/ebooks/search/?query={query}',
  ),
  CommunitySource(
    host: 'readnovelfull.com',
    name: 'ReadNovelFull',
    baseUrl: 'https://readnovelfull.com',
    language: 'en',
    family: ScraperFamily.novelFull,
    tags: ['chinese', 'fantasy', 'xianxia', 'romance'],
    estimatedNovels: '~6,000',
    searchUrlTemplate: 'https://readnovelfull.com/novel-list/search?keyword={query}',
  ),
  CommunitySource(
    host: 'readonlinefreebook.com',
    name: 'ReadOnlineFreeBook',
    baseUrl: 'https://readonlinefreebook.com',
    language: 'en',
    family: ScraperFamily.generic,
    tags: ['english', 'romance', 'fantasy', 'thriller', 'mystery'],
    estimatedNovels: '~10,000',
    searchUrlTemplate: 'https://readonlinefreebook.com/?s={query}',
  ),
  CommunitySource(
    host: 'royalroad.com',
    name: 'Royal Road',
    baseUrl: 'https://www.royalroad.com',
    language: 'en',
    family: ScraperFamily.royalRoad,
    tags: ['original', 'litrpg', 'fantasy', 'progression'],
    estimatedNovels: '~50,000',
    searchUrlTemplate: 'https://www.royalroad.com/fictions/search?title={query}',
  ),
  CommunitySource(
    host: 'scribblehub.com',
    name: 'ScribbleHub',
    baseUrl: 'https://www.scribblehub.com',
    language: 'en',
    family: ScraperFamily.scribbleHub,
    tags: ['english', 'original', 'fantasy', 'litrpg', 'romance'],
    estimatedNovels: '~100,000',
    searchUrlTemplate: 'https://www.scribblehub.com/?s={query}&post_type=fictionposts',
  ),
  CommunitySource(
    host: 'sonicmtl.com',
    name: 'SonicMTL',
    baseUrl: 'https://www.sonicmtl.com',
    language: 'en',
    family: ScraperFamily.madaraWp,
    tags: ['mtl', 'chinese', 'xianxia', 'cultivation'],
    estimatedNovels: '~10,000',
    searchUrlTemplate: 'https://www.sonicmtl.com/?s={query}&post_type=wp-manga',
  ),
  CommunitySource(
    host: 'teanovel.com',
    name: 'TeaNovel',
    baseUrl: 'https://www.teanovel.com',
    language: 'en',
    family: ScraperFamily.madaraWp,
    tags: ['chinese', 'romance', 'fantasy', 'supernatural'],
    estimatedNovels: '~3,000',
    searchUrlTemplate: 'https://www.teanovel.com/search?q={query}',
  ),
  CommunitySource(
    host: 'wordrain69.com',
    name: 'WordRain',
    baseUrl: 'https://wordrain69.com',
    language: 'en',
    family: ScraperFamily.madaraWp,
    tags: ['romance', 'transmigration', 'translated'],
    estimatedNovels: '~3,000',
    searchUrlTemplate: 'https://wordrain69.com/?s={query}&post_type=wp-manga',
  ),
  CommunitySource(
    host: 'wuxiaspot.com',
    name: 'WuxiaSpot',
    baseUrl: 'https://www.wuxiaspot.com',
    language: 'en',
    family: ScraperFamily.fanMtl,
    tags: ['wuxia', 'xianxia', 'fantasy'],
    estimatedNovels: '~8,000',
    searchUrlTemplate: 'https://www.wuxiaspot.com/e/search/index.php?show=title&keyboard={query}',
  ),

  // French (fr) — 2
  CommunitySource(
    host: 'chireads.com',
    name: 'Chireads',
    baseUrl: 'https://chireads.com',
    language: 'fr',
    family: ScraperFamily.chireads,
    tags: ['french', 'translated', 'xianxia', 'fantasy'],
    searchUrlTemplate: 'https://chireads.com/?s={query}',
  ),
  CommunitySource(
    host: 'lightnovelfr.com',
    name: 'Light Novel FR',
    baseUrl: 'https://lightnovelfr.com',
    language: 'fr',
    family: ScraperFamily.lightNovelWp,
    tags: ['french', 'light novel', 'japanese', 'translated'],
    estimatedNovels: '~1,200',
    searchUrlTemplate: 'https://lightnovelfr.com/?s={query}',
  ),

  // Indonesian (id) — 3
  CommunitySource(
    host: 'indowebnovel.id',
    name: 'IndoWebNovel',
    baseUrl: 'https://indowebnovel.id',
    language: 'id',
    family: ScraperFamily.lightNovelWp,
    tags: ['indonesian', 'translated', 'light novel', 'fantasy'],
    estimatedNovels: '~1,500',
    searchUrlTemplate: 'https://indowebnovel.id/?s={query}',
  ),
  CommunitySource(
    host: 'meionovel.id',
    name: 'MeioNovel',
    baseUrl: 'https://meionovel.id',
    language: 'id',
    family: ScraperFamily.madaraWp,
    tags: ['indonesian', 'xianxia', 'fantasy'],
    estimatedNovels: '~4,000',
    searchUrlTemplate: 'https://meionovel.id/?s={query}&post_type=wp-manga',
  ),
  CommunitySource(
    host: 'sakuranovel.id',
    name: 'Sakura Novel',
    baseUrl: 'https://sakuranovel.id',
    language: 'id',
    family: ScraperFamily.lightNovelWp,
    tags: ['indonesian', 'translated', 'isekai', 'fantasy', 'romance'],
    estimatedNovels: '~3,000',
    searchUrlTemplate: 'https://sakuranovel.id/?s={query}',
  ),

  // Japanese (ja) — 1
  CommunitySource(
    host: 'ncode.syosetu.com',
    name: 'Syosetu (小説家になろう)',
    baseUrl: 'https://ncode.syosetu.com',
    language: 'ja',
    family: ScraperFamily.syosetu,
    tags: ['japanese', 'isekai', 'fantasy', 'original'],
    estimatedNovels: '~1,000,000',
    searchUrlTemplate: 'https://yomou.syosetu.com/search.php?word={query}',
  ),

  // Russian (ru) — 1
  CommunitySource(
    host: 'ranobe-novels.ru',
    name: 'Ranobe Novels (RU)',
    baseUrl: 'https://ranobe-novels.ru',
    language: 'ru',
    family: ScraperFamily.ranobeRu,
    tags: ['russian', 'light novel', 'fantasy', 'translated'],
    estimatedNovels: '~5,000',
    searchUrlTemplate: 'https://ranobe-novels.ru/?s={query}',
  ),

  // Multilingual — 1
  CommunitySource(
    host: 'wtr-lab.com',
    name: 'WTR-Lab',
    baseUrl: 'https://wtr-lab.com/en',
    language: 'multi',
    family: ScraperFamily.wtrLab,
    tags: ['mtl', 'chinese', 'multilingual', 'fantasy'],
    estimatedNovels: '~15,000',
    searchUrlTemplate: 'https://wtr-lab.com/en/novel-finder?text={query}',
  ),
];

/// Bonus extra sources beyond the community list.
const List<CommunitySource> kExtraBuiltInSources = [
  CommunitySource(
    host: 'archiveofourown.org',
    name: 'Archive of Our Own',
    baseUrl: 'https://archiveofourown.org',
    language: 'multi',
    family: ScraperFamily.ao3,
    tags: ['original', 'fanfiction', 'multi-chapter'],
    searchUrlTemplate: 'https://archiveofourown.org/works/search?work_search%5Bquery%5D={query}',
  ),
];

List<CommunitySource> get kAllSources => [
      ...kCommunitySources,
      ...kExtraBuiltInSources,
    ];

CommunitySource? findSourceForUrl(String url) {
  final uri = Uri.tryParse(url.trim());
  final host = (uri?.host ?? url).toLowerCase().replaceFirst('www.', '');
  // Prefer exact host match or longest suffix match (so free.kolnovel.com wins over kolnovel.com)
  CommunitySource? best;
  int bestLen = -1;
  for (final s in kAllSources) {
    final sh = s.host.toLowerCase();
    if (host == sh || host.endsWith('.$sh') || url.toLowerCase().contains(sh)) {
      if (sh.length > bestLen) {
        best = s;
        bestLen = sh.length;
      }
    }
  }
  return best;
}

class ScrapedSearchResult {
  const ScrapedSearchResult({
    required this.title,
    required this.url,
    required this.sourceName,
    this.author,
    this.coverUrl,
    this.snippet,
  });

  final String title;
  final String url;
  final String sourceName;
  final String? author;
  final String? coverUrl;
  final String? snippet;
}
