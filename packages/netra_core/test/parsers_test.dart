import 'package:netra_core/netra_core.dart';
import 'package:test/test.dart';

const _meminfo = '''
MemTotal:        8000000 kB
MemFree:          500000 kB
MemAvailable:    2000000 kB
Buffers:          100000 kB
Cached:          1500000 kB
SwapCached:            0 kB
SwapTotal:       1000000 kB
SwapFree:         750000 kB
''';

const _df = '''
Filesystem     1024-blocks     Used Available Capacity Mounted on
udev               4000000        0   4000000       0% /dev
/dev/vda1         50000000 40000000  10000000      80% /
/dev/vdb1        100000000 10000000  90000000      10% /mnt/data cadangan
tmpfs               800000     1000    799000       1% /run
''';

void main() {
  test('parseMemInfo memakai MemAvailable', () {
    final m = parseMemInfo(_meminfo)!;
    expect(m.totalKb, 8000000);
    expect(m.availableKb, 2000000);
    expect(m.usedPercent, closeTo(75, 0.001));
    expect(m.swapUsedPercent, closeTo(25, 0.001));
  });

  test('parseMemInfo tanpa MemAvailable (kernel lama)', () {
    final m = parseMemInfo(
        'MemTotal: 1000 kB\nMemFree: 100 kB\nBuffers: 100 kB\nCached: 300 kB\n')!;
    expect(m.availableKb, 500);
  });

  test('parseMemInfo input rusak', () {
    expect(parseMemInfo('sampah'), isNull);
  });

  test('pemakaian CPU dari dua cuplikan /proc/stat', () {
    final a = parseCpuStat('cpu  100 0 100 700 100 0 0 0 0 0\ncpu0 1 2 3 4')!;
    final b = parseCpuStat('cpu  150 0 150 750 150 0 0 0 0 0')!;
    // Selisih total 200, selisih idle (idle+iowait) 100 → 50%.
    expect(cpuUsagePercent(a, b), closeTo(50, 0.001));
    expect(cpuUsagePercent(b, a), 0);
  });

  test('parseLoadAvg dan parseUptime', () {
    final l = parseLoadAvg('0.52 0.58 0.59 1/387 12345\n')!;
    expect(l.one, 0.52);
    expect(l.fifteen, 0.59);
    expect(parseUptime('3600.50 100.00'),
        const Duration(seconds: 3600, milliseconds: 500));
    expect(parseLoadAvg(''), isNull);
    expect(parseUptime(''), isNull);
  });

  test('parseDfPosix membaca titik mount berspasi dan menandai pseudo-fs', () {
    final disks = parseDfPosix(_df);
    expect(disks, hasLength(4));
    expect(disks[2].mountPoint, '/mnt/data cadangan');
    expect(disks.where((d) => !d.isPseudo).map((d) => d.mountPoint),
        ['/', '/mnt/data cadangan']);
    expect(disks[1].usedPercent, closeTo(80, 0.001));
  });

  test('parseMetricsSnapshot memecah keluaran perintah gabungan', () {
    const output = '@@MEM\n$_meminfo@@STAT\ncpu  1 2 3 4 5 6 7 8 0 0\n'
        '@@LOAD\n1.00 0.50 0.25 2/100 999\n@@UPTIME\n86400.00 1.00\n@@DF\n$_df';
    final s = parseMetricsSnapshot(output);
    expect(s.memory?.totalKb, 8000000);
    expect(s.cpu?.total, 36);
    expect(s.load?.one, 1.0);
    expect(s.uptime, const Duration(days: 1));
    expect(s.fullestDisk?.mountPoint, '/');
  });
}
