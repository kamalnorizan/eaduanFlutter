// Jana aset ikon dan splash daripada logo asal assets/SPRAduan.png.
//
//   dart run tool/generate_brand_assets.dart
//   dart run flutter_launcher_icons
//   dart run flutter_native_splash:create
//
// Logo asal (1254x1254, RGB tanpa alfa) mempunyai latar navy #062346 yang
// tertanam. Logo diasingkan daripada latar dengan "un-compositing": setiap
// piksel dimodelkan sebagai campuran navy dengan putih atau teal, lalu alfa dan
// warna asal dikira semula. Hasilnya boleh diletakkan di atas navy jenama
// (#0B2545) tanpa tepi kotak atau halo.
//
// Saiz dikawal oleh "jejari kandungan" = jarak piksel logo paling jauh dari
// pusat, sebagai nisbah lebar kanvas (logo asal: 0.41).
import 'dart:io';
import 'dart:math';

import 'package:image/image.dart' as img;

const _source = 'assets/SPRAduan.png';

/// Navy jenama (AppColors.navy).
const _navy = (0x0B, 0x25, 0x45);

void main() {
  final source = img.decodePng(File(_source).readAsBytesSync());
  if (source == null) {
    stderr.writeln('Gagal membaca $_source');
    exit(1);
  }

  final bg = _average(source, (x, y) => x < 60 || y < 60);
  final teal = _average(
    source,
    (x, y) => x >= 360 && x < 400 && y >= 330 && y < 400,
  );
  final bounds = _contentBounds(source, bg);
  stdout.writeln(
    'latar ${_hex(bg)}, teal ${_hex(teal)}, '
    'jejari kandungan ${bounds.radius.toStringAsFixed(0)} px',
  );

  // Ikon biasa / legacy (Android < 8): logo pada navy, jejari 0.40 — muat
  // dalam topeng bulat (0.5) pelancar.
  _write(
    'assets/icon/app_icon.png',
    _render(source, bg, teal, bounds, canvas: 1024, radius: 0.40, fill: _navy),
  );

  // Foreground adaptive icon (Android 8+): lutsinar, jejari 0.28 < zon selamat
  // 33/108 = 0.306, jadi perisai dan "SPR" tidak terpotong pada topeng bulat.
  _write(
    'assets/icon/app_icon_foreground.png',
    _render(source, bg, teal, bounds, canvas: 1024, radius: 0.28),
  );

  // Splash Android < 12 dan skrin semakan sesi Flutter: 768 px = 192 dp.
  _write(
    'assets/splash/splash_logo.png',
    _render(source, bg, teal, bounds, canvas: 768, radius: 0.41),
  );

  // Splash Android 12+: ikon 288 dp (1152 px), kandungan mesti dalam bulatan
  // 2/3 (jejari 0.333). Jejari 0.273 = saiz logo sama seperti splash_logo.
  _write(
    'assets/splash/splash_logo_android12.png',
    _render(source, bg, teal, bounds, canvas: 1152, radius: 0.273),
  );
}

typedef _Rgb = (double, double, double);

class _Bounds {
  _Bounds(this.cx, this.cy, this.radius);
  final double cx;
  final double cy;
  final double radius;
}

_Rgb _average(img.Image im, bool Function(int x, int y) where) {
  var r = 0.0, g = 0.0, b = 0.0;
  var n = 0;
  for (final p in im) {
    if (!where(p.x, p.y)) continue;
    r += p.r;
    g += p.g;
    b += p.b;
    n++;
  }
  return (r / n, g / n, b / n);
}

double _dist(num r, num g, num b, _Rgb c) =>
    sqrt(pow(r - c.$1, 2) + pow(g - c.$2, 2) + pow(b - c.$3, 2));

/// Pusat kotak kandungan dan jejari maksimum dari pusat itu.
_Bounds _contentBounds(img.Image im, _Rgb bg) {
  var x0 = im.width, y0 = im.height, x1 = 0, y1 = 0;
  final points = <Point<int>>[];
  for (final p in im) {
    if (_dist(p.r, p.g, p.b, bg) > 40) {
      x0 = min(x0, p.x);
      y0 = min(y0, p.y);
      x1 = max(x1, p.x);
      y1 = max(y1, p.y);
      points.add(Point(p.x, p.y));
    }
  }
  final cx = (x0 + x1) / 2, cy = (y0 + y1) / 2;
  var r = 0.0;
  for (final pt in points) {
    r = max(r, sqrt(pow(pt.x - cx, 2) + pow(pt.y - cy, 2)));
  }
  return _Bounds(cx, cy, r);
}

/// Skala logo supaya jejari kandungan = [radius] x [canvas], asingkan latar,
/// letak di tengah kanvas lutsinar (atau [fill]).
img.Image _render(
  img.Image source,
  _Rgb bg,
  _Rgb teal,
  _Bounds bounds, {
  required int canvas,
  required double radius,
  (int, int, int)? fill,
}) {
  final scale = radius * canvas / bounds.radius;
  final scaled = img.copyResize(
    source,
    width: (source.width * scale).round(),
    height: (source.height * scale).round(),
    interpolation: img.Interpolation.cubic,
  );
  final out = img.Image(width: canvas, height: canvas, numChannels: 4);
  if (fill != null) {
    img.fill(out, color: img.ColorRgba8(fill.$1, fill.$2, fill.$3, 255));
  }
  final dx = (canvas / 2 - bounds.cx * scale).round();
  final dy = (canvas / 2 - bounds.cy * scale).round();
  const white = (255.0, 255.0, 255.0);

  for (final p in scaled) {
    final x = p.x + dx, y = p.y + dy;
    if (x < 0 || y < 0 || x >= canvas || y >= canvas) continue;
    final (r, g, b, a) = _unComposite(p.r, p.g, p.b, bg, [white, teal]);
    if (a <= 0) continue;
    if (fill == null) {
      out.setPixelRgba(x, y, r, g, b, (a * 255).round());
    } else {
      out.setPixelRgba(
        x,
        y,
        (r * a + fill.$1 * (1 - a)).round(),
        (g * a + fill.$2 * (1 - a)).round(),
        (b * a + fill.$3 * (1 - a)).round(),
        255,
      );
    }
  }
  return out;
}

/// Anggar alfa dan warna asal piksel yang merupakan campuran [bg] dengan
/// salah satu warna [inks]. Piksel yang bukan campuran dengan latar (cth.
/// sempadan putih/teal di dalam logo) kekal legap.
(int, int, int, double) _unComposite(
  num r,
  num g,
  num b,
  _Rgb bg,
  List<_Rgb> inks,
) {
  if (_dist(r, g, b, bg) < 10) return (0, 0, 0, 0); // latar (termasuk hingar)
  var bestPerp = double.infinity;
  var bestT = 1.0;
  _Rgb bestInk = inks.first;
  for (final ink in inks) {
    final v = (ink.$1 - bg.$1, ink.$2 - bg.$2, ink.$3 - bg.$3);
    final c = (r - bg.$1, g - bg.$2, b - bg.$3);
    final vv = v.$1 * v.$1 + v.$2 * v.$2 + v.$3 * v.$3;
    final t = (c.$1 * v.$1 + c.$2 * v.$2 + c.$3 * v.$3) / vv;
    final perp = sqrt(
      pow(c.$1 - t * v.$1, 2) +
          pow(c.$2 - t * v.$2, 2) +
          pow(c.$3 - t * v.$3, 2),
    );
    if (perp < bestPerp) {
      bestPerp = perp;
      bestT = t;
      bestInk = ink;
    }
  }
  if (bestPerp > 30 || bestT >= 0.97) {
    return (r.round(), g.round(), b.round(), 1); // legap
  }
  final a = bestT.clamp(0.0, 1.0);
  return (bestInk.$1.round(), bestInk.$2.round(), bestInk.$3.round(), a);
}

void _write(String path, img.Image image) {
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(img.encodePng(image));
  stdout.writeln('ditulis $path (${image.width}x${image.height})');
}

String _hex(_Rgb c) =>
    '#${[c.$1, c.$2, c.$3].map((v) => v.round().toRadixString(16).padLeft(2, '0')).join()}';
