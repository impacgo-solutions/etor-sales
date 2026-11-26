import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/integration_service.dart';
import '../data/models/app_notification.dart';
import '../data/models/integration.dart';
import '../data/models/lead.dart';
import '../data/models/media.dart';
import '../data/models/platform.dart';
import '../data/models/upload.dart';
import '../data/repository.dart';
import '../data/seed.dart';

enum LeadSort { newest, oldest, name, status }

/// Single source of truth for the app. Every mutation persists immediately.
class AppState extends ChangeNotifier {
  AppState(this._repo);

  final Repository _repo;
  final _uuid = const Uuid();
  final _rnd = Random();
  Timer? _ticker;

  List<Upload> uploads = [];
  List<Lead> leads = [];
  List<AppNotification> notifications = [];
  List<SocialAccount> accounts = [];
  List<MediaRef> recentMedia = [];
  late UserProfile profile;
  bool simulateLeads = true;

  /// Shell navigation (0 = Home, 1 = Leads).
  int tab = 0;

  /// Optional ad filter applied on the Leads tab (set from an upload card).
  String? leadsUploadFilter;

  /// Pipeline-stage filter on the Leads tab (empty = all stages).
  Set<LeadStatus> leadStatusFilter = {};

  /// Whether the first-run welcome tour has been completed.
  bool onboarded = false;

  void completeOnboarding() {
    onboarded = true;
    _repo.saveOnboarded(true);
    notifyListeners();
  }

  // ------------------------------------------------------------ integrations

  /// Company-managed ad integrations (masked hints only).
  late IntegrationConfig integrations;

  /// Admins manage Integrations; sales reps only see status.
  bool isAdmin = true;

  void setAdmin(bool v) {
    isAdmin = v;
    _repo.saveIsAdmin(v);
    notifyListeners();
  }

  /// Demo service until a Live server is configured, then real HTTPS calls.
  IntegrationService get integrationService {
    final ws = integrations.workspace;
    return ws.isLive
        ? HttpIntegrationService(baseUrl: ws.apiBaseUrl, workspaceId: ws.workspaceId)
        : DemoIntegrationService(ws.companyName);
  }

  void saveIntegrations() {
    _syncAccountsFromIntegrations();
    _repo.saveIntegrations(integrations);
    _repo.saveAccounts(accounts);
    notifyListeners();
  }

  /// Platform availability (Boost sheet, Profile) mirrors admin integrations.
  void _syncAccountsFromIntegrations() {
    final m = integrations.meta;
    final g = integrations.google;
    void set(AdPlatform p, bool on, String? handle) {
      final a = account(p);
      a.connected = on;
      if (handle != null) a.handle = handle;
      if (!accounts.contains(a)) accounts.add(a);
    }

    set(AdPlatform.facebook, m.isConnected, m.page?.name);
    set(AdPlatform.instagram, m.isConnected && m.instagram != null, m.instagram?.name);
    set(AdPlatform.youtube, g.isConnected, g.channel?.name);
  }

  IntegrationConfig _seedIntegrations() {
    final now = DateTime.now();
    return IntegrationConfig(
      workspace: WorkspaceConfig(companyName: profile.company),
      meta: MetaIntegration(
        status: IntegrationStatus.connected,
        appId: '1234567890123456',
        appSecretHint: 'a1b…9f2e',
        tokenHint: 'EAA…4f2a',
        adAccount: const RemoteAsset(id: 'act_1048576001', name: 'Etor Farms – Main', subtitle: 'act_1048576001 · INR'),
        page: const RemoteAsset(id: '112233445566', name: 'Etor Living Communities', subtitle: 'Facebook Page'),
        instagram: const RemoteAsset(id: '17841400000000001', name: '@etorfarms.official', subtitle: 'Business account'),
        verifyToken: CredentialRules.randomToken(),
        privacyPolicyUrl: 'https://etorfarms.in/privacy',
        connectedAt: now.subtract(const Duration(days: 30)),
        lastVerifiedAt: now.subtract(const Duration(hours: 3)),
        updatedBy: profile.name,
      ),
      google: GoogleIntegration(webhookKey: CredentialRules.randomToken(24)),
    );
  }

  /// Optional "Tips for more leads" card on the upload screen.
  bool showUploadTips = true;

  void setShowUploadTips(bool v) {
    showUploadTips = v;
    _repo.saveShowUploadTips(v);
    notifyListeners();
  }

  void replayOnboarding() {
    onboarded = false;
    _repo.saveOnboarded(false);
    notifyListeners();
  }

  void setLeadStatusFilter(Set<LeadStatus> v) {
    leadStatusFilter = {...v};
    notifyListeners();
  }

  void toggleLeadStatusFilter(LeadStatus s) {
    final next = {...leadStatusFilter};
    next.contains(s) ? next.remove(s) : next.add(s);
    setLeadStatusFilter(next);
  }

  /// Jumps to the Leads tab showing only leads in [s] (e.g. "New").
  void openLeadsWithStatus(LeadStatus s) {
    leadsUploadFilter = null;
    leadStatusFilter = {s};
    tab = 1;
    notifyListeners();
  }

  final _newLeadController = StreamController<Lead>.broadcast();

  /// Fires whenever a lead arrives from a live campaign (simulated webhook).
  Stream<Lead> get onNewLead => _newLeadController.stream;

  // ------------------------------------------------------------ lifecycle

  Future<void> load() async {
    onboarded = _repo.loadOnboarded();
    showUploadTips = _repo.loadShowUploadTips();
    if (!_repo.hasData) {
      await _applySeed();
    } else {
      uploads = _repo.loadUploads();
      leads = _repo.loadLeads();
      notifications = _repo.loadNotifications();
      accounts = _repo.loadAccounts();
      recentMedia = _repo.loadRecents();
      profile = _repo.loadProfile() ?? buildSeed().profile;
      simulateLeads = _repo.loadSimulate();
      if (accounts.isEmpty) accounts = buildSeed().accounts;
    }
    isAdmin = _repo.loadIsAdmin();
    final storedIntegrations = _repo.loadIntegrations();
    integrations = storedIntegrations ?? _seedIntegrations();
    if (storedIntegrations == null) {
      _repo.saveIntegrations(integrations);
    }
    _syncAccountsFromIntegrations();
    _sortLeads();
    _autoEndCampaigns();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) => _tick());
  }

  Future<void> _applySeed() async {
    final s = buildSeed();
    uploads = s.uploads;
    leads = s.leads;
    notifications = s.notifications;
    accounts = s.accounts;
    profile = s.profile;
    recentMedia = [];
    simulateLeads = true;
    await _saveAll();
    await _repo.markSchema();
  }

  Future<void> _saveAll() async {
    await Future.wait([
      _repo.saveUploads(uploads),
      _repo.saveLeads(leads),
      _repo.saveNotifications(notifications),
      _repo.saveAccounts(accounts),
      _repo.saveProfile(profile),
      _repo.saveRecents(recentMedia),
      _repo.saveSimulate(simulateLeads),
    ]);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _newLeadController.close();
    super.dispose();
  }

  void _tick() {
    _autoEndCampaigns();
    if (simulateLeads && liveUploads.isNotEmpty && _rnd.nextDouble() < 0.3) {
      _simulateLead(liveUploads[_rnd.nextInt(liveUploads.length)]);
    }
    notifyListeners(); // refresh relative timestamps & spend counters
  }

  void _autoEndCampaigns() {
    var changed = false;
    for (final u in uploads) {
      if (u.status == UploadStatus.live && u.endsAt != null && DateTime.now().isAfter(u.endsAt!)) {
        u.status = UploadStatus.ended;
        changed = true;
        _notify(NotificationKind.campaign, 'Campaign completed',
            '${u.title} finished its ${u.days}-day run with ${leadsFor(u.id).length} leads.', u.id);
      }
    }
    if (changed) _repo.saveUploads(uploads);
  }

  // ------------------------------------------------------------ derived

  void _sortLeads() => leads.sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<Upload> get sortedUploads {
    int rank(UploadStatus s) => switch (s) {
          UploadStatus.live => 0,
          UploadStatus.paused => 1,
          UploadStatus.draft => 2,
          UploadStatus.ended => 3,
        };
    final list = [...uploads];
    list.sort((a, b) {
      final r = rank(a.status).compareTo(rank(b.status));
      return r != 0 ? r : b.updatedAt.compareTo(a.updatedAt);
    });
    return list;
  }

  List<Upload> get liveUploads => uploads.where((u) => u.status == UploadStatus.live).toList();

  Upload? uploadById(String? id) {
    if (id == null) return null;
    for (final u in uploads) {
      if (u.id == id) return u;
    }
    return null;
  }

  Lead? leadById(String id) {
    for (final l in leads) {
      if (l.id == id) return l;
    }
    return null;
  }

  List<Lead> leadsFor(String uploadId) => leads.where((l) => l.uploadId == uploadId).toList();

  int get totalLeads => leads.length;

  int get leadsToday {
    final n = DateTime.now();
    final start = DateTime(n.year, n.month, n.day);
    return leads.where((l) => l.createdAt.isAfter(start)).length;
  }

  double get totalSpent => uploads.fold(0.0, (s, u) => s + u.totalSpent);

  double get costPerLead => totalLeads == 0 ? 0 : totalSpent / totalLeads;

  int get unseenLeads => leads.where((l) => !l.seen).length;

  int get unreadNotifications => notifications.where((n) => !n.read).length;

  int countByPlatform(AdPlatform p) => leads.where((l) => l.platform == p).length;

  Map<LeadStatus, int> get statusCounts {
    final m = {for (final s in LeadStatus.values) s: 0};
    for (final l in leads) {
      m[l.status] = m[l.status]! + 1;
    }
    return m;
  }

  SocialAccount account(AdPlatform p) =>
      accounts.firstWhere((a) => a.platform == p, orElse: () => SocialAccount(platform: p));

  List<Lead> queryLeads({
    String query = '',
    AdPlatform? platform,
    Set<LeadStatus> statuses = const {},
    String? uploadId,
    LeadSort sort = LeadSort.newest,
  }) {
    final q = query.trim().toLowerCase();
    final qDigits = q.replaceAll(RegExp(r'\D'), '');
    var list = leads.where((l) {
      if (platform != null && l.platform != platform) return false;
      if (statuses.isNotEmpty && !statuses.contains(l.status)) return false;
      if (uploadId != null && l.uploadId != uploadId) return false;
      if (q.isEmpty) return true;
      final ad = (uploadById(l.uploadId)?.title ?? l.sourceTitle ?? '').toLowerCase();
      return l.name.toLowerCase().contains(q) ||
          ad.contains(q) ||
          l.location.toLowerCase().contains(q) ||
          (qDigits.length >= 3 && l.phone.contains(qDigits));
    }).toList();
    switch (sort) {
      case LeadSort.newest:
        break; // already sorted newest first
      case LeadSort.oldest:
        list = list.reversed.toList();
      case LeadSort.name:
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      case LeadSort.status:
        list.sort((a, b) => a.status.index.compareTo(b.status.index));
    }
    return list;
  }

  // ------------------------------------------------------------ navigation

  void setTab(int i) {
    tab = i;
    notifyListeners();
  }

  void openLeadsFor(String? uploadId) {
    leadsUploadFilter = uploadId;
    leadStatusFilter = {};
    tab = 1;
    notifyListeners();
  }

  void clearLeadsFilter() {
    leadsUploadFilter = null;
    leadStatusFilter = {};
    notifyListeners();
  }

  // ------------------------------------------------------------ uploads

  Upload createUpload({
    required String title,
    required String caption,
    required MediaRef media,
    required List<String> tags,
  }) {
    final now = DateTime.now();
    final defaults = accounts.where((a) => a.connected).map((a) => a.platform).toSet();
    final u = Upload(
      id: 'up_${_uuid.v4()}',
      title: title.trim(),
      caption: caption.trim(),
      media: media,
      tags: tags,
      createdAt: now,
      updatedAt: now,
      platforms: defaults.isEmpty ? {AdPlatform.instagram} : defaults,
    );
    uploads.insert(0, u);
    _repo.saveUploads(uploads);
    notifyListeners();
    return u;
  }

  void updateUpload(Upload u, {String? title, String? caption, MediaRef? media, List<String>? tags}) {
    if (title != null) u.title = title.trim();
    if (caption != null) u.caption = caption.trim();
    if (media != null) u.media = media;
    if (tags != null) u.tags = tags;
    u.updatedAt = DateTime.now();
    for (final l in leads.where((l) => l.uploadId == u.id)) {
      l.sourceTitle = u.title;
    }
    _repo.saveUploads(uploads);
    _repo.saveLeads(leads);
    notifyListeners();
  }

  Upload duplicateUpload(Upload src) {
    final now = DateTime.now();
    final u = Upload(
      id: 'up_${_uuid.v4()}',
      title: '${src.title} (copy)',
      caption: src.caption,
      media: src.media,
      tags: [...src.tags],
      platforms: {...src.platforms},
      budgetPerDay: src.budgetPerDay,
      days: src.days,
      audience: src.audience,
      createdAt: now,
      updatedAt: now,
    );
    uploads.insert(0, u);
    _repo.saveUploads(uploads);
    notifyListeners();
    return u;
  }

  /// Removes an upload. Returns a restore callback for "Undo".
  VoidCallback deleteUpload(Upload u) {
    final index = uploads.indexOf(u);
    uploads.remove(u);
    if (leadsUploadFilter == u.id) leadsUploadFilter = null;
    _repo.saveUploads(uploads);
    notifyListeners();
    return () {
      uploads.insert(index.clamp(0, uploads.length), u);
      _repo.saveUploads(uploads);
      notifyListeners();
    };
  }

  /// Launches (or relaunches) a campaign for [u].
  void boost(
    Upload u, {
    required Set<AdPlatform> platforms,
    required int budgetPerDay,
    required int days,
    required String audience,
  }) {
    // Bank any spend from the previous run before starting a new one.
    u.spentBeforeStart += u.currentRunSpend;
    u.pausedSpend = null;
    u.platforms = {...platforms};
    u.budgetPerDay = budgetPerDay;
    u.days = days;
    u.audience = audience;
    u.status = UploadStatus.live;
    u.startedAt = DateTime.now();
    u.updatedAt = DateTime.now();
    _notify(NotificationKind.campaign, 'Your ad is live!',
        '${u.title} is running on ${platforms.map((p) => p.label).join(' & ')} for $days days.', u.id);
    _repo.saveUploads(uploads);
    notifyListeners();

    if (simulateLeads) {
      Future.delayed(Duration(seconds: 8 + _rnd.nextInt(6)), () {
        if (u.status == UploadStatus.live && uploads.contains(u)) _simulateLead(u);
      });
    }
  }

  void pauseCampaign(Upload u) {
    if (u.status != UploadStatus.live) return;
    u.pausedSpend = u.currentRunSpend;
    u.status = UploadStatus.paused;
    u.updatedAt = DateTime.now();
    _repo.saveUploads(uploads);
    notifyListeners();
  }

  void resumeCampaign(Upload u) {
    if (u.status != UploadStatus.paused) return;
    final elapsedDays = (u.pausedSpend ?? 0) / max(1, u.budgetPerDay);
    u.startedAt = DateTime.now().subtract(Duration(minutes: (elapsedDays * 24 * 60).round()));
    u.pausedSpend = null;
    u.status = UploadStatus.live;
    u.updatedAt = DateTime.now();
    _repo.saveUploads(uploads);
    notifyListeners();
  }

  void endCampaign(Upload u) {
    if (u.status != UploadStatus.live && u.status != UploadStatus.paused) return;
    final spent = u.currentRunSpend;
    // Freeze spend at the moment it was stopped.
    u.days = max(1, (spent / max(1, u.budgetPerDay)).ceil());
    u.spentBeforeStart += spent;
    u.startedAt = null;
    u.pausedSpend = null;
    u.status = UploadStatus.ended;
    u.updatedAt = DateTime.now();
    _repo.saveUploads(uploads);
    notifyListeners();
  }

  // ------------------------------------------------------------ media

  void addRecentMedia(MediaRef m) {
    recentMedia.remove(m);
    recentMedia.insert(0, m);
    if (recentMedia.length > 24) recentMedia = recentMedia.sublist(0, 24);
    _repo.saveRecents(recentMedia);
    notifyListeners();
  }

  // ------------------------------------------------------------ leads

  Lead addLead({
    required String name,
    required String phone,
    required AdPlatform platform,
    String? uploadId,
    LeadStatus status = LeadStatus.newLead,
    String budget = '',
    String preference = '',
    String location = '',
    String notes = '',
  }) {
    final now = DateTime.now();
    final l = Lead(
      id: 'ld_${_uuid.v4()}',
      name: name.trim(),
      phone: phone.replaceAll(RegExp(r'\D'), ''),
      createdAt: now,
      platform: platform,
      uploadId: uploadId,
      sourceTitle: uploadById(uploadId)?.title,
      status: status,
      budget: budget.trim(),
      preference: preference.trim(),
      location: location.trim(),
      notes: notes.trim(),
      seen: true,
      activity: [LeadActivity(type: ActivityType.created, at: now, text: 'Added manually')],
    );
    leads.insert(0, l);
    _repo.saveLeads(leads);
    notifyListeners();
    return l;
  }

  void updateLead(
    Lead l, {
    String? name,
    String? phone,
    AdPlatform? platform,
    String? uploadId,
    bool clearUpload = false,
    LeadStatus? status,
    String? budget,
    String? preference,
    String? location,
  }) {
    if (name != null) l.name = name.trim();
    if (phone != null) l.phone = phone.replaceAll(RegExp(r'\D'), '');
    if (platform != null) l.platform = platform;
    if (clearUpload) {
      l.uploadId = null;
      l.sourceTitle = null;
    } else if (uploadId != null) {
      l.uploadId = uploadId;
      l.sourceTitle = uploadById(uploadId)?.title;
    }
    if (budget != null) l.budget = budget.trim();
    if (preference != null) l.preference = preference.trim();
    if (location != null) l.location = location.trim();
    l.activity.add(LeadActivity(type: ActivityType.edited, at: DateTime.now(), text: 'Details updated'));
    if (status != null && status != l.status) {
      setLeadStatus(l, status);
      return;
    }
    _repo.saveLeads(leads);
    notifyListeners();
  }

  void setLeadStatus(Lead l, LeadStatus s) {
    if (l.status == s) return;
    final from = l.status;
    l.status = s;
    l.seen = true;
    l.activity.add(LeadActivity(
        type: ActivityType.status, at: DateTime.now(), text: '${from.label} → ${s.label}'));
    _repo.saveLeads(leads);
    notifyListeners();
  }

  void addNote(Lead l, String text) {
    if (text.trim().isEmpty) return;
    l.activity.add(LeadActivity(type: ActivityType.note, at: DateTime.now(), text: text.trim()));
    _repo.saveLeads(leads);
    notifyListeners();
  }

  void deleteActivity(Lead l, LeadActivity a) {
    l.activity.remove(a);
    _repo.saveLeads(leads);
    notifyListeners();
  }

  /// Logs a call/WhatsApp touchpoint. New leads automatically become Warm.
  void logContact(Lead l, ActivityType type) {
    l.activity.add(LeadActivity(type: type, at: DateTime.now()));
    l.seen = true;
    if (l.status == LeadStatus.newLead) {
      l.activity.add(LeadActivity(
          type: ActivityType.status, at: DateTime.now(), text: 'New → Warm (auto after first contact)'));
      l.status = LeadStatus.warm;
    }
    _repo.saveLeads(leads);
    notifyListeners();
  }

  void markLeadSeen(Lead l) {
    if (l.seen) return;
    l.seen = true;
    _repo.saveLeads(leads);
    notifyListeners();
  }

  void markAllLeadsSeen() {
    if (unseenLeads == 0) return;
    for (final l in leads) {
      l.seen = true;
    }
    _repo.saveLeads(leads);
    notifyListeners();
  }

  VoidCallback deleteLead(Lead l) {
    final index = leads.indexOf(l);
    leads.remove(l);
    _repo.saveLeads(leads);
    notifyListeners();
    return () {
      leads.insert(index.clamp(0, leads.length), l);
      _repo.saveLeads(leads);
      notifyListeners();
    };
  }

  // ------------------------------------------------------------ simulator

  static const _simFirst = ['Arnav', 'Kiran', 'Tanvi', 'Siddharth', 'Neha', 'Vivek', 'Aishwarya', 'Gautam', 'Ramya', 'Pranav'];
  static const _simLast = ['Hegde', 'Rao', 'Iyer', 'Shetty', 'Nair', 'Reddy', 'Kulkarni', 'Menon'];
  static const _simPref = [
    'Quarter-acre plot for weekend home',
    'Managed farmland as long-term investment',
    'Plot with road frontage and water source',
    'Farmhouse plot, wants site visit this weekend',
  ];
  static const _simLoc = ['Bengaluru (Jayanagar)', 'Bengaluru (Hebbal)', 'Mysuru', 'Hyderabad (Kondapur)', 'Chennai (Adyar)'];
  static const _simBudget = ['₹25 Lakhs – ₹35 Lakhs', '₹40 Lakhs – ₹55 Lakhs', '₹60 Lakhs – ₹80 Lakhs'];

  void _simulateLead(Upload u) {
    if (u.platforms.isEmpty) return;
    final now = DateTime.now();
    final p = u.platforms.elementAt(_rnd.nextInt(u.platforms.length));
    final l = Lead(
      id: 'ld_${_uuid.v4()}',
      name: '${_simFirst[_rnd.nextInt(_simFirst.length)]} ${_simLast[_rnd.nextInt(_simLast.length)]}',
      phone: '9${List.generate(9, (_) => _rnd.nextInt(10)).join()}',
      createdAt: now,
      platform: p,
      uploadId: u.id,
      sourceTitle: u.title,
      budget: _simBudget[_rnd.nextInt(_simBudget.length)],
      preference: _simPref[_rnd.nextInt(_simPref.length)],
      location: _simLoc[_rnd.nextInt(_simLoc.length)],
      activity: [LeadActivity(type: ActivityType.created, at: now, text: 'Lead captured from ${p.label}')],
    );
    leads.insert(0, l);
    _notify(NotificationKind.lead, 'New lead from ${p.label}',
        '${l.name} is interested in ${u.title}.', l.id);
    _repo.saveLeads(leads);
    notifyListeners();
    _newLeadController.add(l);
  }

  void setSimulateLeads(bool v) {
    simulateLeads = v;
    _repo.saveSimulate(v);
    notifyListeners();
  }

  // ------------------------------------------------------------ notifications

  void _notify(NotificationKind kind, String title, String body, String? refId) {
    notifications.insert(
      0,
      AppNotification(
        id: 'nt_${_uuid.v4()}',
        kind: kind,
        title: title,
        body: body,
        at: DateTime.now(),
        refId: refId,
      ),
    );
    if (notifications.length > 100) notifications = notifications.sublist(0, 100);
    _repo.saveNotifications(notifications);
  }

  void markNotificationRead(AppNotification n) {
    if (n.read) return;
    n.read = true;
    _repo.saveNotifications(notifications);
    notifyListeners();
  }

  void markAllNotificationsRead() {
    for (final n in notifications) {
      n.read = true;
    }
    _repo.saveNotifications(notifications);
    notifyListeners();
  }

  void clearNotifications() {
    notifications.clear();
    _repo.saveNotifications(notifications);
    notifyListeners();
  }

  // ------------------------------------------------------------ accounts & profile

  void connectAccount(AdPlatform p, String handle) {
    final a = account(p);
    a
      ..connected = true
      ..handle = handle.trim();
    if (!accounts.contains(a)) accounts.add(a);
    _repo.saveAccounts(accounts);
    notifyListeners();
  }

  void disconnectAccount(AdPlatform p) {
    final a = account(p);
    a.connected = false;
    _repo.saveAccounts(accounts);
    notifyListeners();
  }

  void updateProfile({String? name, String? company, String? phone, String? email, String? role}) {
    if (name != null && name.trim().isNotEmpty) profile.name = name.trim();
    if (company != null) profile.company = company.trim();
    if (phone != null) profile.phone = phone.replaceAll(RegExp(r'\D'), '');
    if (email != null) profile.email = email.trim();
    if (role != null) profile.role = role.trim();
    _repo.saveProfile(profile);
    notifyListeners();
  }

  // ------------------------------------------------------------ data management

  Future<void> resetDemoData() async {
    await _repo.clear();
    await _applySeed();
    tab = 0;
    leadsUploadFilter = null;
    _sortLeads();
    notifyListeners();
  }

  Future<void> clearAllData() async {
    uploads = [];
    leads = [];
    notifications = [];
    recentMedia = [];
    leadsUploadFilter = null;
    await _saveAll();
    notifyListeners();
  }
}
