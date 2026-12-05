import 'package:flutter/material.dart';
import 'store.dart';
import 'learning_resources.dart';
import 'learning_materials_admin.dart';
import 'map.dart';
import 'ui.dart';
import 'report_form.dart';
import 'review.dart';
import 'push.dart';
import 'wordmark_paths.dart';

const _navy = Color(0xff1b2e49);
const _toolbarInk = Color(0xff6c4f36);
const _placeholder = Color(0xFFAFC8D4);
const _archive = <Json>[
  {
    'title': 'BFAR and DENR expand Taal Lake fish kill monitoring',
    'publisher': 'Philippine News Agency',
    'place': 'Laurel, Agoncillo and Talisay, Batangas',
    'publishedAt': '2019-06-03T07:56:00Z',
    'url': 'https://www.pna.gov.ph/articles/1071326',
  },
  {
    'title': 'BFAR investigates sulfur upwelling after Taal Lake fish kill',
    'publisher': 'Philippine News Agency',
    'place': 'Talisay, Batangas',
    'publishedAt': '2019-01-31T07:48:00Z',
    'url': 'https://www.pna.gov.ph/articles/1060579',
  },
  {
    'title': 'BFAR relaunches coastal stewardship program in Lobo',
    'publisher': 'DA-BFAR',
    'place': 'Olo-olo, Lobo, Batangas',
    'publishedAt': '2026-06-03',
    'url':
        'https://www.bfar.da.gov.ph/2026/06/03/da-bfars-mmk-program-returns/',
  },
  {
    'title':
        'Oil spill bulletin: BFAR reports sampling results for western Batangas',
    'publisher': 'DA-BFAR',
    'place': 'Nasugbu, Lian and Calatagan',
    'publishedAt': '2024-08-14',
    'url':
        'https://www.bfar.da.gov.ph/2024/08/14/bataan-oil-spill-bulletin-no-04-series-of-2024/',
  },
  {
    'title': 'OCD: Batangas chemical spill now under control',
    'publisher': 'Philippine News Agency',
    'place': 'Bauan, Batangas',
    'publishedAt': '2023-11-08T02:30:00Z',
    'url': 'https://www.pna.gov.ph/articles/1213222',
  },
  {
    'title': 'DSWD extends aid to oil spill-affected residents of Batangas',
    'publisher': 'Philippine News Agency',
    'place': 'Isla Verde, Batangas City',
    'publishedAt': '2023-03-31T06:43:00Z',
    'url': 'https://www.pna.gov.ph/articles/1198639',
  },
  {
    'title':
        'Batangas fishers seek livelihood support as 2-month fishing ban nears',
    'publisher': 'INQUIRER.net',
    'coverage': 'Batangas',
    'imageUrl':
        'https://newsinfo.inquirer.net/files/2026/09/Batangas-map-filephoto-091122.jpg',
    'publishedAt': '2026-10-24T12:33:28Z',
    'url':
        'https://newsinfo.inquirer.net/2329282/batangas-fishers-seek-livelihood-support-as-2-month-fishing-ban-nears',
  },
  {
    'title': 'Missing fisherman in Batangas found dead',
    'publisher': 'INQUIRER.net',
    'coverage': 'Batangas',
    'imageUrl': 'https://newsinfo.inquirer.net/files/2026/09/1000027443.jpg',
    'publishedAt': '2026-09-17T15:54:25Z',
    'url':
        'https://newsinfo.inquirer.net/2306917/missing-fisherman-in-batangas-found-dead',
  },
];

class _HomeWordmark extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 468, size.height / 142);
    for (final shape in wordmarkShapes) {
      canvas.drawPath(shape.path, Paint()..color = shape.color);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HomeWordmark oldDelegate) => false;
}

class _StoryPhoto extends StatelessWidget {
  const _StoryPhoto(this.article);
  final Json article;
  Widget _publisherLogo() {
    final host = Uri.tryParse(article['url']?.toString() ?? '')?.host ?? '';
    final name = article['publisher']?.toString().trim() ?? '';
    final label = name.isEmpty ? host : name;
    final fallback = ColoredBox(
      color: _navy,
      child: Center(
        child: Text(
          label.isEmpty ? 'News' : label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
    if (host.isEmpty) return fallback;
    return ColoredBox(
      color: Colors.white,
      child: Image.network(
        Uri.https('www.google.com', '/s2/favicons', {
          'domain': host,
          'sz': '256',
        }).toString(),
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        semanticLabel: '$label logo',
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl =
        article['imageUrl'] ??
        _archive
            .where((a) => a['url'] == article['url'])
            .firstOrNull?['imageUrl'];
    final uri = Uri.tryParse(imageUrl?.toString() ?? '');
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty)
      return _publisherLogo();
    return Image.network(
      uri.toString(),
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _publisherLogo(),
    );
  }
}

class _StoryCard extends StatelessWidget {
  const _StoryCard(this.article, this.onOpen);
  final Json article;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) {
    final place = article['place'], coverage = article['coverage'];
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _StoryPhoto(article)),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article['title'],
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _navy,
                    ),
                  ),
                  Text(
                    [
                      article['publisher'],
                      if (article['publishedAt'] != null)
                        stamp(article['publishedAt']).split(' ').first,
                    ].join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                  if (place != null || coverage != null)
                    Text(
                      place?.toString() ?? 'Coverage · $coverage',
                      style: const TextStyle(fontSize: 12, color: _toolbarInk),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NewsPreview extends StatefulWidget {
  const _NewsPreview({
    super.key,
    required this.articles,
    required this.onOpen,
    required this.empty,
  });
  final List<Json> articles;
  final ValueChanged<Json> onOpen;
  final String empty;

  @override
  State<_NewsPreview> createState() => _NewsPreviewState();
}

class _NewsPreviewState extends State<_NewsPreview> {
  int page = 0;
  @override
  Widget build(BuildContext context) {
    final list = widget.articles;
    return SizedBox(
      height: 142 + MediaQuery.textScalerOf(context).scale(104),
      child: Material(
        color: _placeholder,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(26),
        child: list.isEmpty
            ? Center(child: Text(widget.empty))
            : Stack(
                children: [
                  PageView.builder(
                    itemCount: list.length,
                    onPageChanged: (i) => setState(() => page = i),
                    itemBuilder: (_, i) {
                      final a = list[i];
                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: list.length > 1 ? 18 : 0,
                        ),
                        child: _StoryCard(a, () => widget.onOpen(a)),
                      );
                    },
                  ),
                  if (list.length > 1)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 7,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < list.length; i++)
                            Container(
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i == page ? _navy : Colors.blueGrey,
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class Home extends StatefulWidget {
  final CoastStore d;
  const Home(this.d, {super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  bool enabled = false;
  final newsSearch = TextEditingController();
  String town = '';
  final placeSearch = TextEditingController();
  String? publisher;
  CoastStore get d => widget.d;
  String t(String f, String e) => d.t(f, e);
  @override
  void initState() {
    super.initState();
    enabled = d.prefs.getBool('push') ?? false;
    CoastPush.foreground.addListener(_notify);
    CoastPush.opened.addListener(_incoming);
    if (CoastPush.opened.value != null)
      WidgetsBinding.instance.addPostFrameCallback((_) => _incoming());
  }

  void _notify() {
    if (mounted) {
      notice(context, CoastPush.foreground.value ?? 'MINGWIT');
      d.refresh();
    }
  }

  void _incoming() {
    if (!mounted || CoastPush.opened.value == null) return;
    final id = CoastPush.opened.value;
    CoastPush.opened.value = null;
    d.refresh().then((_) {
      if (mounted) bulletins(id: id);
    });
  }

  @override
  void dispose() {
    placeSearch.dispose();
    newsSearch.dispose();
    CoastPush.foreground.removeListener(_notify);
    CoastPush.opened.removeListener(_incoming);
    super.dispose();
  }

  void details(Json r, {bool review = false, bool photo = false}) => open(
    context,
    ReviewPage(d, r, allowReview: review, allowPhoto: photo || review),
  );
  @override
  Widget build(BuildContext c) {
    final items = [
      (Icons.home_outlined, t('Bahay', 'Home')),
      (Icons.assignment_outlined, t('Ulat', 'Report')),
      (Icons.newspaper_outlined, t('Balita', 'News')),
      (Icons.menu_book_outlined, t('Gabay', 'Learn')),
      (Icons.person_outline, t('Profile', 'Profile')),
    ];
    return Scaffold(
      backgroundColor: sand,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/gradient_background.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 9, 12, 4),
                    child: Row(
                      children: [
                        Semantics(
                          label: 'MINGWIT',
                          image: true,
                          child: CustomPaint(
                            size: const Size(112, 34),
                            painter: _HomeWordmark(),
                          ),
                        ),
                        const Spacer(),
                        if (d.demo) pill('Demo'),
                        IconButton(
                          tooltip: t('Mga abiso', 'Advisories'),
                          icon: const Icon(
                            Icons.notifications_rounded,
                            color: _toolbarInk,
                          ),
                          onPressed: () => bulletins(),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: d.refresh,
                      child: ListView(
                        key: ValueKey(tab),
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(18, 4, 18, 14),
                        children: [
                          if (d.offline)
                            info(
                              '${t("Offline · Huling kopya", "Offline · Last saved copy")} · ${stamp(d.updated?.toIso8601String())}',
                              Icons.cloud_off,
                            ),
                          ...switch (tab) {
                            0 => dashboard(),
                            1 => reportList(),
                            2 => news(),
                            3 => learning(),
                            _ => profile(),
                          },
                        ],
                      ),
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: const Color(0xff8daed7),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Row(
                      children: [
                        for (final (i, item) in items.indexed)
                          Expanded(
                            child: Semantics(
                              button: true,
                              selected: tab == i,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(25),
                                onTap: () => setState(() => tab = i),
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minHeight: 53,
                                  ),
                                  decoration: BoxDecoration(
                                    color: tab == i ? sea : Colors.transparent,
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(item.$1, size: 21, color: _navy),
                                      Text(
                                        item.$2,
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: _navy,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Container(
                                        width: 4,
                                        height: 4,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: tab == i
                                              ? _navy
                                              : Colors.transparent,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> dashboard() {
    final query = placeSearch.text.trim().toLowerCase();
    final places = towns.keys.where(
      (name) => name.toLowerCase().contains(query),
    );
    final stories = {
      for (final a in [..._archive, ...d.articles]) a['url']: a,
    }.values;
    final publishers = stories
        .map((a) => a['publisher'])
        .whereType<String>()
        .toSet();
    final activePublisher = publishers.contains(publisher) ? publisher : null;
    final now = DateTime.now().toUtc();
    final cutoff = now.subtract(const Duration(days: 7));
    final articles = [
      for (final a in stories)
        if (activePublisher == null || a['publisher'] == activePublisher)
          if (DateTime.tryParse(a['publishedAt']?.toString() ?? '')
              case final DateTime date)
            if (!date.isAfter(now)) (date, a),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    final latest = d.advisories
        .where((b) => b['withdrawnAt'] == null)
        .firstOrNull;
    return [
      TextField(
        controller: placeSearch,
        onChanged: (_) => setState(() {}),
        textInputAction: TextInputAction.search,
        decoration: _searchDecoration(
          t('Maghanap ng lugar sa baybayin...', 'Search coastal places...'),
          suffix: PopupMenuButton<String>(
            tooltip: t('Salain ayon sa pinagmulan', 'Filter by source'),
            icon: Icon(
              activePublisher == null ? Icons.tune : Icons.filter_alt,
              color: _toolbarInk,
            ),
            initialValue: activePublisher ?? '',
            onSelected: (value) =>
                setState(() => publisher = value.isEmpty ? null : value),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: '',
                child: Text(t('Lahat ng pinagmulan', 'All sources')),
              ),
              for (final name in publishers)
                PopupMenuItem(value: name, child: Text(name)),
            ],
          ),
        ),
      ),
      if (query.isNotEmpty && places.isEmpty)
        ListTile(
          title: Text(t('Walang tugmang lugar.', 'No matching coastal place.')),
        ),
      if (query.isNotEmpty)
        for (final place in places)
          ListTile(
            leading: const Icon(Icons.place_outlined),
            title: Text(place),
            onTap: () {
              FocusScope.of(context).unfocus();
              town = place;
              _openMap();
            },
          ),
      section(
        articles.isNotEmpty && articles.first.$1.isBefore(cutoff)
            ? t('Mula sa arkibo ng baybayin', 'From the coastal news archive')
            : t('Balitang baybayin', 'Coastal news'),
      ),
      _NewsPreview(
        key: ValueKey((activePublisher, articles.length)),
        articles: articles
            .where(
              (entry) =>
                  articles.first.$1.isBefore(cutoff) ||
                  !entry.$1.isBefore(cutoff),
            )
            .take(5)
            .map((entry) => entry.$2)
            .toList(),
        onOpen: article,
        empty: activePublisher != null
            ? t('Walang tugmang balita.', 'No matching news.')
            : t(
                'Walang balita sa nakaraang 7 araw.',
                'No news in the past 7 days.',
              ),
      ),
      TextButton(
        onPressed: () => setState(() {
          newsSearch.clear();
          tab = 2;
        }),
        child: Text(
          t('Tingnan ang ibang balita sa Batangas', 'See more Batangas news'),
        ),
      ),
      const SizedBox(height: 28),
      Material(
        color: _navy,
        borderRadius: BorderRadius.circular(32),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          textColor: Colors.white,
          iconColor: Colors.white,
          leading: const Icon(Icons.campaign_outlined, color: Colors.white),
          title: Text(t('Mga abiso', 'Advisories')),
          subtitle: latest == null
              ? Text(
                  t(
                    'Walang nakalistang abiso. Hindi pa matitiyak ang kalagayan ng tubig.',
                    'No advisory listed. Current water conditions are unknown.',
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      latest['title'],
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      [
                        latest['area'],
                        latest['sourceDate'],
                      ].whereType<String>().join(' · '),
                    ),
                    Text(
                      latest['body'],
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
          trailing: const Icon(Icons.chevron_right),
          onTap: latest == null
              ? () => bulletins()
              : () => _openAdvisory(latest),
        ),
      ),
      section(t('Mapa ng Baybayin', 'Coastal Map')),
      AspectRatio(
        aspectRatio: 0.92,
        child: Semantics(
          button: true,
          label: t('Buksan ang mapa ng Batangas', 'Open Batangas map'),
          child: GestureDetector(
            onTap: _openMap,
            behavior: HitTestBehavior.opaque,
            child: ExcludeSemantics(
              child: IgnorePointer(child: CoastMap(d, reports: d.markers)),
            ),
          ),
        ),
      ),
      section(t('Kalidad ng tubig sa Batangas', 'Water Quality')),
      card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'UP MSI · HABHub',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                fontFamily: 'Poppins',
              ),
            ),
            const SizedBox(height: 6),
            Text(
              t(
                'Walang lokal na sukat na makukuha rito. Hindi pa matitiyak ang kalagayan ng tubig.',
                'No local measurements available here. Current water conditions are unknown.',
              ),
            ),
            Wrap(
              children: [
                TextButton(
                  onPressed: () => link(context, habhub),
                  child: const Text('HABHub'),
                ),
                TextButton(
                  onPressed: () => link(context, bfar),
                  child: const Text('BFAR · Shellfish bulletins'),
                ),
              ],
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> learning() => [
    heading(t('Gabay sa baybayin', 'Coastal field guide')),
    section(t('Kalidad ng tubig', 'Water quality')),
    ..._guideContent(true),
    section(t('Mga sanggunian at gabay', 'Learning resources')),
    if (d.admin)
      FilledButton.icon(
        onPressed: () => open(context, LearningMaterialsAdminPage(d)),
        icon: const Icon(Icons.edit_note),
        label: Text(
          t('Pamahalaan ang mga materyales', 'Manage Learning Materials'),
        ),
      ),
    ..._guideContent(false),
  ];

  void _openMap() {
    open(
      context,
      ListenableBuilder(
        listenable: d,
        builder: (_, _) => StatefulBuilder(
          builder: (_, updateMap) => SheetPage(
            t('Mapa ng baybayin', 'Coastal map'),
            mapPage(updateMap),
          ),
        ),
      ),
    );
  }

  List<Widget> mapPage(StateSetter updateMap) {
    final rr = d.markers
        .where((e) => town.isEmpty || town == e['area'])
        .toList();
    return [
      DropdownButtonFormField(
        initialValue: town,
        isExpanded: true,
        decoration: InputDecoration(labelText: t('Lugar', 'Area')),
        items: [
          DropdownMenuItem(
            value: '',
            child: Text(t('Buong baybayin', 'All coastal towns')),
          ),
          for (final s in towns.keys)
            DropdownMenuItem(value: s, child: Text(s)),
        ],
        onChanged: (v) => updateMap(() => town = v ?? ''),
      ),
      const SizedBox(height: 12),
      CoastMap(
        d,
        key: ValueKey(town),
        focus: towns[town],
        reports: rr,
        detail: details,
      ),
      section(t('Mga sinuring ulat', 'Reviewed reports')),
      if (rr.isEmpty)
        info(
          t('Walang sinuring ulat dito.', 'No reviewed reports here.'),
          Icons.map_outlined,
        ),
      for (final r in rr) reportTile(r, d, () => details(r)),
    ];
  }

  List<Widget> reportList() {
    final rr = d.admin ? d.queue : d.mine;
    return [
      heading(
        d.admin
            ? t('Pila ng pagsusuri', 'Review queue')
            : t('Aking mga ulat', 'My reports'),
      ),
      FilledButton.icon(
        onPressed: () => open(context, ReportForm(d)),
        icon: const Icon(Icons.edit_note),
        label: Text(t('Bagong ulat o draft', 'New report or draft')),
      ),
      section(t('Mga ulat', 'Submissions')),
      if (rr.isEmpty)
        info(
          t('Wala pang naipadalang ulat.', 'No submissions yet.'),
          Icons.inbox_outlined,
        ),
      for (final r in rr)
        reportTile(r, d, () => details(r, review: d.admin, photo: true)),
    ];
  }

  InputDecoration _searchDecoration(String hint, {Widget? suffix}) =>
      InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        border: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(28)),
          borderSide: BorderSide.none,
        ),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 8),
        prefixIcon: const Icon(Icons.search, color: _toolbarInk),
        suffixIcon: suffix,
      );

  List<Widget> news() {
    final terms = newsSearch.text
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'\bfish[ -]?kills?\b'), 'fish kill')
        .split(RegExp(r'\s+'));
    final list =
        ({
            for (final a in [..._archive, ...d.articles]) a['url']: a,
          }.values.where((article) {
            final text = ['title', 'publisher', 'place', 'coverage']
                .map((key) => article[key] ?? '')
                .join(' ')
                .toLowerCase()
                .replaceAll(RegExp(r'\bfish[ -]?kills?\b'), 'fish kill');
            return terms.every(text.contains);
          }).toList()
          ..sort(
            (a, b) => (b['publishedAt'] ?? '').toString().compareTo(
              (a['publishedAt'] ?? '').toString(),
            ),
          ));
    return [
      heading(t('Balitang baybayin', 'Coastal news')),
      TextField(
        controller: newsSearch,
        onChanged: (_) => setState(() {}),
        textInputAction: TextInputAction.search,
        decoration: _searchDecoration(
          t(
            'Maghanap ng balita, lugar o pinagmulan...',
            'Search news, places or sources...',
          ),
          suffix: newsSearch.text.isEmpty
              ? null
              : IconButton(
                  tooltip: t('Burahin ang paghahanap', 'Clear search'),
                  icon: const Icon(Icons.clear),
                  onPressed: () => setState(newsSearch.clear),
                ),
        ),
      ),
      const SizedBox(height: 14),
      section(t('Arkibo ng balita sa Batangas', 'Batangas news archive')),
      if (!d.demo && d.newsState != 'READY')
        info(
          t('Hindi pa makuha ang bagong balita.', 'Fresh news is unavailable.'),
          Icons.sync_problem,
        ),
      if (list.isEmpty)
        info(
          t('Walang tugmang balita.', 'No matching news.'),
          Icons.article_outlined,
        ),
      for (final a in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SizedBox(
            height: 142 + MediaQuery.textScalerOf(context).scale(104),
            child: _StoryCard(a, () => article(a)),
          ),
        ),
    ];
  }

  void article(Json a) {
    d.readArticle(a);
    open(
      context,
      SheetPage(t('Artikulo', 'Article'), [
        SizedBox(height: 180, child: _StoryPhoto(a)),
        pill(a['publisher']),
        heading(a['title']),
        if (a['publishedAt'] != null) Text(stamp(a['publishedAt'])),
        if (a['place'] != null || a['coverage'] != null)
          Text(a['place'] ?? 'Coverage · ${a["coverage"]}'),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => link(context, a['url']),
          icon: const Icon(Icons.open_in_new),
          label: Text(t('Basahin sa pinagmulan', 'Read at the source')),
        ),
      ]),
    );
  }

  void _openAdvisory(Json advisory) {
    open(
      context,
      ListenableBuilder(
        listenable: d,
        builder: (_, _) {
          final current = d.advisories
              .where((b) => b['id'] == advisory['id'])
              .firstOrNull;
          return SheetPage(t('Abiso', 'Advisory'), [
            if (current != null)
              bulletinCard(current)
            else
              Text(
                t(
                  'Hindi na makuha ang abiso.',
                  'This advisory is no longer available.',
                ),
              ),
          ]);
        },
      ),
    );
  }

  void bulletins({String? id}) {
    open(
      context,
      ListenableBuilder(
        listenable: d,
        builder: (c, _) {
          final current = d.advisories
              .where((b) => b['withdrawnAt'] == null)
              .toList();

          final archived = d.advisories
              .where((b) => b['withdrawnAt'] != null)
              .toList();

          return SheetPage(t('Mga abiso', 'Advisories'), [
            if (d.admin)
              FilledButton.icon(
                onPressed: () => open(c, PublishPage(d)),
                icon: const Icon(Icons.add),
                label: Text(t('Lumikha ng abiso', 'Create advisory')),
              ),
            const SizedBox(height: 12),

            section(t('Mga kasalukuyang abiso', 'Current Advisories')),
            if (current.isEmpty)
              info(
                t(
                  'Walang kasalukuyang abiso.',
                  'No current advisories listed.',
                ),
                Icons.campaign_outlined,
              ),
            for (final b in current)
              bulletinCard(b, highlight: b['id'].toString() == id),

            const SizedBox(height: 24),

            section(t('Naka-archive na mga abiso', 'Advisory Archive')),
            if (archived.isEmpty)
              info(
                t(
                  'Wala pang naka-archive na abiso.',
                  'No archived advisories yet.',
                ),
                Icons.archive_outlined,
              ),
            for (final b in archived)
              bulletinCard(b, highlight: b['id'].toString() == id),
            const SizedBox(height: 24),

            section(t('HAB Monitoring Updates', 'HAB Monitoring Updates')),

            info(
              t(
                'Mga obserbasyon para sa pagsubaybay ng harmful algal blooms (HAB). Hindi ito deklarasyon ng shellfish-collection ban o closure.',
                'Observations for harmful algal bloom (HAB) monitoring. These are not declarations of shellfish-collection bans or closures.',
              ),
              Icons.info_outline,
            ),

            if (d.monitoring.isEmpty)
              info(
                t(
                  'Walang available na monitoring updates.',
                  'No monitoring updates available.',
                ),
                Icons.water_drop_outlined,
              ),

            for (final m in d.monitoring) monitoringCard(m),
          ]);
        },
      ),
    );
  }

  Widget monitoringCard(Json b) => card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        pill('HAB Monitoring · ${b['area'] ?? 'Monitoring area'}'),
        section(b['title']?.toString() ?? 'HAB Monitoring Update'),
        Text(b['body']?.toString() ?? ''),
        Text(
          '${t("Petsa ng monitoring", "Monitoring date")} · ${b["sourceDate"] ?? "—"}',
        ),
        TextButton(
          onPressed: b['source'] == null
              ? null
              : () => link(context, b['source']),
          child: Text(t('Buksan ang sanggunian', 'Open source')),
        ),
      ],
    ),
  );

  Widget bulletinCard(Json b, {bool highlight = false}) => card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        pill(b['withdrawnAt'] != null ? t('Binawi', 'Withdrawn') : b['area']),
        section(b['title']),
        Text(b['body']),
        Text('${t("Petsa ng bulletin", "Bulletin date")} · ${b["sourceDate"]}'),
        TextButton(
          onPressed: () => link(context, b['source']),
          child: Text(t('Basahin ang sanggunian', 'Open official source')),
        ),
        if (d.admin &&
            b['withdrawnAt'] == null &&
            !(b['id'] is num && b['id'] < 0))
          TextButton(
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: Text(
                    t('Bawiin ang abiso?', 'Withdraw this advisory?'),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: Text(t('Bumalik', 'Cancel')),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: Text(t('Bawiin', 'Withdraw')),
                    ),
                  ],
                ),
              );
              if (ok == true) {
                try {
                  await d.withdraw(b);
                } catch (e) {
                  if (mounted) notice(context, e.toString());
                }
              }
            },
            child: Text(t('Bawiin ang abiso', 'Withdraw advisory')),
          ),
      ],
    ),
    color: highlight ? sand : Colors.white,
  );
  List<Widget> profile() => [
    heading(t('Aking account', 'My account')),
    card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          pill(
            d.admin ? t('Tagasuri', 'Reviewer') : t('Mangingisda', 'Fisher'),
          ),
          const SizedBox(height: 8),
          Text(d.email, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    ),
    section(t('Mga setting', 'Settings')),
    card(
      Column(
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('English'),
            subtitle: const Text('Filipino / English'),
            value: d.en,
            onChanged: d.language,
          ),
          const Divider(height: 1),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(t('Push na abiso', 'Push advisories')),
            subtitle: Text(
              d.demo || !CoastPush.configured
                  ? t(
                      'Kailangan ng live Firebase setup',
                      'Requires live Firebase setup',
                    )
                  : t(
                      'Mga pampublikong abiso sa Batangas',
                      'Public Batangas advisories',
                    ),
            ),
            value: enabled && !d.demo && CoastPush.configured,
            onChanged: d.demo || !CoastPush.configured
                ? null
                : (v) async {
                    try {
                      final ok = await CoastPush.toggle(v);
                      await d.prefs.setBool('push', ok);
                      if (mounted) {
                        setState(() => enabled = ok);
                        if (v && !ok)
                          notice(
                            context,
                            t(
                              'Suriin ang pahintulot.',
                              'Check notification permission.',
                            ),
                          );
                      }
                    } catch (e) {
                      if (mounted) notice(context, e.toString());
                    }
                  },
          ),
        ],
      ),
    ),
    card(
      Column(
        children: [
          tile(
            t('Kalidad ng tubig', 'Water quality'),
            Icons.water_drop_outlined,
            () => learn(true),
          ),
          tile(
            t('Mga gabay', 'Learning resources'),
            Icons.menu_book_outlined,
            () => learn(false),
          ),
          tile(
            t('Kredito sa larawan', 'Photo credit'),
            Icons.photo_outlined,
            () => open(
              context,
              SheetPage('Anilao · Herncar', [
                const Text(
                  'Anilao (2012). Photo by Herncar, resized and cropped for display.',
                ),
                TextButton(
                  onPressed: () => link(
                    context,
                    'https://commons.wikimedia.org/wiki/File:Anilao.jpg',
                  ),
                  child: const Text('Wikimedia Commons'),
                ),
                TextButton(
                  onPressed: () => link(
                    context,
                    'https://creativecommons.org/licenses/by-sa/3.0/',
                  ),
                  child: const Text('CC BY-SA 3.0'),
                ),
              ]),
            ),
          ),
        ],
      ),
    ),
    OutlinedButton(
      onPressed: d.leave,
      child: Text(t('Mag-sign out', 'Sign out')),
    ),
  ];
  void learn(bool water) {
    open(
      context,
      SheetPage(
        water
            ? t('Kalidad ng tubig', 'Water quality')
            : t('Gabay sa baybayin', 'Coastal field guide'),
        _guideContent(water),
      ),
    );
  }

  List<Widget> _guideContent(bool water) {
    if (!water) return learningResources(context, d.en);
    final entries = [
      [
        'Dissolved oxygen · mg/L',
        t(
          'Oksihenong nakatunaw sa tubig na magagamit ng mga organismo.',
          'Oxygen dissolved in water and available to aquatic organisms.',
        ),
      ],
      [
        t('Temperatura · °C', 'Temperature · °C'),
        t(
          'Init ng tubig sa lugar at oras ng sampling.',
          'How warm the water was at the sampling location and time.',
        ),
      ],
      [
        'pH',
        t(
          'Sukat ng pagkaasido o pagkaalkalina.',
          'A measure of acidity or alkalinity.',
        ),
      ],
      [
        t('Kaalatan · ppt', 'Salinity · ppt'),
        t(
          'Dami ng natunaw na asin. Sundin ang unit sa orihinal na tala.',
          'Amount of dissolved salts. Keep the units from the original record.',
        ),
      ],
    ];
    return [
      info(
        t(
          'Gabay sa pag-aaral. Walang live na sukat dito.',
          'Educational reference. No live reading here.',
        ),
        Icons.info_outline,
      ),
      LayoutBuilder(
        builder: (_, constraints) => Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final e in entries)
              SizedBox(
                width: (constraints.maxWidth - 10) / 2,
                child: FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: _navy,
                    minimumSize: const Size(0, 76),
                    padding: const EdgeInsets.all(12),
                    side: const BorderSide(color: _placeholder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: () =>
                      open(context, SheetPage(e[0], [card(Text(e[1]))])),
                  child: Text(
                    e[0],
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
          ],
        ),
      ),
      TextButton(
        onPressed: () => link(context, usgs),
        child: const Text('USGS · Water Science School'),
      ),
    ];
  }
}
