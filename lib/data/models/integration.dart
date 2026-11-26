/// Company-managed ad integrations (Option A).
///
/// SECURITY: raw secrets (Meta app secret / system-user token, Google client
/// secret / refresh token / developer token) are NEVER stored on the device.
/// They are sent once to the company backend over HTTPS; locally we only keep
/// a masked hint (e.g. "EAA…4f2a") so admins can recognise what is configured.
library;

enum IntegrationMode { demo, live }

enum IntegrationStatus { notConnected, connected, needsAttention }

/// A selectable remote asset (ad account, page, channel...).
class RemoteAsset {
  const RemoteAsset({required this.id, required this.name, this.subtitle});
  final String id;
  final String name;
  final String? subtitle;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'subtitle': subtitle};

  factory RemoteAsset.fromJson(Map<String, dynamic> j) =>
      RemoteAsset(id: j['id'] as String, name: j['name'] as String, subtitle: j['subtitle'] as String?);

  static RemoteAsset? maybe(dynamic j) =>
      j == null ? null : RemoteAsset.fromJson((j as Map).cast<String, dynamic>());
}

/// Masks a secret for display: first 3 + last 4 characters.
String maskSecret(String raw) {
  final s = raw.trim();
  if (s.length <= 8) return '••••';
  return '${s.substring(0, 3)}…${s.substring(s.length - 4)}';
}

/// Where the app talks to — lets the same app be sold to another company.
class WorkspaceConfig {
  WorkspaceConfig({
    this.companyName = 'Etor Farms',
    this.apiBaseUrl = '',
    this.workspaceId = '',
    this.mode = IntegrationMode.demo,
    this.lastTestedAt,
    this.lastTestOk,
  });

  String companyName;
  String apiBaseUrl;
  String workspaceId;
  IntegrationMode mode;
  DateTime? lastTestedAt;
  bool? lastTestOk;

  bool get isLive => mode == IntegrationMode.live && apiBaseUrl.isNotEmpty;

  String webhookUrl(String provider) {
    final base = apiBaseUrl.isEmpty ? 'https://api.your-company.com' : apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
    final ws = workspaceId.isEmpty ? '' : '/$workspaceId';
    return '$base/webhooks/$provider$ws';
  }

  Map<String, dynamic> toJson() => {
        'companyName': companyName,
        'apiBaseUrl': apiBaseUrl,
        'workspaceId': workspaceId,
        'mode': mode.name,
        'lastTestedAt': lastTestedAt?.toIso8601String(),
        'lastTestOk': lastTestOk,
      };

  factory WorkspaceConfig.fromJson(Map<String, dynamic> j) => WorkspaceConfig(
        companyName: j['companyName'] as String? ?? 'Etor Farms',
        apiBaseUrl: j['apiBaseUrl'] as String? ?? '',
        workspaceId: j['workspaceId'] as String? ?? '',
        mode: IntegrationMode.values.byName(j['mode'] as String? ?? 'demo'),
        lastTestedAt: j['lastTestedAt'] == null ? null : DateTime.parse(j['lastTestedAt'] as String),
        lastTestOk: j['lastTestOk'] as bool?,
      );
}

/// Meta (Facebook + Instagram) — Marketing API + Lead Ads webhooks.
class MetaIntegration {
  MetaIntegration({
    this.status = IntegrationStatus.notConnected,
    this.appId = '',
    this.appSecretHint,
    this.tokenHint,
    this.adAccount,
    this.page,
    this.instagram,
    this.verifyToken = '',
    this.privacyPolicyUrl = '',
    this.connectedAt,
    this.lastVerifiedAt,
    this.updatedBy,
  });

  IntegrationStatus status;
  String appId; // public
  String? appSecretHint; // masked only
  String? tokenHint; // masked only (system-user token)
  RemoteAsset? adAccount;
  RemoteAsset? page;
  RemoteAsset? instagram;
  String verifyToken; // shown to admin to paste in Meta webhook settings
  String privacyPolicyUrl; // required by Meta for lead forms
  DateTime? connectedAt;
  DateTime? lastVerifiedAt;
  String? updatedBy;

  bool get isConnected => status == IntegrationStatus.connected;

  Map<String, dynamic> toJson() => {
        'status': status.name,
        'appId': appId,
        'appSecretHint': appSecretHint,
        'tokenHint': tokenHint,
        'adAccount': adAccount?.toJson(),
        'page': page?.toJson(),
        'instagram': instagram?.toJson(),
        'verifyToken': verifyToken,
        'privacyPolicyUrl': privacyPolicyUrl,
        'connectedAt': connectedAt?.toIso8601String(),
        'lastVerifiedAt': lastVerifiedAt?.toIso8601String(),
        'updatedBy': updatedBy,
      };

  factory MetaIntegration.fromJson(Map<String, dynamic> j) => MetaIntegration(
        status: IntegrationStatus.values.byName(j['status'] as String? ?? 'notConnected'),
        appId: j['appId'] as String? ?? '',
        appSecretHint: j['appSecretHint'] as String?,
        tokenHint: j['tokenHint'] as String?,
        adAccount: RemoteAsset.maybe(j['adAccount']),
        page: RemoteAsset.maybe(j['page']),
        instagram: RemoteAsset.maybe(j['instagram']),
        verifyToken: j['verifyToken'] as String? ?? '',
        privacyPolicyUrl: j['privacyPolicyUrl'] as String? ?? '',
        connectedAt: j['connectedAt'] == null ? null : DateTime.parse(j['connectedAt'] as String),
        lastVerifiedAt: j['lastVerifiedAt'] == null ? null : DateTime.parse(j['lastVerifiedAt'] as String),
        updatedBy: j['updatedBy'] as String?,
      );
}

/// Google Ads (YouTube) — Google Ads API + lead form webhooks.
class GoogleIntegration {
  GoogleIntegration({
    this.status = IntegrationStatus.notConnected,
    this.clientId = '',
    this.developerTokenHint,
    this.clientSecretHint,
    this.refreshTokenHint,
    this.customerId = '',
    this.loginCustomerId = '',
    this.channel,
    this.webhookKey = '',
    this.connectedAt,
    this.lastVerifiedAt,
    this.updatedBy,
  });

  IntegrationStatus status;
  String clientId; // public
  String? developerTokenHint;
  String? clientSecretHint;
  String? refreshTokenHint;
  String customerId; // 123-456-7890
  String loginCustomerId; // manager (MCC) id, optional
  RemoteAsset? channel;
  String webhookKey; // google_key configured on lead forms
  DateTime? connectedAt;
  DateTime? lastVerifiedAt;
  String? updatedBy;

  bool get isConnected => status == IntegrationStatus.connected;

  Map<String, dynamic> toJson() => {
        'status': status.name,
        'clientId': clientId,
        'developerTokenHint': developerTokenHint,
        'clientSecretHint': clientSecretHint,
        'refreshTokenHint': refreshTokenHint,
        'customerId': customerId,
        'loginCustomerId': loginCustomerId,
        'channel': channel?.toJson(),
        'webhookKey': webhookKey,
        'connectedAt': connectedAt?.toIso8601String(),
        'lastVerifiedAt': lastVerifiedAt?.toIso8601String(),
        'updatedBy': updatedBy,
      };

  factory GoogleIntegration.fromJson(Map<String, dynamic> j) => GoogleIntegration(
        status: IntegrationStatus.values.byName(j['status'] as String? ?? 'notConnected'),
        clientId: j['clientId'] as String? ?? '',
        developerTokenHint: j['developerTokenHint'] as String?,
        clientSecretHint: j['clientSecretHint'] as String?,
        refreshTokenHint: j['refreshTokenHint'] as String?,
        customerId: j['customerId'] as String? ?? '',
        loginCustomerId: j['loginCustomerId'] as String? ?? '',
        channel: RemoteAsset.maybe(j['channel']),
        webhookKey: j['webhookKey'] as String? ?? '',
        connectedAt: j['connectedAt'] == null ? null : DateTime.parse(j['connectedAt'] as String),
        lastVerifiedAt: j['lastVerifiedAt'] == null ? null : DateTime.parse(j['lastVerifiedAt'] as String),
        updatedBy: j['updatedBy'] as String?,
      );
}

/// Everything the Integrations area persists (no raw secrets).
class IntegrationConfig {
  IntegrationConfig({WorkspaceConfig? workspace, MetaIntegration? meta, GoogleIntegration? google})
      : workspace = workspace ?? WorkspaceConfig(),
        meta = meta ?? MetaIntegration(),
        google = google ?? GoogleIntegration();

  WorkspaceConfig workspace;
  MetaIntegration meta;
  GoogleIntegration google;

  Map<String, dynamic> toJson() =>
      {'workspace': workspace.toJson(), 'meta': meta.toJson(), 'google': google.toJson()};

  factory IntegrationConfig.fromJson(Map<String, dynamic> j) => IntegrationConfig(
        workspace: WorkspaceConfig.fromJson((j['workspace'] as Map? ?? {}).cast<String, dynamic>()),
        meta: MetaIntegration.fromJson((j['meta'] as Map? ?? {}).cast<String, dynamic>()),
        google: GoogleIntegration.fromJson((j['google'] as Map? ?? {}).cast<String, dynamic>()),
      );
}
