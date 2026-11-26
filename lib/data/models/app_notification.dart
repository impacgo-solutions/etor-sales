enum NotificationKind { lead, campaign, system }

class AppNotification {
  AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.at,
    this.refId,
    this.read = false,
  });

  final String id;
  final NotificationKind kind;
  final String title;
  final String body;
  final DateTime at;

  /// Lead id or upload id this notification points to.
  final String? refId;
  bool read;

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'title': title,
        'body': body,
        'at': at.toIso8601String(),
        'refId': refId,
        'read': read,
      };

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: j['id'] as String,
        kind: NotificationKind.values.byName(j['kind'] as String),
        title: j['title'] as String,
        body: j['body'] as String,
        at: DateTime.parse(j['at'] as String),
        refId: j['refId'] as String?,
        read: j['read'] as bool? ?? false,
      );
}

class UserProfile {
  UserProfile({
    required this.name,
    required this.company,
    required this.phone,
    required this.email,
    this.role = 'Sales Executive',
  });

  String name;
  String company;
  String phone;
  String email;
  String role;

  Map<String, dynamic> toJson() =>
      {'name': name, 'company': company, 'phone': phone, 'email': email, 'role': role};

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        name: j['name'] as String? ?? 'Ravi',
        company: j['company'] as String? ?? 'Etor Farms',
        phone: j['phone'] as String? ?? '',
        email: j['email'] as String? ?? '',
        role: j['role'] as String? ?? 'Sales Executive',
      );
}
