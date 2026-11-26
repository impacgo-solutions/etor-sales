import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'data/repository.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/shell.dart';
import 'state/app_state.dart';
import 'widgets/toast.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('en_IN');
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final state = AppState(await Repository.open());
  await state.load();

  runApp(
    ChangeNotifierProvider.value(value: state, child: const EtorSalesApp()),
  );
}

class EtorSalesApp extends StatelessWidget {
  const EtorSalesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Etor Sales',
      debugShowCheckedModeBanner: false,
      navigatorKey: rootNavigatorKey,
      theme: AppTheme.light,
      themeMode: ThemeMode.light,
      builder: (context, child) {
        // Respect accessibility text scaling but cap it so layouts stay intact.
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: mq.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.2)),
          child: child!,
        );
      },
      home: Selector<AppState, bool>(
        selector: (_, s) => s.onboarded,
        builder: (_, onboarded, _) => AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          child: onboarded ? const Shell(key: ValueKey('shell')) : const OnboardingScreen(key: ValueKey('onboarding')),
        ),
      ),
    );
  }
}
