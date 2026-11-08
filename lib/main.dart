import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/env.dart';
import 'core/data/place_repository.dart';
import 'design_system/app_theme.dart';
import 'features/shell/dock_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  PlaceRepository? placeRepository;
  if (Env.hasSupabaseConfig) {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabaseAnonKey,
    );
    placeRepository = SupabasePlaceRepository(Supabase.instance.client);
  }

  runApp(RangkulApp(placeRepository: placeRepository));
}

class RangkulApp extends StatelessWidget {
  const RangkulApp({super.key, this.placeRepository});

  final PlaceRepository? placeRepository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rangkul',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: DockShell(placeRepository: placeRepository),
    );
  }
}
