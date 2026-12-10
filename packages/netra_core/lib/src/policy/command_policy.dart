import '../risk/risk_level.dart';

/// Satu alasan mengapa sebuah perintah dinilai berisiko.
class PolicyFinding {
  const PolicyFinding(this.level, this.reason, {this.blocked = false});

  final RiskLevel level;
  final String reason;

  /// Bila `true`, perintah ditolak dan tidak boleh dijalankan sama sekali.
  final bool blocked;

  @override
  String toString() => '${level.label}${blocked ? ' (diblokir)' : ''}: $reason';
}

/// Hasil evaluasi [CommandPolicy] atas satu perintah shell.
class PolicyDecision {
  const PolicyDecision({
    required this.command,
    required this.level,
    required this.findings,
  });

  final String command;
  final RiskLevel level;
  final List<PolicyFinding> findings;

  /// Perintah ditolak bila ada satu saja temuan yang memblokir.
  bool get blocked => findings.any((f) => f.blocked);

  bool get needsConfirmation => level.needsConfirmation;

  List<String> get reasons => [for (final f in findings) f.reason];
}

/// Policy engine: menilai risiko perintah shell sebelum dikirim ke server.
///
/// Dipakai untuk tombol aksi, runbook, dan usulan asisten AI. Terminal
/// interaktif tidak melewati engine ini karena pengguna mengetik sendiri.
///
/// Keterbatasan yang disadari: pemecahan segmen tidak memahami tanda kutip
/// bersarang atau substitusi `$(...)`. Karena itu perintah yang tidak dikenal
/// selalu dinilai minimal [RiskLevel.medium] (perlu konfirmasi).
class CommandPolicy {
  const CommandPolicy();

  static final _pipeToShell = RegExp(
    r'\b(curl|wget|fetch)\b[^|]*\|\s*(sudo\s+(-\S+\s+)*)?(ba|z|da|k|fi)?sh\b',
  );
  static final _base64ToShell = RegExp(
    r'base64\s+(-d|--decode)\b[^|]*\|\s*(sudo\s+)?(ba|z|da)?sh\b',
  );
  static final _forkBomb = RegExp(r':\(\)\s*\{\s*:\s*\|\s*:\s*&\s*\}\s*;\s*:');
  static final _blockDevice =
      RegExp(r'/dev/(sd[a-z]|nvme\d|vd[a-z]|xvd[a-z]|hd[a-z]|mmcblk\d)');
  static final _redirectToDevice = RegExp(
    r'>\s*/dev/(sd[a-z]|nvme\d|vd[a-z]|xvd[a-z]|hd[a-z]|mmcblk\d)',
  );
  static final _fileRedirect = RegExp(r'(?<![0-9&])>>?\s*(?!/dev/null|&)\S');
  static final _segmentSeparator = RegExp(r'\s*(?:&&|\|\||;|\||\n)\s*');

  /// Direktori yang tidak boleh dihapus atau diubah izinnya secara rekursif.
  static const protectedPaths = {
    '/',
    '/*',
    '~',
    '/bin',
    '/boot',
    '/dev',
    '/etc',
    '/home',
    '/lib',
    '/lib64',
    '/opt',
    '/proc',
    '/root',
    '/sbin',
    '/srv',
    '/sys',
    '/usr',
    '/var',
  };

  /// Perintah yang hanya membaca keadaan server.
  static const readOnlyCommands = {
    'cat',
    'date',
    'df',
    'dig',
    'du',
    'echo',
    'file',
    'free',
    'grep',
    'head',
    'hostname',
    'hostnamectl',
    'id',
    'journalctl',
    'last',
    'lastb',
    'less',
    'ls',
    'lsblk',
    'lscpu',
    'netstat',
    'nproc',
    'openssl',
    'ping',
    'ps',
    'pwd',
    'ss',
    'stat',
    'tail',
    'top',
    'uname',
    'uptime',
    'w',
    'wc',
    'which',
    'who',
    'whoami',
  };

  static const _sshServices = {'ssh', 'sshd', 'ssh.service', 'sshd.service'};

  /// Perintah yang dianalisis argumennya di [_evaluateSegment]. Bila analisis
  /// tidak menemukan risiko (misalnya `systemctl status`), perintah dianggap aman.
  static const _analyzedCommands = {
    'adduser',
    'apk',
    'apt',
    'apt-get',
    'chgrp',
    'chmod',
    'chown',
    'crontab',
    'dd',
    'deluser',
    'dnf',
    'docker',
    'fdisk',
    'find',
    'gdisk',
    'halt',
    'init',
    'ip6tables',
    'iptables',
    'journalctl',
    'kill',
    'killall',
    'mkfs',
    'mkswap',
    'nft',
    'pacman',
    'parted',
    'passwd',
    'pkill',
    'podman',
    'poweroff',
    'reboot',
    'rm',
    'sed',
    'service',
    'sgdisk',
    'shred',
    'shutdown',
    'systemctl',
    'tee',
    'telinit',
    'ufw',
    'useradd',
    'userdel',
    'usermod',
    'wipefs',
    'yum',
    'zypper',
  };

  /// Menilai satu perintah. Tidak pernah melempar exception.
  PolicyDecision evaluate(String command) {
    final normalized = command.trim().replaceAll(RegExp(r'[ \t]+'), ' ');
    final findings = <PolicyFinding>[];

    if (normalized.isEmpty) {
      return PolicyDecision(
          command: command, level: RiskLevel.safe, findings: const []);
    }

    if (_pipeToShell.hasMatch(normalized) ||
        _base64ToShell.hasMatch(normalized)) {
      findings.add(const PolicyFinding(
        RiskLevel.critical,
        'Menjalankan skrip dari internet atau data tersandi tanpa diperiksa',
        blocked: true,
      ));
    }
    if (_forkBomb.hasMatch(normalized)) {
      findings.add(const PolicyFinding(
        RiskLevel.critical,
        'Fork bomb: akan menghabiskan seluruh proses server',
        blocked: true,
      ));
    }
    if (_redirectToDevice.hasMatch(normalized)) {
      findings.add(const PolicyFinding(
        RiskLevel.critical,
        'Menulis langsung ke disk mentah akan merusak sistem berkas',
        blocked: true,
      ));
    }

    var allReadOnly = true;
    for (final segment in normalized.split(_segmentSeparator)) {
      if (segment.isEmpty) continue;
      final tokens = _stripPrefixes(tokenize(segment));
      if (tokens.isEmpty) continue;
      final segmentFindings = _evaluateSegment(tokens, segment);
      findings.addAll(segmentFindings);
      final name = _basename(tokens.first);
      final writesFile = _fileRedirect.hasMatch(segment);
      final known =
          readOnlyCommands.contains(name) || _analyzedCommands.contains(name);
      if (!known || writesFile || segmentFindings.isNotEmpty) {
        allReadOnly = false;
      }
      if (writesFile && segmentFindings.isEmpty) {
        final target = _redirectTarget(segment);
        if (target != null && target.startsWith('/etc/')) {
          findings.add(PolicyFinding(
              RiskLevel.high, 'Menimpa berkas konfigurasi sistem $target'));
        } else {
          findings
              .add(const PolicyFinding(RiskLevel.medium, 'Menulis ke berkas'));
        }
      }
    }

    if (findings.isEmpty && !allReadOnly) {
      findings.add(const PolicyFinding(
        RiskLevel.medium,
        'Perintah tidak dikenal policy engine; perlu konfirmasi',
      ));
    }

    var level = RiskLevel.safe;
    for (final f in findings) {
      level = level.max(f.level);
    }
    return PolicyDecision(
        command: command, level: level, findings: List.unmodifiable(findings));
  }

  List<PolicyFinding> _evaluateSegment(List<String> t, String segment) {
    final name = _basename(t.first);
    final args = t.sublist(1);
    final out = <PolicyFinding>[];

    bool hasFlag(String short, [String? long]) => args.any(
          (a) =>
              (a.startsWith('-') &&
                  !a.startsWith('--') &&
                  a.substring(1).contains(short)) ||
              (long != null && a == long),
        );
    bool hasArg(String value) => args.contains(value);
    String? sub() =>
        args.firstWhere((a) => !a.startsWith('-'), orElse: () => '');

    switch (name) {
      case 'rm':
        final recursive = hasFlag('r', '--recursive') || hasFlag('R');
        final hitsProtected =
            args.any(protectedPaths.contains) || hasArg('--no-preserve-root');
        if (recursive && hitsProtected) {
          out.add(const PolicyFinding(
            RiskLevel.critical,
            'Menghapus direktori sistem secara rekursif',
            blocked: true,
          ));
        } else if (recursive) {
          out.add(const PolicyFinding(
              RiskLevel.high, 'Menghapus folder beserta seluruh isinya'));
        } else {
          out.add(const PolicyFinding(RiskLevel.medium, 'Menghapus berkas'));
        }
      case 'mkfs' || 'wipefs' || 'mkswap' || 'shred':
        out.add(const PolicyFinding(
          RiskLevel.critical,
          'Memformat atau menghapus isi perangkat penyimpanan',
          blocked: true,
        ));
      case 'fdisk' || 'parted' || 'sgdisk' || 'gdisk':
        out.add(
            const PolicyFinding(RiskLevel.high, 'Mengubah tabel partisi disk'));
      case 'dd':
        if (args.any((a) => a.startsWith('of=') && _blockDevice.hasMatch(a))) {
          out.add(const PolicyFinding(
            RiskLevel.critical,
            'Menulis langsung ke disk mentah dengan dd',
            blocked: true,
          ));
        } else {
          out.add(const PolicyFinding(
              RiskLevel.medium, 'Menyalin data tingkat rendah dengan dd'));
        }
      case 'chmod' || 'chown' || 'chgrp':
        final recursive = hasFlag('R', '--recursive');
        if (recursive && args.any(protectedPaths.contains)) {
          out.add(const PolicyFinding(
            RiskLevel.critical,
            'Mengubah izin atau pemilik direktori sistem secara rekursif',
            blocked: true,
          ));
        } else if (args.contains('777')) {
          out.add(const PolicyFinding(
              RiskLevel.high, 'Membuka izin 777 (siapa pun bisa menulis)'));
        } else {
          out.add(const PolicyFinding(
              RiskLevel.medium, 'Mengubah izin atau pemilik berkas'));
        }
      case 'shutdown' || 'reboot' || 'poweroff' || 'halt':
        out.add(const PolicyFinding(
            RiskLevel.high, 'Mematikan atau memulai ulang server'));
      case 'init' || 'telinit':
        if (hasArg('0') || hasArg('6')) {
          out.add(const PolicyFinding(
              RiskLevel.high, 'Mematikan atau memulai ulang server'));
        } else {
          out.add(const PolicyFinding(
              RiskLevel.medium, 'Mengubah runlevel sistem'));
        }
      case 'systemctl' || 'service':
        out.addAll(_systemctl(name, args));
      case 'kill' || 'pkill' || 'killall':
        if (name == 'kill' && hasArg('1')) {
          out.add(const PolicyFinding(
            RiskLevel.critical,
            'Mematikan proses init (PID 1) akan menjatuhkan server',
            blocked: true,
          ));
        } else if (args.any((a) => a == 'sshd' || a == 'ssh')) {
          out.add(const PolicyFinding(
              RiskLevel.high, 'Mematikan SSH bisa memutus akses Anda'));
        } else {
          out.add(const PolicyFinding(RiskLevel.medium, 'Menghentikan proses'));
        }
      case 'ufw':
        final action = sub();
        if (action == 'disable' || action == 'reset') {
          out.add(const PolicyFinding(
              RiskLevel.high, 'Mematikan atau mereset firewall'));
        } else if (action == 'deny' &&
            args.any((a) => a == '22' || a == 'ssh' || a == '22/tcp')) {
          out.add(const PolicyFinding(
              RiskLevel.high, 'Memblokir port SSH bisa mengunci Anda di luar'));
        } else if (action == 'status') {
          // Hanya membaca.
        } else {
          out.add(const PolicyFinding(
              RiskLevel.medium, 'Mengubah aturan firewall'));
        }
      case 'iptables' || 'ip6tables' || 'nft':
        if (hasFlag('F', '--flush') ||
            hasArg('flush') ||
            (hasFlag('P') && hasArg('DROP'))) {
          out.add(const PolicyFinding(RiskLevel.high,
              'Mengosongkan atau mengunci seluruh aturan firewall'));
        } else if (!(hasFlag('L', '--list') || hasArg('list'))) {
          out.add(const PolicyFinding(
              RiskLevel.medium, 'Mengubah aturan firewall'));
        }
      case 'userdel' || 'deluser' || 'passwd' || 'usermod':
        out.add(const PolicyFinding(
            RiskLevel.high, 'Mengubah atau menghapus akun pengguna'));
      case 'useradd' || 'adduser':
        out.add(const PolicyFinding(RiskLevel.medium, 'Membuat akun pengguna'));
      case 'crontab':
        if (hasFlag('r')) {
          out.add(const PolicyFinding(
              RiskLevel.high, 'Menghapus seluruh jadwal cron'));
        } else if (!hasFlag('l')) {
          out.add(
              const PolicyFinding(RiskLevel.medium, 'Mengubah jadwal cron'));
        }
      case 'apt' ||
            'apt-get' ||
            'dnf' ||
            'yum' ||
            'apk' ||
            'zypper' ||
            'pacman':
        out.addAll(_packageManager(args));
      case 'docker' || 'podman':
        out.addAll(_container(args));
      case 'journalctl':
        if (args.any((a) => a.startsWith('--vacuum') || a == '--rotate')) {
          out.add(const PolicyFinding(RiskLevel.medium, 'Menghapus log lama'));
        }
      case 'find':
        if (hasArg('-delete') || hasArg('-exec') || hasArg('-execdir')) {
          out.add(const PolicyFinding(RiskLevel.high,
              'find dengan -delete/-exec bisa mengubah banyak berkas'));
        }
      case 'sed':
        if (hasFlag('i', '--in-place') ||
            args.any((a) => a.startsWith('--in-place'))) {
          out.add(const PolicyFinding(
              RiskLevel.medium, 'Mengedit berkas langsung di tempat'));
        }
      case 'tee':
        out.add(const PolicyFinding(RiskLevel.medium, 'Menulis ke berkas'));
    }
    return out;
  }

  List<PolicyFinding> _systemctl(String name, List<String> args) {
    final positional = args.where((a) => !a.startsWith('-')).toList();
    if (positional.isEmpty) return const [];
    // `service nginx restart` vs `systemctl restart nginx`.
    final action = name == 'service' && positional.length > 1
        ? positional[1]
        : positional.first;
    final units = name == 'service'
        ? positional.take(1).toList()
        : positional.skip(1).toList();
    const readOnly = {
      'status',
      'is-active',
      'is-enabled',
      'is-failed',
      'list-units',
      'list-timers',
      'show',
      'cat'
    };
    if (readOnly.contains(action)) return const [];
    if (action == 'reboot' || action == 'poweroff' || action == 'halt') {
      return const [
        PolicyFinding(RiskLevel.high, 'Mematikan atau memulai ulang server')
      ];
    }
    final touchesSsh = units.any(_sshServices.contains);
    if (touchesSsh &&
        const {'stop', 'disable', 'mask', 'kill'}.contains(action)) {
      return const [
        PolicyFinding(RiskLevel.high,
            'Menghentikan SSH bisa memutus akses Anda ke server')
      ];
    }
    if (const {'stop', 'restart', 'disable', 'mask', 'kill', 'reload'}
        .contains(action)) {
      return const [PolicyFinding(RiskLevel.medium, 'Mengubah status layanan')];
    }
    return const [
      PolicyFinding(RiskLevel.medium, 'Mengubah konfigurasi layanan')
    ];
  }

  List<PolicyFinding> _packageManager(List<String> args) {
    final action = args.firstWhere((a) => !a.startsWith('-'), orElse: () => '');
    const removing = {'remove', 'purge', 'autoremove', 'erase', 'del'};
    const readOnly = {
      'list',
      'search',
      'show',
      'info',
      'policy',
      'check-update'
    };
    if (removing.contains(action)) {
      return const [
        PolicyFinding(RiskLevel.high,
            'Menghapus paket bisa mematikan layanan yang bergantung padanya')
      ];
    }
    if (readOnly.contains(action)) return const [];
    return const [
      PolicyFinding(RiskLevel.medium, 'Memasang atau memperbarui paket')
    ];
  }

  List<PolicyFinding> _container(List<String> args) {
    final positional = args.where((a) => !a.startsWith('-')).toList();
    final action = positional.isEmpty ? '' : positional.first;
    const readOnly = {
      'ps',
      'images',
      'logs',
      'inspect',
      'stats',
      'version',
      'info'
    };
    if (readOnly.contains(action)) return const [];
    if (action == 'system' && positional.contains('prune')) {
      return const [
        PolicyFinding(RiskLevel.high,
            'Membersihkan container, image, dan volume yang tidak dipakai')
      ];
    }
    if (action == 'volume' &&
        (positional.contains('rm') || positional.contains('prune'))) {
      return const [
        PolicyFinding(RiskLevel.high, 'Menghapus volume beserta datanya')
      ];
    }
    if (action == 'rm' || action == 'rmi') {
      return const [
        PolicyFinding(RiskLevel.high, 'Menghapus container atau image')
      ];
    }
    return const [PolicyFinding(RiskLevel.medium, 'Mengubah container')];
  }

  /// Memecah satu segmen perintah menjadi token, menghormati tanda kutip sederhana.
  static List<String> tokenize(String segment) {
    final tokens = <String>[];
    final buffer = StringBuffer();
    String? quote;
    for (final rune in segment.runes) {
      final ch = String.fromCharCode(rune);
      if (quote != null) {
        if (ch == quote) {
          quote = null;
        } else {
          buffer.write(ch);
        }
      } else if (ch == '"' || ch == "'") {
        quote = ch;
      } else if (ch == ' ' || ch == '\t') {
        if (buffer.isNotEmpty) {
          tokens.add(buffer.toString());
          buffer.clear();
        }
      } else {
        buffer.write(ch);
      }
    }
    if (buffer.isNotEmpty) tokens.add(buffer.toString());
    return tokens;
  }

  /// Membuang awalan yang tidak mengubah makna perintah: sudo, env, nohup, dll.
  static List<String> _stripPrefixes(List<String> tokens) {
    var i = 0;
    while (i < tokens.length) {
      final t = tokens[i];
      if (t == 'sudo' || t == 'doas') {
        i++;
        while (i < tokens.length && tokens[i].startsWith('-')) {
          final flag = tokens[i];
          i++;
          if ((flag == '-u' || flag == '-g') && i < tokens.length) i++;
        }
      } else if (t == 'env' ||
          t == 'nohup' ||
          t == 'time' ||
          t == 'nice' ||
          t == 'ionice') {
        i++;
      } else if (RegExp(r'^[A-Za-z_][A-Za-z0-9_]*=').hasMatch(t)) {
        i++;
      } else {
        break;
      }
    }
    return tokens.sublist(i);
  }

  static String _basename(String path) {
    final slash = path.lastIndexOf('/');
    final base = slash >= 0 ? path.substring(slash + 1) : path;
    // mkfs.ext4 → mkfs
    final dot = base.indexOf('.');
    return dot > 0 && base.startsWith('mkfs') ? 'mkfs' : base;
  }

  static String? _redirectTarget(String segment) {
    final m = RegExp(r'>>?\s*(\S+)').allMatches(segment).lastOrNull;
    return m?.group(1);
  }
}
