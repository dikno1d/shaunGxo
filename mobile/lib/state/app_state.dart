import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api.dart';
import '../core/data.dart';

class AppState extends ChangeNotifier {
  final ApiClient api = ApiClient();

  SharedPreferences? _prefs;
  bool booted = false;
  bool busy = false;
  String? token;
  String? error;
  String? notice;

  Map<String, dynamic> user = {};
  Map<String, dynamic> summary = {};
  Map<String, dynamic> config = {};
  Map<String, dynamic> kyc = {};

  List<Map<String, dynamic>> actions = [];
  List<Map<String, dynamic>> ledger = [];
  List<Map<String, dynamic>> listings = [];
  List<Map<String, dynamic>> projects = [];
  List<Map<String, dynamic>> community = [];
  List<String> communityTags = const [
    'general',
    'commute',
    'refill',
    'repair',
    'recycle',
    'food',
    'energy',
    'hazard',
    'restoration',
    'market',
  ];

  Map<String, dynamic> adminStats = {};
  Map<String, dynamic> tokenFlow = {};
  Map<String, dynamic> signups = {};
  List<Map<String, dynamic>> adminKyc = [];
  List<Map<String, dynamic>> adminUsers = [];
  List<Map<String, dynamic>> adminActions = [];
  List<Map<String, dynamic>> adminListings = [];

  ThemeMode themeMode = ThemeMode.system;

  bool get loggedIn => (token ?? '').isNotEmpty && user.isNotEmpty;
  bool get isAdmin => strOf(user['role']) == 'admin';
  String get userName => strOf(user['name'], 'Member');
  String get firstName => userName.split(' ').first;
  double get balance =>
      numOf(user['vicsBalance'] ?? summary['user']?['vicsBalance']);
  int get trust =>
      intOf(user['trustScore'] ?? summary['user']?['trustScore'], 50);
  String get kycStatus =>
      strOf(user['kycStatus'] ?? kyc['kycStatus'], 'unverified');
  String get role => strOf(user['role'], 'user');
  int get pendingKycCount => intOf(asMap(adminStats['kyc'])['pending']);
  int get pendingActionCount => intOf(asMap(adminStats['actions'])['pending']);

  void clearMessages() {
    error = null;
    notice = null;
  }

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    token = _prefs?.getString('token');
    final savedTheme = _prefs?.getString('themeMode');
    themeMode = switch (savedTheme) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.light,
    };
    if ((token ?? '').isNotEmpty) {
      api.token = token;
      try {
        await _loadMe();
        await refreshAll();
      } catch (_) {
        await _clearSession();
      }
    }
    booted = true;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final data = asMap(
        await api.post(
          '/api/auth/login',
          auth: false,
          body: {'email': email.trim(), 'password': password},
        ),
      );
      final profile = asMap(data['user']);
      if (strOf(profile['role']) != 'user') {
        token = null;
        user = {};
        api.token = null;
        await _prefs?.remove('token');
        error =
            'Only member accounts can sign in here. Organisation admins use the web control room at ${ApiClient.renderBaseUrl}';
        busy = false;
        notifyListeners();
        return false;
      }
      token = strOf(data['token']);
      user = profile;
      api.token = token;
      await _prefs?.setString('token', token ?? '');
      await refreshAll();
      busy = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      error = e.message;
      busy = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register(String name, String email, String password) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final data = asMap(
        await api.post(
          '/api/auth/register',
          auth: false,
          body: {
            'name': name.trim(),
            'email': email.trim(),
            'password': password,
            'source': 'flutter',
          },
        ),
      );
      final profile = asMap(data['user']);
      if (strOf(profile['role']) != 'user') {
        error = 'Only member accounts can sign in here.';
        busy = false;
        notifyListeners();
        return false;
      }
      token = strOf(data['token']);
      user = profile;
      api.token = token;
      await _prefs?.setString('token', token ?? '');
      await refreshAll();
      busy = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      error = e.message;
      busy = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _clearSession();
    notice = 'Signed out.';
    notifyListeners();
  }

  Future<void> _clearSession() async {
    token = null;
    api.token = null;
    user = {};
    summary = {};
    actions = [];
    ledger = [];
    listings = [];
    projects = [];
    community = [];
    adminStats = {};
    adminKyc = [];
    adminUsers = [];
    adminActions = [];
    adminListings = [];
    tokenFlow = {};
    signups = {};
    await _prefs?.remove('token');
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    await _prefs?.setString('themeMode', switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      _ => 'system',
    });
    notifyListeners();
  }

  Future<void> _loadMe() async {
    final data = asMap(await api.get('/api/auth/me'));
    user = asMap(data['user']);
  }

  Future<void> refreshAll() async {
    busy = true;
    notifyListeners();
    await Future.wait([
      loadConfig(),
      loadSummary(),
      loadActions(),
      loadLedger(),
      loadListings(),
      loadProjects(),
      loadCommunity(),
      loadKyc(),
    ]);
    busy = false;
    notifyListeners();
  }

  Future<void> loadConfig() async {
    try {
      config = asMap(await api.get('/api/auth/config', auth: false));
    } on ApiException catch (e) {
      error = e.message;
    }
  }

  Future<void> loadSummary() async {
    try {
      summary = asMap(await api.get('/api/users/me/summary'));
      final u = asMap(summary['user']);
      if (u.isNotEmpty) user = {...user, ...u};
    } on ApiException catch (e) {
      error = e.message;
    }
  }

  Future<void> loadActions() async {
    try {
      actions = asList(asMap(await api.get('/api/actions/mine'))['actions']);
    } on ApiException catch (e) {
      error = e.message;
    }
  }

  Future<void> loadLedger() async {
    try {
      final data = asMap(await api.get('/api/users/me/ledger'));
      ledger = asList(data['ledger']);
      if (data['balance'] != null) {
        user = {...user, 'vicsBalance': data['balance']};
      }
    } on ApiException catch (e) {
      error = e.message;
    }
  }

  Future<void> loadListings({String? category}) async {
    try {
      listings = asList(
        asMap(
          await api.get(
            '/api/marketplace',
            query: category == null || category == 'All'
                ? null
                : {'category': category},
          ),
        )['listings'],
      );
    } on ApiException catch (e) {
      error = e.message;
    }
  }

  Future<void> loadProjects() async {
    try {
      projects = asList(asMap(await api.get('/api/projects'))['projects']);
    } on ApiException catch (e) {
      error = e.message;
    }
  }

  Future<void> loadCommunity({String? tag, String sort = 'new'}) async {
    try {
      final data = asMap(
        await api.get(
          '/api/community',
          query: {if (tag != null && tag != 'all') 'tag': tag, 'sort': sort},
        ),
      );
      community = asList(data['posts']);
      final tags = data['tags'];
      if (tags is List) communityTags = tags.map((e) => e.toString()).toList();
    } on ApiException catch (e) {
      error = e.message;
    }
  }

  Future<void> loadKyc() async {
    try {
      kyc = asMap(await api.get('/api/kyc/me'));
    } on ApiException catch (e) {
      error = e.message;
    }
  }

  Future<Map<String, dynamic>?> submitAction(Map<String, dynamic> body) async {
    return _mutate(() async {
      final data = asMap(await api.post('/api/actions', body: body));
      await loadSummary();
      await loadActions();
      await loadLedger();
      return data;
    });
  }

  Future<Map<String, dynamic>?> createPost(String body, String tag) async {
    return _mutate(() async {
      final data = asMap(
        await api.post('/api/community', body: {'body': body, 'tag': tag}),
      );
      await loadCommunity();
      return asMap(data['post']);
    });
  }

  Future<bool> likePost(String id) async {
    try {
      final data = asMap(await api.post('/api/community/$id/like'));
      final post = asMap(data['post']);
      _replaceCommunity(post);
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      error = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> commentPost(String id, String body) async {
    try {
      final data = asMap(
        await api.post('/api/community/$id/comments', body: {'body': body}),
      );
      _replaceCommunity(asMap(data['post']));
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      error = e.message;
      notifyListeners();
      return false;
    }
  }

  void _replaceCommunity(Map<String, dynamic> post) {
    final idx = community.indexWhere((p) => p['id'] == post['id']);
    if (idx >= 0) {
      community[idx] = post;
    } else if (post.isNotEmpty) {
      community.insert(0, post);
    }
  }

  Future<bool> deletePost(String id) async {
    try {
      await api.delete('/api/community/$id');
      community.removeWhere((p) => p['id'] == id);
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      error = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> redeem(String type, double amount, {String note = ''}) async {
    return await _mutateBool(() async {
      await api.post(
        '/api/users/me/redeem',
        body: {'type': type, 'amount': amount, 'note': note},
      );
      await loadSummary();
      await loadLedger();
      return true;
    });
  }

  Future<bool> allocate(String projectId, double amount) async {
    return await _mutateBool(() async {
      await api.post(
        '/api/projects/$projectId/allocate',
        body: {'amount': amount},
      );
      await loadSummary();
      await loadLedger();
      await loadProjects();
      return true;
    });
  }

  Future<bool> buyListing(String id) async {
    return await _mutateBool(() async {
      await api.post('/api/marketplace/$id/buy');
      await loadListings();
      await loadSummary();
      await loadLedger();
      return true;
    });
  }

  Future<bool> createListing(Map<String, dynamic> body) async {
    return await _mutateBool(() async {
      await api.post('/api/marketplace', body: body);
      await loadListings();
      return true;
    });
  }

  Future<bool> updateProfile({String? name, String? phone}) async {
    return await _mutateBool(() async {
      await api.patch('/api/users/me', body: {'name': ?name, 'phone': ?phone});
      await _loadMe();
      return true;
    });
  }

  Future<Map<String, dynamic>?> submitKyc(Map<String, dynamic> body) async {
    return _mutate(() async {
      final data = asMap(await api.post('/api/kyc', body: body));
      await loadKyc();
      await _loadMe();
      return data;
    });
  }

  Future<bool> loadAdminDashboard() async {
    busy = true;
    notifyListeners();
    try {
      final results = await Future.wait([
        api.get('/api/admin/stats'),
        api.get('/api/admin/kyc', query: {'status': 'pending'}),
        api.get('/api/admin/actions', query: {'status': 'pending'}),
        api.get('/api/admin/signups', query: {'days': '30'}),
        api.get('/api/admin/token-flow', query: {'days': '30'}),
        api.get('/api/admin/products'),
        api.get('/api/admin/users'),
      ]);
      adminStats = asMap(results[0]);
      adminKyc = asList(asMap(results[1])['kyc']);
      adminActions = asList(asMap(results[2])['actions']);
      signups = asMap(results[3]);
      tokenFlow = asMap(results[4]);
      adminListings = asList(asMap(results[5])['listings']);
      adminUsers = asList(asMap(results[6])['users']);
      busy = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      error = e.message;
      busy = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> loadAdminKyc({String status = 'pending'}) async {
    try {
      adminKyc = asList(
        asMap(
          await api.get('/api/admin/kyc', query: {'status': status}),
        )['kyc'],
      );
      notifyListeners();
    } on ApiException catch (e) {
      error = e.message;
      notifyListeners();
    }
  }

  Future<bool> decideKyc(String id, bool approve, {String note = ''}) async {
    return await _mutateBool(() async {
      await api.post(
        '/api/admin/kyc/$id/${approve ? 'approve' : 'reject'}',
        body: {'note': note},
      );
      await loadAdminKyc();
      await loadAdminDashboard();
      return true;
    });
  }

  Future<void> loadAdminActions({String status = 'pending'}) async {
    try {
      adminActions = asList(
        asMap(
          await api.get('/api/admin/actions', query: {'status': status}),
        )['actions'],
      );
      notifyListeners();
    } on ApiException catch (e) {
      error = e.message;
      notifyListeners();
    }
  }

  Future<bool> approveAction(
    String id, {
    double? vics,
    double? co2eKg,
    String note = '',
  }) async {
    return await _mutateBool(() async {
      await api.post(
        '/api/admin/actions/$id/approve',
        body: {
          'vics': ?vics,
          'co2eKg': ?co2eKg,
          if (note.isNotEmpty) 'note': note,
        },
      );
      await loadAdminActions();
      await loadAdminDashboard();
      return true;
    });
  }

  Future<bool> rejectAction(String id, {String note = ''}) async {
    return await _mutateBool(() async {
      await api.post('/api/admin/actions/$id/reject', body: {'note': note});
      await loadAdminActions();
      await loadAdminDashboard();
      return true;
    });
  }

  Future<void> loadAdminUsers({String search = '', String status = ''}) async {
    try {
      adminUsers = asList(
        asMap(
          await api.get(
            '/api/admin/users',
            query: {
              if (search.isNotEmpty) 'search': search,
              if (status.isNotEmpty) 'status': status,
            },
          ),
        )['users'],
      );
      notifyListeners();
    } on ApiException catch (e) {
      error = e.message;
      notifyListeners();
    }
  }

  Future<bool> updateAdminUser(String id, Map<String, dynamic> body) async {
    return await _mutateBool(() async {
      await api.patch('/api/admin/users/$id', body: body);
      await loadAdminUsers();
      await loadAdminDashboard();
      return true;
    });
  }

  Future<bool> loadTokenFlow({int days = 30}) async {
    return await _mutateBool(() async {
      tokenFlow = asMap(
        await api.get('/api/admin/token-flow', query: {'days': '$days'}),
      );
      return true;
    });
  }

  Future<bool> loadSignups({int days = 30}) async {
    return await _mutateBool(() async {
      signups = asMap(
        await api.get('/api/admin/signups', query: {'days': '$days'}),
      );
      return true;
    });
  }

  Future<void> loadAdminListings() async {
    try {
      adminListings = asList(
        asMap(await api.get('/api/admin/products'))['listings'],
      );
      notifyListeners();
    } on ApiException catch (e) {
      error = e.message;
      notifyListeners();
    }
  }

  Future<bool> updateAdminListing(String id, Map<String, dynamic> body) async {
    return await _mutateBool(() async {
      await api.patch('/api/admin/products/$id', body: body);
      await loadAdminListings();
      await loadListings();
      return true;
    });
  }

  Future<bool> deleteListing(String id) async {
    return await _mutateBool(() async {
      await api.delete('/api/marketplace/$id');
      await loadAdminListings();
      await loadListings();
      return true;
    });
  }

  Future<Map<String, dynamic>?> _mutate(
    Future<Map<String, dynamic>> Function() run,
  ) async {
    busy = true;
    error = null;
    notice = null;
    notifyListeners();
    try {
      final result = await run();
      busy = false;
      notifyListeners();
      return result;
    } on ApiException catch (e) {
      error = e.message;
      busy = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> _mutateBool(Future<bool> Function() run) async {
    final result = await _mutate(() async => {'ok': await run()});
    return result != null;
  }
}
