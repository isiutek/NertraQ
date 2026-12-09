import 'package:flutter/material.dart';

/// Token warna NetraQ.
///
/// Dasarnya netral batu hangat (stone) dengan satu aksen teal. Warna status
/// hanya dipakai untuk status, sehingga merah selalu berarti ada masalah.
abstract final class NetraColors {
  static const stone50 = Color(0xFFFAFAF9);
  static const stone100 = Color(0xFFF5F5F4);
  static const stone200 = Color(0xFFE7E5E4);
  static const stone300 = Color(0xFFD6D3D1);
  static const stone400 = Color(0xFFA8A29E);
  static const stone500 = Color(0xFF78716C);
  static const stone600 = Color(0xFF57534E);
  static const stone700 = Color(0xFF44403C);
  static const stone800 = Color(0xFF292524);
  static const stone900 = Color(0xFF1C1917);
  static const stone950 = Color(0xFF0C0A09);

  static const accentLight =
      Color(0xFF0F766E); // teal-700, kontras AA di latar terang
  static const accentDark =
      Color(0xFF2DD4BF); // teal-400, kontras AA di latar gelap

  static const goodLight = Color(0xFF15803D);
  static const goodDark = Color(0xFF4ADE80);
  static const warningLight = Color(0xFFA16207);
  static const warningDark = Color(0xFFFACC15);
  static const criticalLight = Color(0xFFB91C1C);
  static const criticalDark = Color(0xFFF87171);
}

/// Skala spasi kelipatan 4.
abstract final class NetraSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

abstract final class NetraRadius {
  static const card = 12.0;
  static const control = 8.0;
  static const pill = 999.0;
}

abstract final class NetraMotion {
  static const fast = Duration(milliseconds: 150);
  static const normal = Duration(milliseconds: 250);
}

/// Warna status yang mengikuti tema terang/gelap.
@immutable
class NetraStatusColors extends ThemeExtension<NetraStatusColors> {
  const NetraStatusColors({
    required this.good,
    required this.warning,
    required this.critical,
    required this.neutral,
  });

  final Color good;
  final Color warning;
  final Color critical;
  final Color neutral;

  static const light = NetraStatusColors(
    good: NetraColors.goodLight,
    warning: NetraColors.warningLight,
    critical: NetraColors.criticalLight,
    neutral: NetraColors.stone500,
  );

  static const dark = NetraStatusColors(
    good: NetraColors.goodDark,
    warning: NetraColors.warningDark,
    critical: NetraColors.criticalDark,
    neutral: NetraColors.stone400,
  );

  static NetraStatusColors of(BuildContext context) =>
      Theme.of(context).extension<NetraStatusColors>() ?? dark;

  @override
  NetraStatusColors copyWith({
    Color? good,
    Color? warning,
    Color? critical,
    Color? neutral,
  }) {
    return NetraStatusColors(
      good: good ?? this.good,
      warning: warning ?? this.warning,
      critical: critical ?? this.critical,
      neutral: neutral ?? this.neutral,
    );
  }

  @override
  NetraStatusColors lerp(ThemeExtension<NetraStatusColors>? other, double t) {
    if (other is! NetraStatusColors) return this;
    return NetraStatusColors(
      good: Color.lerp(good, other.good, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      critical: Color.lerp(critical, other.critical, t)!,
      neutral: Color.lerp(neutral, other.neutral, t)!,
    );
  }
}

/// Gaya teks untuk angka metrik: angka tabular agar tidak "menari" saat berubah.
const metricFigures = [FontFeature.tabularFigures()];
