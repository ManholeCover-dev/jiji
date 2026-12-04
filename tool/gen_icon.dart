// 纯 Dart 生成应用图标 PNG（不依赖 Flutter 运行时）。
// 朱红印章 + 暖白纸底。
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const int W = 1024;
const int H = 1024;

// 颜色
const int bgR = 0xFA, bgG = 0xF8, bgB = 0xF4;
const int fgR = 0xB5, fgG = 0x44, fgB = 0x3A;

late Float64List bufR, bufG, bufB, bufA;

void px(int x, int y, int r, int g, int b, double a) {
  if (x < 0 || y < 0 || x >= W || y >= H) return;
  final i = y * W + x;
  final sa = a.clamp(0.0, 1.0);
  bufR[i] = bufR[i] * (1 - sa) + r * sa;
  bufG[i] = bufG[i] * (1 - sa) + g * sa;
  bufB[i] = bufB[i] * (1 - sa) + b * sa;
  bufA[i] = bufA[i] * (1 - sa) + 255 * sa;
}

/// 抗锯齿圆点
void dot(double cx, double cy, double rad, int r, int g, int b, double a) {
  final x0 = (cx - rad - 1).floor(), x1 = (cx + rad + 1).ceil();
  final y0 = (cy - rad - 1).floor(), y1 = (cy + rad + 1).ceil();
  for (var y = y0; y <= y1; y++) {
    for (var x = x0; x <= x1; x++) {
      final d = math.sqrt((x + 0.5 - cx) * (x + 0.5 - cx) + (y + 0.5 - cy) * (y + 0.5 - cy));
      final cov = (rad + 0.5 - d).clamp(0.0, 1.0);
      if (cov > 0) px(x, y, r, g, b, a * cov);
    }
  }
}

/// 抗锯齿线段
void seg(double x0, double y0, double x1, double y1, double rad,
    int r, int g, int b, double a) {
  final dx = x1 - x0, dy = y1 - y0;
  final len = math.sqrt(dx * dx + dy * dy);
  final steps = (len * 2).ceil() + 1;
  for (var i = 0; i <= steps; i++) {
    final t = i / steps;
    dot(x0 + dx * t, y0 + dy * t, rad, r, g, b, a);
  }
}

/// 二次贝塞尔曲线
void quad(double x0, double y0, double cx, double cy, double x1, double y1,
    double rad, int r, int g, int b, double a) {
  const n = 260;
  double pxh = x0, pyh = y0;
  for (var i = 1; i <= n; i++) {
    final t = i / n;
    final mt = 1 - t;
    final x = mt * mt * x0 + 2 * mt * t * cx + t * t * x1;
    final y = mt * mt * y0 + 2 * mt * t * cy + t * t * y1;
    seg(pxh, pyh, x, y, rad, r, g, b, a);
    pxh = x;
    pyh = y;
  }
}

void main() {
  bufR = Float64List(W * H);
  bufG = Float64List(W * H);
  bufB = Float64List(W * H);
  bufA = Float64List(W * H);
  for (var i = 0; i < W * H; i++) {
    bufR[i] = bgR.toDouble();
    bufG[i] = bgG.toDouble();
    bufB[i] = bgB.toDouble();
    bufA[i] = 255;
  }

  final rnd = math.Random(20250101);
  double j() => (rnd.nextDouble() - 0.5) * W * 0.010;

  const inset = 0.20 * W;
  final stroke = W * 0.021; // 半宽
  final l = inset + W * 0.07;
  final r = W - inset - W * 0.07;
  final t = inset, bo = H - inset;
  final midX = W / 2, midY = H / 2;

  // 外框（八段，带手抖）
  quad(l, t + j(), midX, t - W * 0.012, r, t + j(), stroke, fgR, fgG, fgB, 1);
  seg(r, t + j(), r + j(), bo + j(), stroke, fgR, fgG, fgB, 1);
  quad(r, bo + j(), midX, bo + W * 0.012, l, bo - j(), stroke, fgR, fgG, fgB, 1);
  seg(l, bo - j(), l + j(), t + j(), stroke, fgR, fgG, fgB, 1);

  // 内框
  final ir = W * 0.012;
  final il = W * 0.285, it = H * 0.285, irr = W * 0.715, ib = H * 0.715;
  quad(il + ir, it, midX, it, irr - ir, it, W * 0.004, fgR, fgG, fgB, 0.55);
  seg(irr, it + ir, irr, ib - ir, W * 0.004, fgR, fgG, fgB, 0.55);
  quad(irr - ir, ib, midX, ib, il + ir, ib, W * 0.004, fgR, fgG, fgB, 0.55);
  seg(il, ib - ir, il, it + ir, W * 0.004, fgR, fgG, fgB, 0.55);

  // 印泥斑点
  for (var i = 0; i < 70; i++) {
    dot(inset + rnd.nextDouble() * (W - inset * 2),
        inset + rnd.nextDouble() * (H - inset * 2),
        rnd.nextDouble() * W * 0.006 + 1, fgR, fgG, fgB, 0.10);
  }


  // 中部：一条向上的折线（成绩曲线），比拼字更清晰、更有寓意
  final pts = [
    [0.36, 0.66], [0.46, 0.58], [0.55, 0.62], [0.66, 0.42],
  ];
  for (var i = 0; i < pts.length - 1; i++) {
    seg(
      W * pts[i][0], H * pts[i][1],
      W * pts[i + 1][0], H * pts[i + 1][1],
      W * 0.022, fgR, fgG, fgB, 1,
    );
  }
  // 末端圆点
  dot(W * 0.66, H * 0.42, W * 0.030, fgR, fgG, fgB, 1);
  dot(W * 0.66, H * 0.42, W * 0.048, fgR, fgG, fgB, 0.22);

  writePng('assets/icon/jiji_icon.png');

  // 同时写 Android 各密度启动图标
  const sizes = {
    'mipmap-mdpi': 48,
    'mipmap-hdpi': 72,
    'mipmap-xhdpi': 96,
    'mipmap-xxhdpi': 144,
    'mipmap-xxxhdpi': 192,
  };
  for (final e in sizes.entries) {
    resizeAndWrite(
      'android/app/src/main/res/${e.key}/ic_launcher.png',
      e.value,
    );
  }
  // 说明：没有生成自适应图标前景(ic_launcher_foreground)。
  // AndroidManifest 引用的是普通 @mipmap/ic_launcher，
  // 若改成自适应图标再补 foreground 与 mipmap-anydpi-v26 配置。
  stdout.writeln('icon ok');
}

void resizeAndWrite(String path, int size, {double alpha = 1}) {
  final outR = Float64List(size * size);
  final outG = Float64List(size * size);
  final outB = Float64List(size * size);
  final outA = Float64List(size * size);
  final scale = W / size;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final sx = (x * scale).floor().clamp(0, W - 1);
      final sy = (y * scale).floor().clamp(0, H - 1);
      final i = sy * W + sx;
      final o = y * size + x;
      outR[o] = bufR[i];
      outG[o] = bufG[i];
      outB[o] = bufB[i];
      outA[o] = bufA[i];
    }
  }
  final oR = bufR, oG = bufG, oB = bufB, oA = bufA;
  bufR = outR; bufG = outG; bufB = outB; bufA = outA;
  writePngSized(path, size, size);
  bufR = oR; bufG = oG; bufB = oB; bufA = oA;
}

/// 用简化笔画画「绩」「记」两字。u=0/1 表示第一个/第二个字。
void drawGlyphJi(int idx, double unused) {
  const bw = W * 0.115; // 单字宽
  final cx = idx == 0 ? W * 0.5 - bw * 0.62 : W * 0.5 + bw * 0.62;
  final cy = H * 0.5;
  final s = bw / 10; // 单位
  final sw = W * 0.0085;

  void hbar(double x1, double x2, double y) =>
      seg(cx + (x1 - 5) * s, cy + (y - 5) * s, cx + (x2 - 5) * s, cy + (y - 5) * s,
          sw, fgR, fgG, fgB, 1);
  void vbar(double x, double y1, double y2) =>
      seg(cx + (x - 5) * s, cy + (y1 - 5) * s, cx + (x - 5) * s, cy + (y2 - 5) * s,
          sw, fgR, fgG, fgB, 1);
  void diag(double x1, double y1, double x2, double y2) =>
      seg(cx + (x1 - 5) * s, cy + (y1 - 5) * s, cx + (x2 - 5) * s, cy + (y2 - 5) * s,
          sw, fgR, fgG, fgB, 1);

  if (idx == 0) {
    // 「绩」：纟旁 + 责
    vbar(1.2, 1.2, 8.8);
    diag(1.2, 3.2, 2.8, 2.4);
    diag(1.2, 5.4, 2.9, 4.5);
    diag(1.2, 7.6, 3.0, 6.7);
    // 责
    hbar(3.6, 8.8, 1.6);
    hbar(3.4, 9.0, 3.0);
    hbar(3.4, 9.0, 5.4);
    vbar(4.3, 3.0, 5.4);
    vbar(8.1, 3.0, 5.4);
    hbar(4.0, 8.6, 7.0);
    vbar(4.3, 5.4, 8.8);
    vbar(8.1, 5.4, 8.8);
    hbar(4.0, 8.6, 10.2);
  } else {
    // 「记」：讠旁 + 己
    diag(1.2, 1.6, 2.6, 2.2);
    vbar(1.5, 1.6, 8.6);
    diag(1.5, 6.2, 2.9, 5.6);
    // 己
    hbar(3.8, 8.4, 3.0);
    vbar(8.4, 3.0, 6.4);
    hbar(3.8, 8.4, 6.4);
    vbar(3.8, 5.0, 8.6);
    hbar(3.8, 9.0, 8.6);
  }
}

void writePngSized(String path, int w, int h) {
  final raw = BytesBuilder();
  for (var y = 0; y < h; y++) {
    raw.addByte(0);
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      raw.add([
        bufR[i].round().clamp(0, 255),
        bufG[i].round().clamp(0, 255),
        bufB[i].round().clamp(0, 255),
        bufA[i].round().clamp(0, 255),
      ]);
    }
  }
  final ihdr = BytesBuilder();
  _put32(ihdr, w);
  _put32(ihdr, h);
  ihdr.add([8, 6, 0, 0, 0]);
  final out = BytesBuilder();
  out.add([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  _chunk(out, 'IHDR', ihdr.toBytes());
  _chunk(out, 'IDAT', _zlibStore(raw.toBytes()));
  _chunk(out, 'IEND', []);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(out.toBytes());
}

// ── 极简 PNG 编码（RGBA, 无过滤） ─────────────────
final Uint32List _crcTable = () {
  final t = Uint32List(256);
  for (var n = 0; n < 256; n++) {
    var c = n;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
    }
    t[n] = c;
  }
  return t;
}();

int _crc(List<int> data) {
  var c = 0xFFFFFFFF;
  for (final b in data) {
    c = _crcTable[(c ^ b) & 0xFF] ^ (c >> 8);
  }
  return c ^ 0xFFFFFFFF;
}

void _put32(BytesBuilder b, int v) {
  b.add([(v >> 24) & 0xFF, (v >> 16) & 0xFF, (v >> 8) & 0xFF, v & 0xFF]);
}

void _chunk(BytesBuilder out, String type, List<int> data) {
  _put32(out, data.length);
  final td = <int>[...type.codeUnits, ...data];
  out.add(td);
  _put32(out, _crc(td));
}

void writePng(String path) {
  final raw = BytesBuilder();
  for (var y = 0; y < H; y++) {
    raw.addByte(0); // filter type 0
    for (var x = 0; x < W; x++) {
      final i = y * W + x;
      raw.add([
        bufR[i].round().clamp(0, 255),
        bufG[i].round().clamp(0, 255),
        bufB[i].round().clamp(0, 255),
        bufA[i].round().clamp(0, 255),
      ]);
    }
  }

  final ihdr = BytesBuilder();
  _put32(ihdr, W);
  _put32(ihdr, H);
  ihdr.add([8, 6, 0, 0, 0]); // 8bit RGBA

  final out = BytesBuilder();
  out.add([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  _chunk(out, 'IHDR', ihdr.toBytes());
  _chunk(out, 'IDAT', _zlibStore(raw.toBytes()));
  _chunk(out, 'IEND', []);

  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(out.toBytes());
}

/// 未压缩的 zlib 流（存储块）。
List<int> _zlibStore(List<int> data) {
  final out = <int>[0x78, 0x01];
  const maxBlock = 65535;
  var off = 0;
  while (off < data.length) {
    final n = math.min(maxBlock, data.length - off);
    final last = (off + n) >= data.length ? 1 : 0;
    out.add(last);
    out.add(n & 0xFF);
    out.add((n >> 8) & 0xFF);
    out.add((~n) & 0xFF);
    out.add(((~n) >> 8) & 0xFF);
    out.addAll(data.sublist(off, off + n));
    off += n;
  }
  var a = 1, b = 0;
  for (final v in data) {
    a = (a + v) % 65521;
    b = (b + a) % 65521;
  }
  final adler = (b << 16) | a;
  out.addAll([(adler >> 24) & 0xFF, (adler >> 16) & 0xFF, (adler >> 8) & 0xFF, adler & 0xFF]);
  return out;
}
