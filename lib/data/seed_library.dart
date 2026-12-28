import '../models/novel.dart';
import '../models/study_models.dart';

List<Novel> buildSeedLibrary() {
  final now = DateTime.now();

  return [
    Novel(
      id: 'novel_lantern_archivist',
      title: 'The Lantern Archivist',
      author: 'Maren Solis',
      synopsis:
          'When apprentice binder Kael discovers a brass lantern that remembers forgotten chapters, he crosses the sea-cliff archway into the drowned citadel to recover a missing almanac before winter closes the harbor.',
      coverAsset: 'assets/images/cover_lantern.jpg',
      coverColorHex: 0xFF1F2B3D,
      sourceName: 'Royal Road',
      sourceUrl: 'https://www.royalroad.com/fiction/sample-lantern-archivist',
      format: BookFormat.webNovel,
      status: ReadingStatus.reading,
      genres: ['Progression Fantasy', 'Mystery', 'Slice of Life'],
      folderName: 'Favorites',
      seriesName: 'Lantern Cycle',
      seriesOrder: 1,
      currentChapterIndex: 1,
      lastReadAt: now.subtract(const Duration(minutes: 18)),
      addedAt: now.subtract(const Duration(days: 12)),
      characters: [
        CharacterEntry(
          id: 'ch_kael',
          name: 'Kaelen Vane',
          role: 'Apprentice Archivist',
          description: 'Quiet bookbinder who carries the brass wick-lantern.',
          pronoun: 'he',
          voiceLabel: 'Warm Tenor',
          firstChapterIndex: 0,
        ),
        CharacterEntry(
          id: 'ch_lyra',
          name: 'Lyra Thorn',
          role: 'Harbor Cartographer',
          description: 'Sharp-eyed mapmaker tracking the tide-sealed gates.',
          pronoun: 'she',
          voiceLabel: 'Crisp Alto',
          firstChapterIndex: 0,
        ),
        CharacterEntry(
          id: 'ch_oswin',
          name: 'Master Oswin',
          role: 'Head Keeper',
          description: 'Venerable steward of the high cliffside archive.',
          pronoun: 'he',
          voiceLabel: 'Deep Baritone',
          firstChapterIndex: 1,
        ),
      ],
      highlights: [
        HighlightNote(
          id: 'hl_seed_1',
          novelId: 'novel_lantern_archivist',
          chapterIndex: 0,
          paragraphIndex: 1,
          excerpt:
              'Every lantern in the lower vault hummed at a different note, as though recalling the voices of readers long gone.',
          note: 'Love how sound and memory tie into the magic system.',
          color: HighlightColor.amber,
        ),
      ],
      chapters: [
        Chapter(
          id: 'la_c1',
          index: 0,
          title: 'Chapter 1 — The Brass Threshold',
          isRead: true,
          isDownloaded: true,
          content: '''The rain had barely thinned when Kaelen Vane reached the stone archway overlooking the gray cove. Above the keystone floated a single brass lantern, swinging gently without chain or hook, casting luminous gold circles across the slick cobbles.

Every lantern in the lower vault hummed at a different note, as though recalling the voices of readers long gone. Tonight this one sang low and steady, like wind moving through dry parchment.

"You brought the wrong satchel," said Lyra Thorn from the shelter of the mossy wall. She tapped a rolled almanac against her boot. "Oswin asked for the iron clasp ledger, not your spare stitching needles."

"Both are useful if the tide ruins the spine," Kaelen replied, adjusting the strap across his shoulder. He paused at the threshold, feeling the cool draft rising from the cliffside archive beyond. "How long until the outer stairs flood?"

"Forty minutes if the tempest holds east," Lyra said, unlatching a small compass. "Less if the bell rings twice. Keep the ember close to your coat and follow the pale stones."

Together they crossed beneath the arch. Far above, warm candlelight flickered behind the narrow lancet windows of the citadel, promising dry ink, hearth tea, and three centuries of unsorted chronicles waiting to be read aloud.''',
        ),
        Chapter(
          id: 'la_c2',
          index: 1,
          title: 'Chapter 2 — Ink on Salt Stone',
          isRead: false,
          isDownloaded: true,
          isBookmarked: true,
          content: '''Inside the upper hall, the roar of surf dimmed to a soft murmur behind cedar shutters. Rows of tall shelves rose into quiet shadow, each shelf labeled with a brass cipher that glimmered whenever Kaelen lifted the lantern.

Master Oswin stood beside a cedar reading table heaped with damp folios. His coat smelled of pine smoke and old glue. Without looking up from the open manuscript, he offered Kaelen a chipped mug of roasted barley tea.

"The third volume arrived from the northern ferry," Oswin said quietly. "Three chapters were torn cleanly from the center, yet the margin notes remain warm. Tell me, Kaelen—what do you hear when you hold the flame over the blank seam?"

Kaelen leaned closer. The lantern brightened from amber to pale gold, revealing faint silver lines swimming between the fibers of the paper. Slowly, syllables emerged—not ink, not pencil, but the quiet imprint of someone’s vigil decades earlier.

"A sea captain," Kaelen whispered, tracing the margin without touching the page. "He wrote the chart backwards so only a mirror at dawn could read the cove."

Lyra set her compass beside the folio and smiled. "Then we have until sunrise to copy every line before the ink retreats."''',
        ),
        Chapter(
          id: 'la_c3',
          index: 2,
          title: 'Chapter 3 — Echoes of the West Wing',
          isRead: false,
          isDownloaded: true,
          content: '''Dawn broke through low salt clouds, turning the cove windows into panes of watered pearl. Kaelen had fallen asleep for only half an hour with his forehead resting beside a cooling inkwell, yet his notebook was already full of neat sketches.

In the west wing, forgotten maps hung from brass hooks like dried sails. A faint melody drifted down the spiral stair—slow piano chords echoing nowhere near the harbor town. Lyra checked the corridor twice before nodding toward a narrow alcove behind an oak cabinet.

"A reading room that isn’t on my blueprint," she murmured. "Someone has been keeping a hearth alive behind the shelving."

Kaelen lifted the lantern higher. A small sanctuary awaited them: two worn armchairs, a teapot still steaming faintly, and a leather-bound volume resting open upon a low stool. Inscribed on the flyleaf in vermilion ink was a single line: *Leave the next chapter better than you found it.*''',
        ),
        Chapter(
          id: 'la_c4',
          index: 3,
          title: 'Chapter 4 — The Tidebound Pact',
          isRead: false,
          isDownloaded: false,
          content: '''By noon the storm had drifted out past the twin stacks, leaving clean blue sky above the stone parapet. Seagulls wheeled above the courtyard while the archivists carried damp crates out to breathe in the sun.

Kaelen sat on the low wall mending a linen binding, feeling a quiet perseverance settle over his shoulders. Every torn corner he repaired seemed to hum faintly in tune with the brass lantern tucked beside his knee.

Below, the harbor bell chimed once—slow, clear, and resolute. A new ferry was rounding the headland, carrying travelers, traders, and perhaps another lost manuscript wrapped in oilcloth.''',
        ),
      ],
    ),
    Novel(
      id: 'novel_lantern_vol2',
      title: 'The Winter Almanac',
      author: 'Maren Solis',
      synopsis:
          'Volume two of the Lantern Cycle follows Kaelen and Lyra north along the frost-lined coast as the archive’s missing calendars begin predicting storms three seasons early.',
      coverAsset: 'assets/images/cover_arctic.jpg',
      coverColorHex: 0xFF1E3845,
      sourceName: 'Royal Road',
      format: BookFormat.webNovel,
      status: ReadingStatus.planToRead,
      genres: ['Progression Fantasy', 'Adventure'],
      folderName: 'Favorites',
      seriesName: 'Lantern Cycle',
      seriesOrder: 2,
      addedAt: now.subtract(const Duration(days: 5)),
      chapters: [
        Chapter(
          id: 'wa_c1',
          index: 0,
          title: 'Chapter 1 — Pale Aurora Over the Sound',
          content: '''The timber brig cut cleanly between shelves of turquoise ice, its lone cabin lamp throwing a warm amber ribbon across black water. Overhead, an aurora curled softly across the twilight sky like chalk dust swept over slate.

Lyra leaned on the rail with a thick wool collar pulled beneath her chin, watching the horizon for the lighthouse rock marked only on the oldest almanac page.

"Two knots faster and we reach the fjord before dark," she called back toward the wheel. "Keep your gloves dry—the sea charts hate frost."''',
        ),
        Chapter(
          id: 'wa_c2',
          index: 1,
          title: 'Chapter 2 — Harbor of Silent Bells',
          content: '''Not a single buoy clanged inside the sheltered bay. Snow clung delicately to the shingled eaves of the boathouses while smoke rose straight upward from stone chimneys, marking the stillness of the northern winter.

When their keel touched the gravel ramp, Kaelen stepped ashore cradling the brass lantern beneath his cloak, ready to begin the second half of their covenant.''',
        ),
      ],
    ),
    Novel(
      id: 'novel_jade_pavilion',
      title: 'Chronicles of Jade Peak',
      author: 'Lin Wei',
      synopsis:
          'After failing the outer sect exam twice, a quiet herbalist opens a tea pavilion above the cloud sea—and accidentally guides three future sovereigns through their cultivation tribulations.',
      coverAsset: 'assets/images/cover_jade_peak.jpg',
      coverColorHex: 0xFF476359,
      sourceName: 'WTR-Lab',
      format: BookFormat.webNovel,
      status: ReadingStatus.reading,
      genres: ['Xianxia', 'Cultivation', 'Cozy'],
      folderName: 'Cultivation',
      currentChapterIndex: 0,
      lastReadAt: now.subtract(const Duration(hours: 6)),
      addedAt: now.subtract(const Duration(days: 20)),
      characters: [
        CharacterEntry(
          id: 'ch_shen',
          name: 'Shen Yan',
          role: 'Pavilion Tea Master',
          description: 'Patient cultivator who measures spiritual tides by steeping leaves.',
          pronoun: 'he',
          voiceLabel: 'Calm Baritone',
          firstChapterIndex: 0,
        ),
        CharacterEntry(
          id: 'ch_mei',
          name: 'Bai Mei',
          role: 'Traveling Sword Disciple',
          description: 'Eager young cultivator seeking clarity beyond brute force.',
          pronoun: 'she',
          voiceLabel: 'Clear Soprano',
          firstChapterIndex: 0,
        ),
      ],
      chapters: [
        Chapter(
          id: 'jp_c1',
          index: 0,
          title: 'Chapter 1 — Sunrise Above the Pine Ridge',
          isRead: false,
          content: '''Mist poured slowly between the floating jade peaks as golden sunrise brushed the vermilion eaves of Shen Yan’s little pavilion. Below, white cranes looped lazily across the valley, riding warm updrafts from the terraced tea gardens.

Shen Yan sat in serene solitude beside a stone kettle. Most disciples raced through dusty scrolls trying to force a breakthrough before autumn; he simply listened for the exact breath when spring water ceased whispering and began to sing.

A sharp clang of iron sandal-guards broke the hush on the lower steps. Bai Mei paused at the precipice, catching her breath with one hand on her wooden scabbard. Her robes carried rain streaks from three valleys away.

"Elder," she said, bowing quickly, "my mentor says my meridian flow is rigid as frozen bamboo. I was told only the morning steep on Jade Peak could untangle it."

Shen Yan poured two cups of pale golden brew, watching steam drift into the pine needles. "I am no elder, only a brewer who stayed behind when the crowd ran higher. Sit first. When your hand stops trembling around the saucer, we will speak of cultivation."

As Bai Mei sipped the warm infusion, a subtle calm unfurled inside her chest. Outside, the clouds parted, revealing a horizon wider than any sect hall she had ever knelt inside.''',
        ),
        Chapter(
          id: 'jp_c2',
          index: 1,
          title: 'Chapter 2 — Three Breaths Before Thunder',
          isRead: false,
          content: '''By late afternoon, dark storm clouds gathered beyond the western crags, signaling a minor tribulation rolling over the ridge. Distant thunder vibrated faintly against the ceramic teapots on the shelf.

"Should I draw my sword?" Bai Mei asked, springing upright.

"Only if you wish to give the wind something noisy to strike," Shen Yan replied mildly, folding a sheet of thick parchment beneath a jade paperweight. "True perseverance listens to the storm’s rhythm rather than arguing with it."

One slow breath in. One steady breath out. When the bright flash split the misty gulf below, the cranes did not scatter—they simply tilted their wings and rode the rolling edge of calm air.''',
        ),
      ],
    ),
    Novel(
      id: 'novel_clockwork_observatory',
      title: 'The Brass Astrolabe',
      author: 'C. H. Alder',
      synopsis:
          'Aboard an orbital library built from mahogany and brass, a young chronologist discovers a ringed planet blinking out of sequence—and begins decoding a centuries-old cipher.',
      coverAsset: 'assets/images/cover_clockwork.jpg',
      coverColorHex: 0xFF1A3A47,
      sourceName: 'Scribble Hub',
      format: BookFormat.webNovel,
      status: ReadingStatus.reading,
      genres: ['Sci-Fi', 'Steampunk', 'Mystery'],
      addedAt: now.subtract(const Duration(days: 8)),
      lastReadAt: now.subtract(const Duration(days: 2)),
      chapters: [
        Chapter(
          id: 'ba_c1',
          index: 0,
          title: 'Chapter 1 — Candles Against Saturn',
          isRead: false,
          content: '''Through the tall arched window of the observatory, a ringed planet hung motionless against velvet indigo. Tiny orbital arcs shimmered on etched glass while four tallow candles warmed the oak table beneath the brass astrolabe.

Mira adjusted the outer meridian ring by a single notch. Click. Click. The mechanism responded with soft clockwork patience, aligning the golden sphere directly over the planet’s southern haze.

"Look at the shadow gap," murmured Professor Hale, sliding a leather-bound almanac across the desk. "It arrives six seconds ahead of schedule every third night. Someone changed the cipher at the relay buoy."

Mira dipped her fountain pen and drew a crisp circle in the margin. Above the silent hum of rotating gears, discovery felt bright, quiet, and impossibly close.''',
        ),
      ],
    ),
    // Local Imported Books shelf samples (EPUB / Classics / PDF style)
    Novel(
      id: 'book_autumn_manor',
      title: 'Letters from Oakhaven',
      author: 'Eleanor Finch',
      synopsis:
          'A gentle Regency correspondence novel set among golden autumn oaks and a lantern-lit manor overlooking a tranquil garden pond. Included as a public-style sample EPUB.',
      coverAsset: 'assets/images/cover_manor.jpg',
      coverColorHex: 0xFF5D4D33,
      sourceName: 'Imported EPUB',
      format: BookFormat.epub,
      status: ReadingStatus.completed,
      genres: ['Classic', 'Romance', 'Literary'],
      isClassic: true,
      currentChapterIndex: 1,
      lastReadAt: now.subtract(const Duration(days: 1)),
      addedAt: now.subtract(const Duration(days: 18)),
      chapters: [
        Chapter(
          id: 'om_c1',
          index: 0,
          title: 'Letter I — October Light at the Pond',
          isRead: true,
          content: '''My dearest Claire,

The oaks bordering the east walk have turned the hue of toasted amber, and every dusk a single warm lamp in the drawing room drops a trembling pillar of gold across the garden pond. You would forgive the quiet at once if you could hear the reeds whispering beside the stone bench.

Mother insists our neighbors are far too reserved to visit before November, yet I spotted a rider pause beneath the lane wall this morning carrying a bundled stack of periodicals—most likely the autumn issues we have waited three weeks to read.

Write soon, and tell me whether London fog still dulls the shop windows.

Ever yours,
Clara''',
        ),
        Chapter(
          id: 'om_c2',
          index: 1,
          title: 'Letter II — The Uninvited Guest',
          isRead: true,
          content: '''My dearest Claire,

I spoke too hastily! The rider proved to be our cousin’s bookbinder, returning the annotated atlas alongside an invitation to an evening reading beside the hearth on Friday next.

There is a peculiar comfort in autumn reverie: nothing asks us to hurry, tea cools slowly between sentences, and even small misunderstandings dissolve with a candid smile.''',
        ),
      ],
    ),
    Novel(
      id: 'book_keyhole_meadow',
      title: 'Beyond the Rose Gate',
      author: 'Arthur Bellamy',
      synopsis:
          'A whimsical storybook tale about a mossy keyhole arch tucked beneath willow boughs where forgotten clocks run backwards and polite foxes trade riddles for jam tarts.',
      coverAsset: 'assets/images/cover_wonderland.jpg',
      coverColorHex: 0xFF4F6B57,
      sourceName: 'Imported TXT',
      format: BookFormat.txt,
      status: ReadingStatus.planToRead,
      genres: ['Fantasy', 'Classic', 'Whimsical'],
      isClassic: true,
      addedAt: now.subtract(const Duration(days: 30)),
      chapters: [
        Chapter(
          id: 'rg_c1',
          index: 0,
          title: 'Chapter 1 — The Brass Keyhole',
          content: '''Underneath the weeping willow grew a stone arch tangled thick with pale pink roses and soft velvet moss. Two speckled mushrooms leaned against the gatepost as though keeping a cheerful vigil.

Nora held the tiny brass key up to the golden afternoon beam. It seemed far too small for an ordinary garden door, yet the keyhole blinked open with the polite *tick* of a parlor watch.

Beyond stretched a sunlit meadow humming with drowsy bees and drifting dandelion silk. "Well," Nora observed to nobody in particular, "if this is late for supper, it is certainly early for an adventure."''',
        ),
      ],
    ),
  ];
}

List<Novel> buildFreeClassicsCatalog() {
  return [
    Novel(
      id: 'classic_polar_journal',
      title: 'Voyage of the Pale North',
      author: 'Jonas Lindholm',
      synopsis:
          'An atmospheric expedition logbook tracing a wooden brig’s passage through turquoise icebergs beneath polar aurora light.',
      coverAsset: 'assets/images/cover_arctic.jpg',
      coverColorHex: 0xFF213C49,
      sourceName: 'Public Classics',
      format: BookFormat.epub,
      status: ReadingStatus.planToRead,
      genres: ['Classic', 'Adventure'],
      isClassic: true,
      chapters: [
        Chapter(
          id: 'pn_c1',
          index: 0,
          title: 'Entry 1 — Seventy Degrees North',
          content: '''Our silhouette drifted silently between cathedral walls of blue ice. The cabin lamp glowed warm at the stern, reminding the crew that home remained a steady memory even at the edge of the map.

No storm met us—only crisp silence broken now and then by the distant splash of shifting pack ice.''',
        ),
      ],
    ),
    Novel(
      id: 'classic_lantern_fables',
      title: 'Fables of the Quiet Arch',
      author: 'M. E. Holloway',
      synopsis:
          'Twelve brief fireside tales about keepers, travelers, and night librarians who guard stories from the rain.',
      coverAsset: 'assets/images/cover_lantern.jpg',
      coverColorHex: 0xFF2A3142,
      sourceName: 'Public Classics',
      format: BookFormat.epub,
      status: ReadingStatus.planToRead,
      genres: ['Classic', 'Short Stories'],
      isClassic: true,
      chapters: [
        Chapter(
          id: 'fa_c1',
          index: 0,
          title: 'I — The Borrowed Wick',
          content: '''Once a traveler arrived at an inn with wet matches and half a story left to finish. The innkeeper trimmed a sliver from the hall lamp and handed it over in a teacup. "Return the light when you reach the ending," she smiled, "and keep whatever courage stayed on the page."''',
        ),
      ],
    ),
    Novel(
      id: 'classic_observatory_notes',
      title: 'Notes from the Star Almanac',
      author: 'H. V. Sterling',
      synopsis:
          'Essays on early brass astronomy, quiet night watches, and the human impulse to name every faint speck above the horizon.',
      coverAsset: 'assets/images/cover_clockwork.jpg',
      coverColorHex: 0xFF1D3540,
      sourceName: 'Public Classics',
      format: BookFormat.epub,
      status: ReadingStatus.planToRead,
      genres: ['Classic', 'Science'],
      isClassic: true,
      chapters: [
        Chapter(
          id: 'sa_c1',
          index: 0,
          title: 'Chapter 1 — Measuring Twilight',
          content: '''To hold a brass astrolabe in a silent room is to borrow patience from older centuries. Every etched degree marks someone leaning beside a candle, squinting patiently past drifting clouds.''',
        ),
      ],
    ),
  ];
}

List<TermReplacement> buildSeedTermReplacements() => [
      TermReplacement(
        id: 'tr_1',
        source: 'Kaelen',
        replacement: 'Kay-len',
      ),
      TermReplacement(
        id: 'tr_2',
        source: 'Shen Yan',
        replacement: 'Shun Yahn',
      ),
      TermReplacement(
        id: 'tr_3',
        source: 'Qi',
        replacement: 'Chee',
        caseSensitive: true,
      ),
    ];

List<VocabWord> buildSeedVocab() => [
      VocabWord(
        id: 'vb_seed_1',
        word: 'luminous',
        partOfSpeech: 'adjective',
        definition: 'Softly glowing with steady light.',
        contextSentence:
            'Casting luminous gold circles across the slick cobbles.',
        novelTitle: 'The Lantern Archivist',
        masteryLevel: 2,
      ),
      VocabWord(
        id: 'vb_seed_2',
        word: 'astrolabe',
        partOfSpeech: 'noun',
        definition: 'An old sky-measuring disc used to chart stars.',
        contextSentence:
            'Four tallow candles warmed the oak table beneath the brass astrolabe.',
        novelTitle: 'The Brass Astrolabe',
        masteryLevel: 1,
      ),
      VocabWord(
        id: 'vb_seed_3',
        word: 'vigil',
        partOfSpeech: 'noun',
        definition: 'A quiet watch kept through the night.',
        contextSentence: 'The quiet imprint of someone’s vigil decades earlier.',
        novelTitle: 'The Lantern Archivist',
        masteryLevel: 0,
      ),
      VocabWord(
        id: 'vb_seed_4',
        word: 'perseverance',
        partOfSpeech: 'noun',
        definition: 'Keeping on steadily despite setbacks.',
        contextSentence:
            'Feeling a quiet perseverance settle over his shoulders.',
        novelTitle: 'The Lantern Archivist',
        masteryLevel: 1,
      ),
    ];

List<ReadingSession> buildSeedSessions() {
  final now = DateTime.now();
  final mins = [28, 42, 15, 55, 36, 0, 48, 62, 30, 22, 40, 50, 34, 44];
  final words = [5200, 8100, 2800, 11200, 6800, 0, 9100, 12400, 5900, 4100, 7600, 9800, 6400, 8600];
  final chaps = [2, 3, 1, 4, 2, 0, 3, 4, 2, 1, 2, 3, 2, 2];

  final list = <ReadingSession>[];
  for (int i = 0; i < 14; i++) {
    final day = now.subtract(Duration(days: 13 - i));
    final key =
        '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
    list.add(ReadingSession(
      dateKey: key,
      minutesRead: mins[i],
      wordsRead: words[i],
      chaptersFinished: chaps[i],
    ));
  }
  return list;
}

List<LampCircle> buildSeedLampCircles() => [
      LampCircle(
        id: 'circle_night_owls',
        name: 'Cliffside Lamp Club',
        emblem: '🏮',
        bookTitle: 'The Lantern Archivist',
        memberCount: 28,
        milestoneChapter: 2,
        myChapter: 2,
        joined: true,
        notes: [
          CircleNote(
            id: 'cn_1',
            author: 'Tessa',
            chapterNumber: 1,
            text: 'The floating brass lantern hook-free over the archway is such a vivid opening image!',
          ),
          CircleNote(
            id: 'cn_2',
            author: 'Devon',
            chapterNumber: 2,
            text: 'Oswin offering roasted barley tea immediately won me over. Cozy mystery vibes.',
          ),
          CircleNote(
            id: 'cn_3',
            author: 'Hana',
            chapterNumber: 3,
            text: 'Wait until you reach the hidden reading room in the west wing—it ties straight back to the vermilion note!',
          ),
        ],
      ),
      LampCircle(
        id: 'circle_jade_tea',
        name: 'Cloud Sea Tea Circle',
        emblem: '🍵',
        bookTitle: 'Chronicles of Jade Peak',
        memberCount: 41,
        milestoneChapter: 1,
        myChapter: 1,
        joined: false,
        notes: [
          CircleNote(
            id: 'cn_4',
            author: 'Rin',
            chapterNumber: 1,
            text: 'Refreshing to read a xianxia opening that slows down and breathes.',
          ),
          CircleNote(
            id: 'cn_5',
            author: 'Samir',
            chapterNumber: 2,
            text: 'The storm metaphor in chapter 2 really hits hard.',
          ),
        ],
      ),
      LampCircle(
        id: 'circle_astrolabe',
        name: 'Midnight Observers',
        emblem: '🪐',
        bookTitle: 'The Brass Astrolabe',
        memberCount: 19,
        milestoneChapter: 1,
        myChapter: 1,
        joined: false,
        notes: [
          CircleNote(
            id: 'cn_6',
            author: 'Nadia',
            chapterNumber: 1,
            text: 'Love the six-second shadow gap hook—instantly reminded me of classic puzzle sci-fi.',
          ),
        ],
      ),
    ];
