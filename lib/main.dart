import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'l10n/app_localizations.dart';
import 'screens/onboarding_screen.dart';
import 'screens/lobby_screen.dart';
import 'screens/splash_screen.dart';
import 'services/db_service.dart';
import 'theme.dart';
import 'ui/responsive.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  await DBService.init();

  // The OFL wants its text shipped with the fonts.
  LicenseRegistry.addLicense(() async* {
    for (final (family, file) in const [
      ('Instrument Sans', 'OFL-InstrumentSans.txt'),
      ('Jersey 15', 'OFL-Jersey15.txt'),
    ]) {
      final text = await rootBundle.loadString('assets/fonts/$file');
      yield LicenseEntryWithLineBreaks([family], text);
    }
    yield const LicenseEntryWithLineBreaks(
      ['Chess pieces'],
      'The "pixel" set by therealqtpi, from Lichess.\n'
      'https://github.com/lichess-org/lila\n\n'
      'AGPL-3.0 or later, the same license as AeroChess.',
    );
    yield LicenseEntryWithLineBreaks(
        ['AeroChess'], await rootBundle.loadString('LICENSE'));
  });

  // Before the first frame, otherwise phones flash landscape.
  final view = WidgetsBinding.instance.platformDispatcher.views.first;
  final shortestSide = view.physicalSize.shortestSide / view.devicePixelRatio;
  if (shortestSide < Responsive.tabletShortestSide) {
    await SystemChrome.setPreferredOrientations(
        const [DeviceOrientation.portraitUp]);
  }

  runApp(const AeroChessApp());
}

class AeroChessApp extends StatelessWidget {
  const AeroChessApp({super.key});

  @override
  Widget build(BuildContext context) {
    final hasUsername = DBService.getUsername() != null;
    final scheme = AppTheme.darkTheme.colorScheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Without a colour the navigation bar flashes white.
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: scheme.surface,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
      child: MaterialApp(
        title: 'AeroChess',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) =>
            OrientationPolicy(child: child ?? const SizedBox.shrink()),
        home: SplashScreen(
          next: hasUsername ? const LobbyScreen() : const OnboardingScreen(),
        ),
      ),
    );
  }
}
