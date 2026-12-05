import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:uuid/uuid.dart';

typedef Json = Map<String, dynamic>;
final _newsPlace = RegExp(
  r'\b(Batangas|Nasugbu|Calatagan|Tingloy|Taal Lake|Lake Taal|Balayan Bay)\b',
  caseSensitive: false,
);
List<Json> _localNews(dynamic items) => rows(items)
    .where(
      (a) =>
          a['batangasMatched'] == true ||
          _newsPlace.hasMatch("${a['title']} ${a['place'] ?? ''}"),
    )
    .toList();
const towns = <String, LatLng>{
  'Mabini': LatLng(13.7576, 120.927),
  'Tingloy': LatLng(13.66, 120.87),
  'Bauan': LatLng(13.789, 121.002),
  'Batangas City': LatLng(13.751, 121.041),
  'San Juan': LatLng(13.677, 121.398),
  'Lobo': LatLng(13.644, 121.217),
  'Lian': LatLng(13.953, 120.627),
  'Nasugbu': LatLng(14.073, 120.628),
  'Calatagan': LatLng(13.833, 120.626),
  'Balayan': LatLng(13.939, 120.728),
  'Calaca': LatLng(13.925, 120.814),
  'Lemery': LatLng(13.880, 120.909),
  'Taal': LatLng(13.867, 120.915),
  'San Luis': LatLng(13.820, 120.932),
  'San Pascual': LatLng(13.794, 121.026),
};
const hazards = {
  'RED_TIDE': ['Posibleng red tide', 'Possible red tide'],
  'WATER_POLLUTION': ['Polusyon sa tubig', 'Water pollution'],
  'ILLEGAL_FISHING': ['Ilegal na pangingisda', 'Illegal fishing'],
  'COASTAL_EROSION': ['Pagguho ng baybayin', 'Coastal erosion'],
  'OIL_SPILL': ['Tagas ng langis', 'Oil spill'],
  'OTHER': ['Iba pa', 'Other hazard'],
};
const states = {
  'PENDING_REVIEW': ['Naghihintay ng pagsusuri', 'Pending review'],
  'REVIEWED': ['Sinuri ng admin', 'Admin reviewed'],
  'OFFICIAL_SOURCE': ['May opisyal na sanggunian', 'Official source attached'],
  'DISMISSED': ['Isinara', 'Dismissed'],
};
const bfar = 'https://www.bfar.da.gov.ph/bulletins/',
    habhub = 'https://habhub.philhabs.net/',
    usgs =
        'https://www.usgs.gov/water-science-school/science/water-properties-information-topic';
List<Json> rows(dynamic a) => [
  for (final r in a ?? []) Map<String, dynamic>.from(r),
];
bool official(String s) {
  final u = Uri.tryParse(s);
  return u != null &&
      u.scheme == 'https' &&
      u.userInfo.isEmpty &&
      (u.host.endsWith('.gov.ph') ||
          const {
            'habhub.philhabs.net',
            'www.bfar-frmdhabmonitoring.com.ph',
            'bfar-frmdhabmonitoring.com.ph',
          }.contains(u.host));
}

class ApiError implements Exception {
  final int code;
  final String reason;
  ApiError(this.code, this.reason);
  @override
  String toString() => reason;
}

class CoastStore extends ChangeNotifier {
  CoastStore(this.prefs, {FlutterSecureStorage? storage, http.Client? client})
    : vault = storage ?? const FlutterSecureStorage(),
      _client = client ?? http.Client();
  final SharedPreferences prefs;
  final FlutterSecureStorage vault;
  final http.Client _client;
  bool _authenticated = false;
  bool _demoMode = false;
  static String get _defaultBase {
    const configured = String.fromEnvironment('API_BASE_URL');
    if (configured.isNotEmpty) return configured;
    // Android Emulator maps this address to the development machine's loopback.
    if (kDebugMode &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }
    return '';
  }

  String base = _defaultBase,
      email = '',
      role = '',
      token = '',
      newsState = 'WAITING';
  bool en = false, offline = false;
  DateTime? updated;
  List<Json> markers = [],
      mine = [],
      queue = [],
      advisories = [],
      monitoring = [],
      articles = [],
      history = [],
      learningMaterials = [];
  bool get demo => _demoMode || base.isEmpty;
  bool get signed => _authenticated;
  bool get admin => role == 'ADMIN';
  String t(String fil, String english) => en ? english : fil;
  String category(String k) => hazards[k]?[en ? 1 : 0] ?? k;
  String status(String k) => states[k]?[en ? 1 : 0] ?? k;
  String get scope => '${Uri.encodeComponent(base)}/$email';
  Future<void> init() async {
    _clear();
    en = prefs.getBool('en') ?? false;
    final savedBase = prefs.getString('base')?.trim();
    if (savedBase != null && savedBase.isNotEmpty) base = savedBase;
    if (demo) return;
    final saved = await vault.read(key: 'session:$base');
    if (saved == null) return;
    try {
      final decoded = jsonDecode(saved);
      if (decoded is! Map ||
          decoded['token'] is! String ||
          (decoded['token'] as String).isEmpty) {
        throw const FormatException('Invalid stored session');
      }
      token = decoded['token'] as String;
    } on FormatException {
      await vault.delete(key: 'session:$base');
      _clear();
      return;
    }
    try {
      // The server validates the opaque bearer token and its expiry. Saved
      // email/role fields never establish authentication or authorization.
      final profile = await api('GET', '/auth/session');
      if (profile is! Map<String, dynamic> ||
          profile['email'] is! String ||
          !const ['COMMUNITY', 'ADMIN'].contains(profile['role'])) {
        throw const FormatException('Invalid session response');
      }
      _session({...profile, 'token': token});
      notifyListeners();
      unawaited(refresh());
    } on ApiError catch (e) {
      _clear();
      if (e.code != 401) rethrow;
    } catch (_) {
      _clear();
      // Preserve credentials on connectivity failures so retry can validate
      // them; never open an authenticated screen without server confirmation.
      rethrow;
    }
  }

  void _session(Json r) {
    email = r['email'];
    role = r['role'];
    token = r['token'] ?? '';
    _authenticated = true;
  }

  Future<void> language(bool value) async {
    en = value;
    if (demo && signed) _demo();
    notifyListeners();
    await prefs.setBool('en', en);
  }

  Future<dynamic> api(String method, String path, [Json? body]) async {
    final r = http.Request(method, Uri.parse('$base/api$path'));
    if (token.isNotEmpty) r.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      r.headers['Content-Type'] = 'application/json';
      r.body = jsonEncode(body);
    }
    final res = await http.Response.fromStream(
      await _client.send(r).timeout(const Duration(seconds: 15)),
    ).timeout(const Duration(seconds: 18));
    if (res.statusCode >= 400) {
      if (res.statusCode == 401 &&
          token.isNotEmpty &&
          r.headers['Authorization'] == 'Bearer $token' &&
          path != '/auth/login' &&
          path != '/auth/register') {
        final key = 'session:$base';
        _clear();
        notifyListeners();
        await vault.delete(key: key);
      }
      String msg = 'HTTP ${res.statusCode}';
      try {
        msg = jsonDecode(utf8.decode(res.bodyBytes))['message'] ?? msg;
      } catch (_) {}
      throw ApiError(res.statusCode, msg);
    }
    return res.bodyBytes.isEmpty
        ? null
        : jsonDecode(utf8.decode(res.bodyBytes));
  }

  Future<void> enter(
    String mail,
    String password, {
    bool register = false,
    String? firstName,
    String? lastName,
    String? municipality,
    String? barangay,
  }) async {
    if (demo) {
      throw StateError(
        t(
          'Hindi naka-configure ang server ng MINGWIT. Hindi makagawa o makapasok sa account.',
          'The MINGWIT server is not configured. Account sign-up and login are unavailable.',
        ),
      );
    } else {
      final body = <String, dynamic>{
        'email': mail.trim(),
        'password': password,
      };
      if (register) {
        if (firstName != null && firstName.isNotEmpty)
          body['firstName'] = firstName.trim();
        if (lastName != null && lastName.isNotEmpty)
          body['lastName'] = lastName.trim();
        if (municipality != null && municipality.isNotEmpty)
          body['municipality'] = municipality.trim();
        if (barangay != null && barangay.isNotEmpty)
          body['barangay'] = barangay.trim();
      }
      final r = await api(
        'POST',
        register ? '/auth/register' : '/auth/login',
        body,
      );
      await vault.write(key: 'session:$base', value: jsonEncode(r));
      _session(r);
    }
    notifyListeners();
    unawaited(refresh());
  }

  Future<void> leave() async {
    final oldBase = base, oldToken = token;
    _clear();
    notifyListeners();
    if (oldBase.isNotEmpty) {
      // Clear local credentials immediately, even if remote revocation fails.
      await vault.delete(key: 'session:$oldBase');
      try {
        await _client
            .post(
              Uri.parse('$oldBase/api/auth/logout'),
              headers: {'Authorization': 'Bearer $oldToken'},
            )
            .timeout(const Duration(seconds: 15));
      } catch (_) {}
    }
  }

  void enterDemo({bool reviewer = false}) {
    if (!reviewer) {
      throw StateError('Only Admin Demo is enabled.');
    }

    _demoMode = true;
    role = 'ADMIN';
    email = 'reviewer@demo.invalid';
    token = '';
    _authenticated = true;

    notifyListeners();
    unawaited(refresh());
  }

  void _clear() {
    _authenticated = false;
    _demoMode = false;
    role = '';
    email = '';
    token = '';
    markers = [];
    mine = [];
    queue = [];
    articles = [];
    advisories = [];
    monitoring = [];
    history = [];
    updated = null;
    offline = false;
  }

  List<Json> _reports() {
    final raw = prefs.getString('practice-reports');
    if (raw != null) return rows(jsonDecode(raw));
    return [
      for (final e in [
        ('example-a', 'WATER_POLLUTION', 'Mabini'),
        ('example-b', 'COASTAL_EROSION', 'Lobo'),
      ])
        {
          'id': e.$1,
          'hazard': e.$2,
          'area': e.$3,
          'lat': towns[e.$3]!.latitude,
          'lon': towns[e.$3]!.longitude,
          'observedAt': '2026-01-15T02:00:00Z',
          'description': 'Halimbawang obserbasyon / Practice observation',
          'status': 'REVIEWED',
          'priority': false,
          'hasPhoto': false,
          'version': 1,
          'owner': 'sample',
        },
    ];
  }

  void _demo() {
    final all = _reports();
    mine = all.where((e) => e['owner'] == email).toList();
    queue = admin
        ? [
            ...all.where((e) => e['priority'] == true),
            ...all.where((e) => e['priority'] != true),
          ]
        : [];
    markers = all
        .where((e) => ['REVIEWED', 'OFFICIAL_SOURCE'].contains(e['status']))
        .toList();
    advisories = rows(
      jsonDecode(prefs.getString('practice-advisories') ?? '[]'),
    );
    monitoring = [];
    newsState = 'DEMO';
    articles = [
      {
        'title': 'Tilapia worth P3M lost to fish kill in Taal Lake',
        'publisher': 'Philippine Daily Inquirer',
        'publishedAt': '2022-08-10T04:30:00+08:00',
        'place': 'Agoncillo, Batangas',
        'url':
            'https://newsinfo.inquirer.net/1643711/tilapia-worth-p3m-lost-to-fish-kill-in-taal-lake',
      },
    ];
  }

  Future<void> refresh() async {
    if (!signed) return;
    final requestToken = token, requestScope = scope;
    history = _localNews(jsonDecode(prefs.getString('history:$scope') ?? '[]'));
    if (demo) {
      _demo();
      offline = false;
      notifyListeners();
      return;
    }
    try {
      final all = await Future.wait([
        api('GET', '/map'),
        api('GET', '/reports/mine'),
        api('GET', '/advisories'),
        api('GET', '/monitoring'),
        api('GET', '/news'),
        if (admin) api('GET', '/admin/reports'),
      ]);
      if (!signed || token != requestToken || scope != requestScope) return;
      markers = rows(all[0]);
      mine = rows(all[1]);
      advisories = rows(all[2]);
      monitoring = rows(all[3]);
      articles = _localNews(all[4]['articles']);
      newsState = all[4]['state'];
      queue = admin ? rows(all[5]) : [];
      updated = DateTime.now().toUtc();
      offline = false;
      await prefs.setString(
        'public:$base',
        jsonEncode({
          'map': markers,
          'advisories': advisories,
          'monitoring': monitoring,
          'articles': articles,
          'at': updated!.toIso8601String(),
        }),
      );
    } catch (e) {
      if (!signed || token != requestToken || scope != requestScope) return;
      if (e is ApiError && e.code == 401) {
        await vault.delete(key: 'session:$base');
        _clear();
      } else {
        offline = true;
        final s = prefs.getString('public:$base');
        if (s != null) {
          final a = jsonDecode(s);
          markers = rows(a['map']);
          advisories = rows(a['advisories']);
          monitoring = rows(a['monitoring']);
          articles = _localNews(a['articles']);
          updated = DateTime.tryParse(a['at']);
        }
      }
    }
    notifyListeners();
  }

  Future<void> saveDraft(Json r) =>
      vault.write(key: 'draft:$scope', value: jsonEncode(r));
  Future<Json?> draft() async {
    final v = await vault.read(key: 'draft:$scope');
    return v == null ? null : Map<String, dynamic>.from(jsonDecode(v));
  }

  Future<void> submit(Json r) async {
    await saveDraft(r);
    if (demo) {
      final all = _reports();
      if (!all.any((e) => e['id'] == r['id'])) {
        final entry = {
          ...r,
          'owner': email,
          'status': 'PENDING_REVIEW',
          'version': 0,
          'priority': r['urgent'],
          'hasPhoto': r['photo'] != null,
        };
        for (final other in all) {
          if (other['owner'] == email ||
              other['status'] == 'DISMISSED' ||
              other['area'] != r['area'] ||
              other['hazard'] != r['hazard'])
            continue;
          final dt = DateTime.parse(
            r['observedAt'],
          ).difference(DateTime.parse(other['observedAt'])).abs();
          if (dt <= const Duration(hours: 24) &&
              const Distance().as(
                    LengthUnit.Kilometer,
                    LatLng(r['lat'], r['lon']),
                    LatLng(other['lat'], other['lon']),
                  ) <=
                  5) {
            other['priority'] = true;
            entry['priority'] = true;
          }
        }
        all.insert(0, entry);
        await prefs.setString('practice-reports', jsonEncode(all));
      }
    } else {
      await api('POST', '/reports', r);
    }
    await vault.delete(key: 'draft:$scope');
    await refresh();
  }

  Future<void> decide(Json r, Json decision) async {
    if (!admin) throw StateError('Admin role required');
    if (demo) {
      final all = _reports();
      final found = all.firstWhere((e) => e['id'] == r['id']);
      found.addAll(decision);
      found['version'] = r['version'] + 1;
      await prefs.setString('practice-reports', jsonEncode(all));
    } else {
      await api('PATCH', '/admin/reports/${r["id"]}', decision);
    }
    await refresh();
  }

  Future<Uint8List?> photo(Json r) async {
    if (demo) return r['photo'] == null ? null : base64Decode(r['photo']);
    final requestToken = token, requestBase = base;
    final v = await _client
        .get(
          Uri.parse('$base/api/reports/${r["id"]}/photo'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 15));
    if (v.statusCode == 401 && token == requestToken && base == requestBase) {
      final key = 'session:$base';
      _clear();
      notifyListeners();
      await vault.delete(key: key);
    }
    if (v.statusCode != 200)
      throw ApiError(v.statusCode, 'HTTP ${v.statusCode}');
    return v.bodyBytes;
  }

  Future<void> publish(Json data) async {
    if (!admin) throw StateError('Admin role required');
    if (demo) {
      advisories.insert(0, {
        ...data,
        'id': const Uuid().v4(),
        'publishedAt': DateTime.now().toUtc().toIso8601String(),
      });
      await prefs.setString('practice-advisories', jsonEncode(advisories));
    } else {
      await api('POST', '/admin/advisories', data);
    }
    await refresh();
  }

  Future<void> withdraw(Json b) async {
    if (!admin) throw StateError('Admin role required');
    if (demo) {
      b['withdrawnAt'] = DateTime.now().toUtc().toIso8601String();
      await prefs.setString('practice-advisories', jsonEncode(advisories));
    } else {
      await api('POST', '/admin/advisories/${b["id"]}/withdraw');
    }
    await refresh();
  }

  Future<void> loadLearningMaterials({bool includeUnpublished = false}) async {
    if (!signed) return;

    if (demo) {
      learningMaterials = [];
      notifyListeners();
      return;
    }

    final path = admin && includeUnpublished
        ? '/admin/learning-materials'
        : '/learning-materials';

    learningMaterials = rows(await api('GET', path));
    notifyListeners();
  }

  Future<void> saveLearningMaterial(Json data) async {
    if (!admin) throw StateError('Admin role required');
    if (demo) {
      throw StateError('Real admin login required to save materials.');
    }

    final id = data['id'];

    if (id == null) {
      await api('POST', '/admin/learning-materials', data);
    } else {
      await api('PUT', '/admin/learning-materials/$id', data);
    }

    await loadLearningMaterials(includeUnpublished: true);
  }

  Future<void> deleteLearningMaterial(String id) async {
    if (!admin) throw StateError('Admin role required');
    if (demo) {
      throw StateError('Real admin login required to delete materials.');
    }

    await api('DELETE', '/admin/learning-materials/$id');
    await loadLearningMaterials(includeUnpublished: true);
  }

  Future<void> readArticle(Json a) async {
    history.removeWhere((e) => e['url'] == a['url']);
    history.insert(0, a);
    history = history.take(40).toList();
    await prefs.setString('history:$scope', jsonEncode(history));
    notifyListeners();
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }
}
