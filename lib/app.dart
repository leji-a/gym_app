import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_app/core/app_constants.dart';
import 'package:gym_app/providers/theme_provider.dart';
import 'package:gym_app/screens/main_shell.dart';
import 'package:gym_app/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class GymApp extends ConsumerWidget {
  const GymApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(themeSettingsProvider);

    return MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      // La app está solo en español: se fija el idioma y se cargan las
      // traducciones de los widgets de Material.
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: AppTheme.build(accent: settings.accent, mode: settings.mode),
      home: const MainShell(),
    );
  }
}
