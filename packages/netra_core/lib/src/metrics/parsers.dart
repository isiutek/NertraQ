/// Parser keluaran perintah Linux standar untuk metrik server tanpa agen.
///
/// Semua fungsi menerima teks mentah dari server dan tidak pernah melempar
/// exception untuk input yang rusak; nilai yang tidak terbaca menjadi `null`
/// atau daftar kosong.
library;

/// Satu perintah gabungan yang dijalankan per interval untuk mengambil metrik.
///
/// Keluaran dipisahkan oleh penanda `@@NAMA` agar bisa dipecah oleh
/// [parseMetricsSnapshot].
const metricsCommand = "LC_ALL=C sh -c '"
    'echo @@MEM; cat /proc/meminfo; '
    'echo @@STAT; head -n 1 /proc/stat; '
    'echo @@LOAD; cat /proc/loadavg; '
    'echo @@UPTIME; cat /proc/uptime; '
    'echo @@DF; df -P -k 2>/dev/null'
    "'";

class MemoryInfo {
  const MemoryInfo({
    required this.totalKb,
    required this.availableKb,
    required this.swapTotalKb,
    required this.swapFreeKb,
  });

  final int totalKb;
  final int availableKb;
  final int swapTotalKb;
  final int swapFreeKb;

  int get usedKb => totalKb - availableKb;
  double get usedPercent => totalKb == 0 ? 0 : usedKb * 100 / totalKb;
  double get swapUsedPercent =>
      swapTotalKb == 0 ? 0 : (swapTotalKb - swapFreeKb) * 100 / swapTotalKb;
}

/// Membaca isi `/proc/meminfo`.
MemoryInfo? parseMemInfo(String text) {
  final values = <String, int>{};
  for (final line in text.split('\n')) {
    final m = RegExp(r'^(\w+(?:\(\w+\))?):\s+(\d+)').firstMatch(line.trim());
    if (m != null) values[m.group(1)!] = int.parse(m.group(2)!);
  }
  final total = values['MemTotal'];
  if (total == null) return null;
  final available = values['MemAvailable'] ??
      (values['MemFree'] ?? 0) +
          (values['Buffers'] ?? 0) +
          (values['Cached'] ?? 0);
  return MemoryInfo(
    totalKb: total,
    availableKb: available,
    swapTotalKb: values['SwapTotal'] ?? 0,
    swapFreeKb: values['SwapFree'] ?? 0,
  );
}

/// Waktu CPU kumulatif dari baris `cpu` di `/proc/stat`.
class CpuTimes {
  const CpuTimes({required this.idle, required this.total});

  /// idle + iowait.
  final int idle;

  /// Jumlah user, nice, system, idle, iowait, irq, softirq, steal.
  final int total;
}

/// Membaca baris agregat `cpu ...` dari `/proc/stat`.
CpuTimes? parseCpuStat(String text) {
  for (final line in text.split('\n')) {
    final parts = line.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first != 'cpu') continue;
    final nums = parts.skip(1).take(8).map(int.tryParse).toList();
    if (nums.length < 4 || nums.any((n) => n == null)) return null;
    final v = nums.cast<int>();
    final idle = v[3] + (v.length > 4 ? v[4] : 0);
    final total = v.fold<int>(0, (a, b) => a + b);
    return CpuTimes(idle: idle, total: total);
  }
  return null;
}

/// Persentase pemakaian CPU di antara dua cuplikan `/proc/stat`.
double cpuUsagePercent(CpuTimes previous, CpuTimes current) {
  final dTotal = current.total - previous.total;
  final dIdle = current.idle - previous.idle;
  if (dTotal <= 0) return 0;
  final usage = (1 - dIdle / dTotal) * 100;
  return usage.clamp(0, 100).toDouble();
}

class LoadAverage {
  const LoadAverage(this.one, this.five, this.fifteen);

  final double one;
  final double five;
  final double fifteen;
}

/// Membaca `/proc/loadavg`, misalnya `0.52 0.58 0.59 1/387 12345`.
LoadAverage? parseLoadAvg(String text) {
  final parts = text.trim().split(RegExp(r'\s+'));
  if (parts.length < 3) return null;
  final values = parts.take(3).map(double.tryParse).toList();
  if (values.any((v) => v == null)) return null;
  return LoadAverage(values[0]!, values[1]!, values[2]!);
}

/// Membaca `/proc/uptime`, misalnya `350735.47 234388.90`.
Duration? parseUptime(String text) {
  final first = text.trim().split(RegExp(r'\s+')).first;
  final seconds = double.tryParse(first);
  if (seconds == null) return null;
  return Duration(milliseconds: (seconds * 1000).round());
}

class DiskUsage {
  const DiskUsage({
    required this.filesystem,
    required this.totalKb,
    required this.usedKb,
    required this.availableKb,
    required this.mountPoint,
  });

  final String filesystem;
  final int totalKb;
  final int usedKb;
  final int availableKb;
  final String mountPoint;

  double get usedPercent {
    final denominator = usedKb + availableKb;
    return denominator == 0 ? 0 : usedKb * 100 / denominator;
  }

  /// Sistem berkas virtual yang biasanya tidak perlu ditampilkan.
  bool get isPseudo =>
      const {
        'tmpfs',
        'devtmpfs',
        'overlay',
        'squashfs',
        'udev',
        'none',
        'shm',
      }.contains(filesystem) ||
      mountPoint.startsWith('/snap/') ||
      mountPoint.startsWith('/run') ||
      mountPoint.startsWith('/sys') ||
      mountPoint.startsWith('/proc') ||
      mountPoint.startsWith('/dev');
}

/// Membaca keluaran `df -P -k` (format POSIX, satuan 1024 byte).
List<DiskUsage> parseDfPosix(String text) {
  final result = <DiskUsage>[];
  final lines = text.split('\n');
  for (final line in lines) {
    final parts = line.trim().split(RegExp(r'\s+'));
    if (parts.length < 6 || parts.first == 'Filesystem') continue;
    final total = int.tryParse(parts[1]);
    final used = int.tryParse(parts[2]);
    final available = int.tryParse(parts[3]);
    if (total == null || used == null || available == null) continue;
    result.add(DiskUsage(
      filesystem: parts[0],
      totalKb: total,
      usedKb: used,
      availableKb: available,
      // Titik mount boleh mengandung spasi.
      mountPoint: parts.sublist(5).join(' '),
    ));
  }
  return result;
}

/// Hasil satu putaran [metricsCommand].
class MetricsSnapshot {
  const MetricsSnapshot({
    this.memory,
    this.cpu,
    this.load,
    this.uptime,
    this.disks = const [],
  });

  final MemoryInfo? memory;
  final CpuTimes? cpu;
  final LoadAverage? load;
  final Duration? uptime;
  final List<DiskUsage> disks;

  /// Disk dengan pemakaian tertinggi di antara sistem berkas nyata.
  DiskUsage? get fullestDisk {
    DiskUsage? best;
    for (final d in disks.where((d) => !d.isPseudo)) {
      if (best == null || d.usedPercent > best.usedPercent) best = d;
    }
    return best;
  }
}

/// Memecah keluaran [metricsCommand] menjadi [MetricsSnapshot].
MetricsSnapshot parseMetricsSnapshot(String output) {
  final sections = <String, StringBuffer>{};
  StringBuffer? current;
  for (final line in output.split('\n')) {
    final marker = RegExp(r'^@@([A-Z]+)\s*$').firstMatch(line.trim());
    if (marker != null) {
      current = sections.putIfAbsent(marker.group(1)!, StringBuffer.new);
    } else {
      current?.writeln(line);
    }
  }
  String section(String name) => sections[name]?.toString() ?? '';
  return MetricsSnapshot(
    memory: parseMemInfo(section('MEM')),
    cpu: parseCpuStat(section('STAT')),
    load: parseLoadAvg(section('LOAD')),
    uptime: parseUptime(section('UPTIME')),
    disks: parseDfPosix(section('DF')),
  );
}
