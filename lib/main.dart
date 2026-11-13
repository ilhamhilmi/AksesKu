import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/env.dart';
import 'core/data/place_repository.dart';
import 'design_system/app_theme.dart';
import 'features/auth/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  PlaceRepository? placeRepository;
  SupabaseClient? client;
  if (Env.hasSupabaseConfig) {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabaseAnonKey,
    );
    client = Supabase.instance.client;
    placeRepository = SupabasePlaceRepository(client);
  }

  runApp(RangkulApp(placeRepository: placeRepository, client: client));
}

class RangkulApp extends StatelessWidget {
  const RangkulApp({super.key, this.placeRepository, this.client});

  final PlaceRepository? placeRepository;
  final SupabaseClient? client;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AksesKu',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: AuthGate(placeRepository: placeRepository, client: client),
    );
  }
}
