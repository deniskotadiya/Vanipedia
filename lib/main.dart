import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'services/wiki_api.dart';
import 'state/audio_controller.dart';
import 'state/library_controller.dart';
import 'state/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final wikiApi = WikiApi();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsController(prefs)),
        ChangeNotifierProvider(create: (_) => LibraryController(prefs)),
        Provider<WikiApi>.value(value: wikiApi),
        ChangeNotifierProvider(create: (_) => AudioController(prefs, wikiApi)),
      ],
      child: const VanipediaApp(),
    ),
  );
}
