import 'package:flutter/material.dart';

import 'design/theme.dart';
import 'features/shell/home_shell.dart';

class NetraQApp extends StatelessWidget {
  const NetraQApp({super.key, this.themeMode = ThemeMode.dark});

  /// Mode gelap adalah default: aplikasi ini sering dibuka malam hari saat ada alert.
  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NetraQ',
      debugShowCheckedModeBanner: false,
      theme: NetraTheme.light(),
      darkTheme: NetraTheme.dark(),
      themeMode: themeMode,
      home: const HomeShell(),
    );
  }
}
