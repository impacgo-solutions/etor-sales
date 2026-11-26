import 'package:etor_sales/data/models/lead.dart';
import 'package:etor_sales/data/models/media.dart';
import 'package:etor_sales/data/models/platform.dart';
import 'package:etor_sales/data/models/upload.dart';
import 'package:etor_sales/data/repository.dart';
import 'package:etor_sales/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> freshState() async {
  final s = AppState(await Repository.open());
  await s.load();
  s.setSimulateLeads(false);
  return s;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('seed data matches the design', () {
    test('128 leads split 84 Instagram / 44 Facebook', () async {
      final s = await freshState();
      expect(s.totalLeads, 128);
      expect(s.countByPlatform(AdPlatform.instagram), 84);
      expect(s.countByPlatform(AdPlatform.facebook), 44);
      expect(s.leadsFor('up_green_acres').length, 23);
      expect(s.leadsFor('up_valley_view').length, 14);
      s.dispose();
    });

    test('two live ads, one draft, ~₹42K spent, ~₹328 per lead', () async {
      final s = await freshState();
      expect(s.liveUploads.length, 2);
      expect(s.uploads.where((u) => u.status == UploadStatus.draft).length, 1);
      expect(s.totalSpent, inInclusiveRange(40000, 44500));
      expect(s.costPerLead, inInclusiveRange(310, 350));
      expect(s.leads.first.name, 'Vikramaditya Kulkarni');
      s.dispose();
    });
  });

  test('upload → boost → pause → resume → end keeps spend consistent', () async {
    final s = await freshState();
    final u = s.createUpload(
      title: 'Test Plot',
      caption: 'caption',
      media: const MediaRef(uri: 'x', isVideo: false),
      tags: ['Farmland'],
    );
    expect(u.status, UploadStatus.draft);
    expect(s.uploads.first, u);

    s.boost(u, platforms: {AdPlatform.instagram}, budgetPerDay: 1000, days: 7, audience: 'NRI land investors');
    expect(u.status, UploadStatus.live);
    expect(u.startedAt, isNotNull);
    expect(s.notifications.first.title, 'Your ad is live!');

    // Pretend it has run for 2 days.
    u.startedAt = DateTime.now().subtract(const Duration(days: 2));
    expect(u.totalSpent, closeTo(2000, 5));

    s.pauseCampaign(u);
    expect(u.status, UploadStatus.paused);
    expect(u.totalSpent, closeTo(2000, 5));

    s.resumeCampaign(u);
    expect(u.status, UploadStatus.live);
    expect(u.totalSpent, closeTo(2000, 5));

    s.endCampaign(u);
    expect(u.status, UploadStatus.ended);
    expect(u.totalSpent, closeTo(2000, 5));
    s.dispose();
  });

  test('first contact moves New → Warm and logs activity', () async {
    final s = await freshState();
    final l = s.leads.first;
    expect(l.status, LeadStatus.newLead);
    s.logContact(l, ActivityType.called);
    expect(l.status, LeadStatus.warm);
    expect(l.lastContactedAt, isNotNull);
    expect(l.activity.where((a) => a.type == ActivityType.status), isNotEmpty);
    s.dispose();
  });

  test('data persists across app restarts', () async {
    final s = await freshState();
    final l = s.addLead(name: 'Persist Me', phone: '98765 43210', platform: AdPlatform.youtube);
    s.setLeadStatus(l, LeadStatus.booked);
    s.addNote(l, 'Site visit Sunday');
    s.updateProfile(name: 'Asha Rao');
    s.dispose();
    await Future<void>.delayed(Duration.zero);

    final s2 = AppState(await Repository.open());
    await s2.load();
    final again = s2.leadById(l.id)!;
    expect(again.name, 'Persist Me');
    expect(again.phone, '9876543210');
    expect(again.status, LeadStatus.booked);
    expect(again.activity.any((a) => a.text == 'Site visit Sunday'), isTrue);
    expect(s2.profile.name, 'Asha Rao');
    expect(s2.totalLeads, 129);
    s2.dispose();
  });

  test('delete with undo restores the lead in place', () async {
    final s = await freshState();
    final target = s.leads[3];
    final undo = s.deleteLead(target);
    expect(s.leadById(target.id), isNull);
    undo();
    expect(s.leads[3], target);
    s.dispose();
  });

  test('search matches name, phone digits and ad title', () async {
    final s = await freshState();
    expect(s.queryLeads(query: 'vikram').length, 1);
    expect(s.queryLeads(query: '98450 12849').single.name, 'Vikramaditya Kulkarni');
    expect(s.queryLeads(query: 'valley view').length, 14);
    expect(s.queryLeads(platform: AdPlatform.facebook, statuses: {LeadStatus.warm}).every(
          (l) => l.platform == AdPlatform.facebook && l.status == LeadStatus.warm,
        ), isTrue);
    s.dispose();
  });
}
