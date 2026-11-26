import 'dart:math';

import 'models/app_notification.dart';
import 'models/lead.dart';
import 'models/media.dart';
import 'models/platform.dart';
import 'models/upload.dart';

/// Sample imagery from the Stitch design exports, bundled in assets/images so
/// the demo looks complete offline.
abstract final class SampleMedia {
  static const greenAcres = 'assets/images/green_acres.jpg';
  static const valleyView = 'assets/images/valley_view.jpg';
  static const sunrisePalm = 'assets/images/sunrise_palm.jpg';
  static const exampleParcel = 'assets/images/land_parcel.jpg';
  static const exampleTour = 'assets/images/home_tour.jpg';
  static const farmhouse = 'assets/images/farmhouse.jpg';

  /// Device-like "recents" shown on the upload screen before the user picks anything.
  static const recents = [
    MediaRef(uri: greenAcres, isVideo: true, durationSec: 45, fileName: 'green_acres_tour.mp4', sizeBytes: 44040192),
    MediaRef(uri: sunrisePalm, isVideo: false, fileName: 'sunrise_palm_plots.jpg', sizeBytes: 3355443),
    MediaRef(uri: farmhouse, isVideo: true, durationSec: 72, fileName: 'valley_view_walk.mp4', sizeBytes: 68157440),
  ];

  /// Older builds stored these remote URLs; map them to the bundled copies.
  static const _legacy = {
    'AB6AXuDiVJdd9MBHnFUnrsom5Gmo8ANqAQlvF4BMovqQ': greenAcres,
    'AB6AXuA5NHmhGjrC4qp0LyRlhdjD4p059mH00lOG_mOx': valleyView,
    'AB6AXuChtqzY1Tjj4kF3yRB5AOwoLTog4CYhd2DA6A36': sunrisePalm,
    'ALJJyrB8BctC8b2u2NcpRmJ5lEa_LDk10fFuxC7qYJjZ': greenAcres,
    'ALJJyrA3miIZA4nVcM29P314ZblJNBJHf4oPbHeUARnA': sunrisePalm,
    'AB6AXuC_I75NukHPm5LfuOuUr3Xc0rtzLOgvHjzR7JN8': exampleParcel,
    'AB6AXuBr8_2QPk0jei1WNnrvcTz1ApOoSJHaQfbk0spL': exampleTour,
    'AB6AXuDdA6kIvDAf57qhzO-pI2qBJ2mH54dzZ1OusHe6': farmhouse,
  };

  /// Returns the bundled asset for a known sample URL, else null.
  static String? assetFor(String uri) {
    if (uri.startsWith('assets/')) return uri;
    for (final e in _legacy.entries) {
      if (uri.contains(e.key)) return e.value;
    }
    return null;
  }
}

const suggestedTags = [
  'Hot Listing',
  'Bangalore North',
  'Clear Titles',
  'Farmland',
  'Gated Community',
  'Road Facing',
  'Drip Irrigation',
  'Ready to Register',
];

const audienceOptions = [
  'Farmland & Farmhouse investors',
  'Weekend home seekers',
  'NRI land investors',
  'First-time plot buyers',
];

class SeedBundle {
  SeedBundle(this.uploads, this.leads, this.notifications, this.accounts, this.profile);
  final List<Upload> uploads;
  final List<Lead> leads;
  final List<AppNotification> notifications;
  final List<SocialAccount> accounts;
  final UserProfile profile;
}

SeedBundle buildSeed() {
  final now = DateTime.now();
  final rnd = Random(42);
  final midnight = DateTime(now.year, now.month, now.day);
  final yesterday430 = midnight.subtract(const Duration(hours: 7, minutes: 30)); // yesterday 4:30 PM

  final greenAcres = Upload(
    id: 'up_green_acres',
    title: 'Green Acres Plot Tour',
    caption:
        'Premium gated managed farmland near Bangalore. Starting at ₹25 Lakhs per quarter acre. Clear titles, drip irrigation & resort clubhouse amenities. Tap to inquire!',
    media: const MediaRef(uri: SampleMedia.greenAcres, isVideo: true, durationSec: 45, fileName: 'green_acres_tour.mp4', sizeBytes: 44040192),
    tags: ['Hot Listing', 'Bangalore North', 'Clear Titles'],
    status: UploadStatus.live,
    platforms: {AdPlatform.instagram, AdPlatform.facebook},
    budgetPerDay: 1000,
    days: 7,
    createdAt: yesterday430,
    updatedAt: yesterday430,
    startedAt: yesterday430.add(const Duration(minutes: 12)),
  );

  final valleyStart = midnight.subtract(const Duration(days: 9, hours: 12, minutes: 45));
  final valleyView = Upload(
    id: 'up_valley_view',
    title: 'Valley View Farmland Phase 2',
    caption:
        'Phase 2 now open! Fertile red-soil farmland plots with mango saplings, 24/7 security and gated access. Weekend getaway that grows in value.',
    media: const MediaRef(uri: SampleMedia.valleyView, isVideo: true, durationSec: 72, fileName: 'valley_view_phase2.mp4', sizeBytes: 68157440),
    tags: ['Farmland', 'Gated Community'],
    status: UploadStatus.live,
    platforms: {AdPlatform.instagram},
    budgetPerDay: 800,
    days: 15,
    createdAt: valleyStart,
    updatedAt: valleyStart,
    startedAt: valleyStart.add(const Duration(minutes: 20)),
  );

  final sunriseEdited = midnight.subtract(const Duration(days: 14, hours: -11));
  final sunrise = Upload(
    id: 'up_sunrise_palm',
    title: 'Sunrise Palm Grove Plots',
    caption:
        'Wake up to palm-lined avenues. DTCP-approved plots with road frontage, 40 minutes from the city. Limited launch pricing.',
    media: const MediaRef(uri: SampleMedia.sunrisePalm, isVideo: false, fileName: 'sunrise_palm.jpg', sizeBytes: 4194304),
    tags: ['Road Facing', 'Ready to Register'],
    status: UploadStatus.draft,
    platforms: {AdPlatform.instagram, AdPlatform.facebook},
    createdAt: sunriseEdited.subtract(const Duration(days: 2)),
    updatedAt: sunriseEdited,
  );

  final coconutStart = midnight.subtract(const Duration(days: 34));
  final coconut = Upload(
    id: 'up_coconut_grove',
    title: 'Coconut Grove Estates',
    caption: 'Managed coconut farm plots with assured yield. Visit this weekend!',
    media: const MediaRef(uri: SampleMedia.exampleParcel, isVideo: false, fileName: 'coconut_grove.jpg', sizeBytes: 3145728),
    tags: ['Farmland'],
    status: UploadStatus.ended,
    platforms: {AdPlatform.instagram, AdPlatform.facebook},
    budgetPerDay: 1500,
    days: 10,
    createdAt: coconutStart,
    updatedAt: coconutStart,
    startedAt: coconutStart,
  );

  final riversideStart = midnight.subtract(const Duration(days: 58));
  final riverside = Upload(
    id: 'up_riverside',
    title: 'Riverside Farm Villas',
    caption: 'Farm villas by the river with private orchards. Bookings open.',
    media: const MediaRef(uri: SampleMedia.exampleTour, isVideo: true, durationSec: 45, fileName: 'riverside_villas.mp4', sizeBytes: 39845888),
    tags: ['Gated Community'],
    status: UploadStatus.ended,
    platforms: {AdPlatform.facebook, AdPlatform.instagram},
    budgetPerDay: 1250,
    days: 15,
    createdAt: riversideStart,
    updatedAt: riversideStart,
    startedAt: riversideStart,
  );

  final uploads = [greenAcres, valleyView, sunrise, coconut, riverside];

  // ---------------------------------------------------------------- Leads
  final leads = <Lead>[];
  var idCounter = 0;
  String nextId() => 'ld_${(idCounter++).toString().padLeft(4, '0')}';

  Lead fixed(String name, String phone, LeadStatus s, Upload u, AdPlatform p, Duration ago,
      {String budget = '', String pref = '', String loc = ''}) {
    final at = now.subtract(ago);
    return Lead(
      id: nextId(),
      name: name,
      phone: phone,
      createdAt: at,
      platform: p,
      uploadId: u.id,
      sourceTitle: u.title,
      status: s,
      budget: budget,
      preference: pref,
      location: loc,
      seen: s != LeadStatus.newLead,
      activity: [LeadActivity(type: ActivityType.created, at: at, text: 'Lead captured from ${p.label}')],
    );
  }

  leads.addAll([
    fixed('Vikramaditya Kulkarni', '9845012849', LeadStatus.newLead, greenAcres, AdPlatform.instagram,
        const Duration(minutes: 5),
        budget: '₹45 Lakhs – ₹60 Lakhs',
        pref: 'Half-acre farmland with fruit trees & road frontage',
        loc: 'Bengaluru (Koramangala, 4th Block)'),
    fixed('Ananya Sharma', '9711243901', LeadStatus.warm, greenAcres, AdPlatform.facebook,
        const Duration(minutes: 22),
        budget: '₹30 Lakhs – ₹40 Lakhs', pref: 'Quarter-acre managed farmland', loc: 'Bengaluru (Whitefield)'),
    fixed('Rajesh Murthy', '9448088214', LeadStatus.hot, valleyView, AdPlatform.instagram,
        const Duration(hours: 2),
        budget: '₹60 Lakhs – ₹80 Lakhs', pref: 'Farmhouse-ready plot near water source', loc: 'Mysuru'),
    fixed('Suresh Kumar', '9900177203', LeadStatus.booked, valleyView, AdPlatform.instagram,
        const Duration(hours: 5),
        budget: '₹25 Lakhs – ₹35 Lakhs', pref: 'Mango orchard plot, site visit Sunday', loc: 'Bengaluru (Hebbal)'),
  ]);

  const firsts = [
    'Aarav', 'Priya', 'Karthik', 'Meera', 'Arjun', 'Divya', 'Rohan', 'Sneha', 'Aditya', 'Kavya',
    'Nikhil', 'Pooja', 'Rahul', 'Lakshmi', 'Sanjay', 'Deepa', 'Varun', 'Anjali', 'Harish', 'Nandini',
    'Manoj', 'Shreya', 'Ganesh', 'Isha', 'Prakash', 'Ritu', 'Venkat', 'Swati', 'Mohan', 'Bhavana',
  ];
  const lasts = [
    'Reddy', 'Iyer', 'Nair', 'Gowda', 'Rao', 'Patil', 'Shetty', 'Menon', 'Hegde', 'Joshi',
    'Pillai', 'Desai', 'Bhat', 'Kamath', 'Naidu', 'Agarwal', 'Verma', 'Krishnan',
  ];
  const budgets = [
    '₹20 Lakhs – ₹30 Lakhs', '₹30 Lakhs – ₹45 Lakhs', '₹45 Lakhs – ₹60 Lakhs',
    '₹60 Lakhs – ₹1 Crore', 'Under ₹25 Lakhs', '₹1 Crore+',
  ];
  const prefs = [
    'Quarter-acre plot with clear title',
    'Half-acre farmland near highway',
    'Managed farmland with drip irrigation',
    'Farmhouse plot with fruit trees',
    'Weekend getaway plot, gated',
    'Investment plot, resale value focus',
    'Coconut / mango plantation plot',
  ];
  const locs = [
    'Bengaluru (Indiranagar)', 'Bengaluru (HSR Layout)', 'Bengaluru (Yelahanka)', 'Mysuru',
    'Chennai (Anna Nagar)', 'Hyderabad (Gachibowli)', 'Bengaluru (JP Nagar)', 'Dubai (NRI)',
    'Pune (Baner)', 'Tumakuru',
  ];

  LeadStatus randomStatus(bool fresh) {
    final r = rnd.nextDouble();
    if (fresh) {
      if (r < 0.45) return LeadStatus.newLead;
      if (r < 0.65) return LeadStatus.hot;
      if (r < 0.85) return LeadStatus.warm;
      return LeadStatus.cold;
    }
    if (r < 0.18) return LeadStatus.hot;
    if (r < 0.45) return LeadStatus.warm;
    if (r < 0.68) return LeadStatus.cold;
    if (r < 0.84) return LeadStatus.booked;
    return LeadStatus.lost;
  }

  void generate(Upload u, AdPlatform p, int count, DateTime from, DateTime to) {
    final span = to.difference(from).inSeconds;
    for (var i = 0; i < count; i++) {
      final at = from.add(Duration(seconds: (rnd.nextDouble() * span).round()));
      final fresh = now.difference(at).inHours < 24;
      final name = '${firsts[rnd.nextInt(firsts.length)]} ${lasts[rnd.nextInt(lasts.length)]}';
      final phone = '${[9, 8, 7][rnd.nextInt(3)]}${List.generate(9, (_) => rnd.nextInt(10)).join()}';
      final status = randomStatus(fresh);
      final activity = [LeadActivity(type: ActivityType.created, at: at, text: 'Lead captured from ${p.label}')];
      if (status != LeadStatus.newLead && rnd.nextBool()) {
        activity.add(LeadActivity(
            type: ActivityType.called, at: at.add(Duration(minutes: 20 + rnd.nextInt(300)))));
      }
      leads.add(Lead(
        id: nextId(),
        name: name,
        phone: phone,
        createdAt: at,
        platform: p,
        uploadId: u.id,
        sourceTitle: u.title,
        status: status,
        budget: budgets[rnd.nextInt(budgets.length)],
        preference: prefs[rnd.nextInt(prefs.length)],
        location: locs[rnd.nextInt(locs.length)],
        seen: status != LeadStatus.newLead,
        activity: activity,
      ));
    }
  }

  // Today window (excluding the last 30 min so the fixed leads stay on top).
  final todayEnd = now.subtract(const Duration(minutes: 30));
  final todayStart = midnight.isBefore(todayEnd) ? midnight : todayEnd.subtract(const Duration(minutes: 20));

  // Green Acres: 23 leads total (IG 15, FB 8) — 12 today.
  generate(greenAcres, AdPlatform.instagram, 6, todayStart, todayEnd);
  generate(greenAcres, AdPlatform.facebook, 4, todayStart, todayEnd);
  generate(greenAcres, AdPlatform.instagram, 8, greenAcres.startedAt!, todayStart);
  generate(greenAcres, AdPlatform.facebook, 3, greenAcres.startedAt!, todayStart);
  // Valley View: 14 IG — 6 today (2 fixed above).
  generate(valleyView, AdPlatform.instagram, 4, todayStart, todayEnd);
  generate(valleyView, AdPlatform.instagram, 8, valleyView.startedAt!, todayStart);
  // Ended campaigns.
  generate(coconut, AdPlatform.instagram, 33, coconut.startedAt!, coconut.endsAt!);
  generate(coconut, AdPlatform.facebook, 19, coconut.startedAt!, coconut.endsAt!);
  generate(riverside, AdPlatform.instagram, 22, riverside.startedAt!, riverside.endsAt!);
  generate(riverside, AdPlatform.facebook, 17, riverside.startedAt!, riverside.endsAt!);

  leads.sort((a, b) => b.createdAt.compareTo(a.createdAt));

  final notifications = [
    AppNotification(
      id: 'nt_1',
      kind: NotificationKind.lead,
      title: 'New lead from Instagram',
      body: 'Vikramaditya Kulkarni is interested in Green Acres Plot Tour.',
      at: now.subtract(const Duration(minutes: 5)),
      refId: leads.first.id,
    ),
    AppNotification(
      id: 'nt_2',
      kind: NotificationKind.campaign,
      title: 'Green Acres is performing well',
      body: '23 leads captured so far — cost per lead is 18% below your average.',
      at: now.subtract(const Duration(hours: 3)),
      refId: greenAcres.id,
      read: true,
    ),
    AppNotification(
      id: 'nt_3',
      kind: NotificationKind.system,
      title: 'Draft ready to publish',
      body: 'Sunrise Palm Grove Plots has targeting pre-configured. Boost it to start collecting leads.',
      at: now.subtract(const Duration(days: 1, hours: 2)),
      refId: sunrise.id,
      read: true,
    ),
  ];

  final accounts = [
    SocialAccount(platform: AdPlatform.instagram, handle: '@etorfarms.official', connected: true),
    SocialAccount(platform: AdPlatform.facebook, handle: 'Etor Living Communities', connected: true),
    SocialAccount(platform: AdPlatform.youtube),
  ];

  final profile = UserProfile(
    name: 'Ravi Kumar',
    company: 'Etor Farms',
    phone: '9876543210',
    email: 'ravi@etorfarms.in',
  );

  return SeedBundle(uploads, leads, notifications, accounts, profile);
}
