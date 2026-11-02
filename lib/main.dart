import 'package:flutter/material.dart';

import 'design_system/app_theme.dart';
import 'features/shell/dock_shell.dart';

void main() {
  runApp(const RangkulApp());
}

class RangkulApp extends StatelessWidget {
  const RangkulApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rangkul',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const DockShell(),
    );
  }
}
