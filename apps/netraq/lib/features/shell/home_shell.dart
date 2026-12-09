import 'package:flutter/material.dart';

import '../placeholders/coming_soon_screen.dart';
import '../servers/server_list_screen.dart';
import '../servers/server_summary.dart';

/// Kerangka navigasi utama: 4 tab di bilah bawah.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  late final List<ServerSummary> _servers = demoServers();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          ServerListScreen(servers: _servers),
          const ComingSoonScreen(
            title: 'Terminal',
            icon: Icons.terminal,
            description:
                'Terminal SSH multi-tab dengan tmux dan snippet perintah hadir di fase MVP.',
          ),
          const ComingSoonScreen(
            title: 'File',
            icon: Icons.folder_outlined,
            description:
                'File manager SFTP dengan editor dan diff sebelum simpan hadir di fase MVP.',
          ),
          const ComingSoonScreen(
            title: 'Aktivitas',
            icon: Icons.history,
            description:
                'Alert dan audit log semua aksi di server akan tampil di sini.',
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.dns_outlined),
              selectedIcon: Icon(Icons.dns),
              label: 'Server'),
          NavigationDestination(icon: Icon(Icons.terminal), label: 'Terminal'),
          NavigationDestination(
              icon: Icon(Icons.folder_outlined),
              selectedIcon: Icon(Icons.folder),
              label: 'File'),
          NavigationDestination(icon: Icon(Icons.history), label: 'Aktivitas'),
        ],
      ),
    );
  }
}
