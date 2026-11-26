import 'package:etor_sales/data/models/media.dart';
import 'package:etor_sales/data/repository.dart';
import 'package:etor_sales/main.dart';
import 'package:etor_sales/screens/boost/boost_sheet.dart';
import 'package:etor_sales/screens/leads/lead_details_screen.dart';
import 'package:etor_sales/screens/leads/lead_form_screen.dart';
import 'package:etor_sales/screens/notifications/notifications_screen.dart';
import 'package:etor_sales/screens/profile/profile_screen.dart';
import 'package:etor_sales/screens/upload/upload_details_screen.dart';
import 'package:etor_sales/screens/upload/upload_screen.dart';
import 'package:etor_sales/screens/uploads/all_uploads_screen.dart';
import 'package:etor_sales/state/app_state.dart';
import 'package:etor_sales/widgets/media_view.dart';
import 'package:etor_sales/widgets/toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _boot(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(400, 900));
  late AppState state;
  await tester.runAsync(() async {
    state = AppState(await Repository.open());
    await state.load();
    state.setSimulateLeads(false);
    state.completeOnboarding();
  });
  await tester.pumpWidget(ChangeNotifierProvider.value(value: state, child: const EtorSalesApp()));
  await tester.pump(const Duration(seconds: 2));
  return state;
}

Future<void> _teardown(WidgetTester tester, AppState state) async {
  Toast.hide();
  state.dispose();
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Home renders stats & uploads; Leads tab lists the pipeline', (tester) async {
    final state = await _boot(tester);

    expect(find.text('Etor Sales'), findsOneWidget);
    expect(find.textContaining('Hi, Ravi'), findsOneWidget);
    expect(find.text('My Uploads'), findsOneWidget);
    expect(find.text('Green Acres Plot Tour'), findsOneWidget);
    expect(find.text('Boost Campaign'), findsWidgets);

    await tester.tap(find.text('Leads').last);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('128 buyers in your pipeline'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('128'), findsOneWidget);
    expect(find.text('Vikramaditya Kulkarni'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Rajesh');
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Rajesh Murthy'), findsOneWidget);
    expect(find.text('Vikramaditya Kulkarni'), findsNothing);

    await _teardown(tester, state);
  });

  testWidgets('every secondary screen lays out without overflow', (tester) async {
    final state = await _boot(tester);
    final nav = rootNavigatorKey.currentState!;
    final lead = state.leads.first;
    final upload = state.uploadById('up_green_acres')!;

    Future<void> visit(Widget screen) async {
      nav.push(MaterialPageRoute(builder: (_) => screen));
      await tester.pump(const Duration(seconds: 1));
      nav.pop();
      await tester.pump(const Duration(seconds: 1));
    }

    await visit(LeadDetailsScreen(leadId: lead.id));
    await visit(LeadFormScreen(existing: lead));
    await visit(const LeadFormScreen());
    await visit(const UploadScreen());
    await visit(const UploadDetailsScreen(media: MediaRef(uri: 'x', isVideo: true, durationSec: 45, fileName: 'green_acres_tour.mp4', sizeBytes: 44040192)));
    await visit(UploadDetailsScreen(existing: upload));
    await visit(const NotificationsScreen());
    await visit(const ProfileScreen());
    await visit(const AllUploadsScreen());

    BoostSheet.show(nav.context, upload);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Where to show?'), findsOneWidget);
    expect(find.text('Boost Now'), findsOneWidget);
    nav.pop();
    await tester.pump(const Duration(seconds: 1));

    await _teardown(tester, state);
  });

  testWidgets('first launch shows the welcome tour, then Home', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    late AppState state;
    await tester.runAsync(() async {
      state = AppState(await Repository.open());
      await state.load();
      state.setSimulateLeads(false);
    });
    expect(state.onboarded, isFalse);

    await tester.pumpWidget(ChangeNotifierProvider.value(value: state, child: const EtorSalesApp()));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Turn plot tours'), findsOneWidget);

    await tester.tap(find.text('Next'));
    for (var f = 0; f < 30; f++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.tap(find.text('Next'));
    for (var f = 0; f < 30; f++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Get started'), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pump(const Duration(seconds: 2));
    expect(state.onboarded, isTrue);
    expect(find.text('My Uploads'), findsOneWidget);
    // Uncontacted "New" leads surface as a call-to-action on Home.
    expect(find.textContaining('waiting'), findsOneWidget);

    await _teardown(tester, state);
  });

  testWidgets('New Upload: select shows preview, tips can be dismissed and stay hidden', (tester) async {
    final state = await _boot(tester);
    rootNavigatorKey.currentState!.push(MaterialPageRoute(builder: (_) => const UploadScreen()));
    for (var f = 0; f < 30; f++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('Tap to select photo or video'), findsOneWidget);
    expect(find.text('Tips for more leads'), findsOneWidget);

    // Selecting a recent swaps the drop zone for a preview + Next bar.
    await tester.tap(find.byType(MediaView).first);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Selected'), findsOneWidget);
    expect(find.text('Next: Add Details'), findsOneWidget);

    // Dismiss tips via the X.
    await tester.ensureVisible(find.bySemanticsLabel('Hide tips'));
    await tester.tap(find.bySemanticsLabel('Hide tips'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Tips for more leads'), findsNothing);
    expect(state.showUploadTips, isFalse);

    // Persists across restarts.
    late AppState reloaded;
    await tester.runAsync(() async {
      reloaded = AppState(await Repository.open());
      await reloaded.load();
    });
    expect(reloaded.showUploadTips, isFalse);
    reloaded.dispose();

    await _teardown(tester, state);
  });
}
