// Test fitur "Ganti Angka/Teks": gaya teks, render PNG transparan,
// dan penempelan ke foto di isolate.
import 'dart:typed_data';

import 'package:dn_galery/erase_engine.dart';
import 'package:dn_galery/text_stamp.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('render teks pengganti menghasilkan PNG transparan', (
    tester,
  ) async {
    final stamp = TextStamp(
      text: '37.06',
      centerX: 0.5,
      centerY: 0.5,
      heightFraction: 0.1,
      color: 0xFFFFFFFF,
      bold: true,
    );
    final rendered = await tester.runAsync(
      () => renderTextStampPng(stamp, 400, 300),
    );
    expect(rendered, isNotNull);
    final image = img.decodePng(rendered!.bytes)!;
    expect(image.width, rendered.width);
    expect(image.height, rendered.height);
    var opaque = 0;
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        if (image.getPixel(x, y).a > 0) opaque++;
      }
    }
    expect(opaque, greaterThan(10), reason: 'teks tidak tergambar');
  });

  test('render teks kosong mengembalikan null', () async {
    final stamp = TextStamp(
      text: '   ',
      centerX: 0.5,
      centerY: 0.5,
      heightFraction: 0.1,
    );
    expect(await renderTextStampPng(stamp, 100, 100), isNull);
  });

  test('gaya teks mengikuti warna, ketebalan, dan bayangan', () {
    final white = TextStamp(
      text: '1',
      centerX: 0.5,
      centerY: 0.5,
      heightFraction: 0.05,
      color: 0xFFFFFFFF,
      bold: true,
      mono: true,
    );
    final lightStyle = textStampStyle(white, 40);
    expect(lightStyle.color, const Color(0xFFFFFFFF));
    expect(lightStyle.fontWeight, FontWeight.w700);
    expect(lightStyle.fontSize, 40);
    expect(lightStyle.fontFamily, 'monospace');
    expect(lightStyle.shadows, isNotEmpty);

    final black = TextStamp(
      text: '1',
      centerX: 0.5,
      centerY: 0.5,
      heightFraction: 0.05,
      color: 0xFF000000,
      bold: false,
    );
    final darkStyle = textStampStyle(black, 24);
    expect(darkStyle.color, const Color(0xFF000000));
    expect(darkStyle.fontWeight, FontWeight.w400);
    expect(darkStyle.fontSize, 24);
    expect(darkStyle.fontFamily, 'Inter');
  });

  test('fitTextHeightFraction mengecil untuk area sempit', () {
    final stamp = TextStamp(
      text: '37.06',
      centerX: 0.5,
      centerY: 0.5,
      heightFraction: 0.05,
      mono: true,
    );
    final wide = fitTextHeightFraction(
      stamp,
      1200,
      900,
      const Rect.fromLTWH(0.25, 0.4, 0.5, 0.12),
    );
    final narrow = fitTextHeightFraction(
      stamp,
      1200,
      900,
      const Rect.fromLTWH(0.4, 0.4, 0.15, 0.03),
    );
    expect(wide, greaterThan(0.015));
    expect(wide, lessThanOrEqualTo(0.15));
    expect(narrow, lessThan(wide));
  });

  test('addTextInIsolate menempel teks di posisi yang diminta', () async {
    final photo = img.Image(width: 100, height: 80);
    for (var y = 0; y < 80; y++) {
      for (var x = 0; x < 100; x++) {
        photo.setPixelRgb(x, y, 10, 20, 30);
      }
    }
    final base = EraseResult(
      Uint8List.fromList(img.encodePng(photo)),
      'foto.png',
    );
    final stamp = img.Image(width: 10, height: 10);
    for (var y = 0; y < 10; y++) {
      for (var x = 0; x < 10; x++) {
        stamp.setPixelRgb(x, y, 255, 0, 0);
      }
    }
    final result = await EraseEngine.addTextInIsolate(
      base,
      Uint8List.fromList(img.encodePng(stamp)),
      20,
      30,
    );
    expect(result.fileName, 'foto.png');
    final out = img.decodePng(result.bytes)!;
    final inside = out.getPixel(25, 35);
    expect(inside.r.toInt(), greaterThan(200));
    expect(inside.g.toInt(), lessThan(50));
    final outside = out.getPixel(5, 5);
    expect(outside.r.toInt(), 10);
    expect(outside.g.toInt(), 20);
  });
}
