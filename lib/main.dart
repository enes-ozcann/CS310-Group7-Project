import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_ui/material_ui.dart' as mui;
import 'ab_alara/ab_theme.dart';
import 'ab_alara/ab_dark_theme.dart';
import 'ab_alara/ab_planner_extension.dart';
import 'ab_alara/step3/ab_theme_provider.dart';
import 'bc_baler/bc_app_shell.dart';
import 'bc_baler/services/bc_trip_provider.dart';
import 'eo_enes/providers/eo_explore_provider.dart';
import 'eo_enes/providers/eo_weather_provider.dart';
import 'firebase_options.dart';
import 'ne_nehir/ne_main.dart';
import 'ne_nehir/providers/ne_auth_providers.dart';
import 'ss_seyma/providers/ss_budget_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);


  // Alara: load the app's device-local theme preference.
  SharedPreferences? preferences;
  try {
    preferences = await SharedPreferences.getInstance();
  } catch (_) {
    // The app still works if local preferences are unavailable.
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => AbThemeProvider(preferences)),
        ChangeNotifierProvider(create: (_) => ExploreProvider()),
        ChangeNotifierProvider(create: (_) => WeatherProvider()),
        ChangeNotifierProvider(create: (_) => BcTripProvider()),
        ChangeNotifierProvider(create: (_) => BudgetProvider()),
      ],
      child: const SmartPackApp(),
    ),
  );
}

//***************************************************************/

class SmartPackApp extends StatelessWidget {
  const SmartPackApp({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    return MaterialApp(
      localizationsDelegates: [
        mui.DefaultMaterialLocalizations.delegate,
      ],
      builder: (context, child) {
        return mui.ScaffoldMessenger(child: child!);
      },
      debugShowCheckedModeBanner: false,
      title: 'smartPack',
      theme: appTheme,
      darkTheme: appDarkTheme,
      themeMode: context.watch<AbThemeProvider>().mode,
      themeAnimationDuration: Duration.zero,
      home: authProvider.isLoading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : authProvider.user == null
              ? const LoginScreen()
              : const AbPlannerExtension(child: AppShell()),
    );
  }
}
