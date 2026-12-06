// Test SafSetup: status izin SAF (sembunyikan foto dari galeri
// sistem) DN Galery.
//
// Channel 'dn_galery/media' di-mock; folder dokumen di-inject lewat
// konstruktor supaya test tidak butuh JNI Android. Alur SAF Kotlin
// (picker + takePersistableUriPermission + DocumentFile) HANYA bisa
// diverifikasi di HP asli.
import 'dart:io';

import 'package:dn_galery/models.dart';
import 'package:dn_galery/saf_setup.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;
  late Directory docsDir;
  String? openSafTreeResponse;
  var openSafTreeShouldThrowWrongFolder = false;
  var applyNomediaCount = 0;
  var hasSafGrantResponse = true;
  final safCalls = <MethodCall>[];

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('dn_galery_saf_test');
    docsDir = Directory(p.join(tmp.path, 'docs'));
    await docsDir.create(recursive: true);
    openSafTreeResponse = null;
    openSafTreeShouldThrowWrongFolder = false;
    applyNomediaCount = 0;
    hasSafGrantResponse = true;
    safCalls.clear();

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('dn_galery/media'),
      (MethodCall call) async {
        safCalls.add(call);
        switch (call.method) {
          case 'openSafTree':
            if (openSafTreeShouldThrowWrongFolder) {
              throw PlatformException(
                code: 'SAF_WRONG_FOLDER',
                message: 'Pilih folder Pictures/DN Galery',
              );
            }
            return openSafTreeResponse;
          case 'applySafNomedia':
            return applyNomediaCount;
          case 'hasSafGrant':
            return hasSafGrantResponse;
          default:
            return null;
        }
      },
    );
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('dn_galery/media'), null);
    try {
      await tmp.delete(recursive: true);
    } catch (_) {}
  });

  SafSetup makeSetup() => SafSetup(documentsDir: () async => docsDir);

  test('awal: belum ada izin, kartu setup boleh tampil', () async {
    final setup = makeSetup();
    await setup.load();
    expect(setup.isGranted, isFalse);
    expect(setup.isDismissed, isFalse);
  });

  test('izin diberikan: URI tersimpan + .nomedia dibuat', () async {
    openSafTreeResponse = 'content://com.android.externalstorage.documents/tree/primary%3APictures%2FDN%20Galery';
    applyNomediaCount = 3;
    final setup = makeSetup();
    await setup.load();
    expect(await setup.requestGrant(), isTrue);
    expect(setup.isGranted, isTrue);
    expect(setup.grantedUri, openSafTreeResponse);
    expect(
      safCalls.any((c) => c.method == 'applySafNomedia'),
      isTrue,
    );
    // Tersimpan ke file dan terbaca lagi setelah load ulang.
    final fresh = makeSetup();
    await fresh.load();
    expect(fresh.isGranted, isTrue);
    expect(fresh.grantedUri, openSafTreeResponse);
  });

  test('user membatalkan picker: tetap belum ada izin', () async {
    openSafTreeResponse = null;
    final setup = makeSetup();
    await setup.load();
    expect(await setup.requestGrant(), isFalse);
    expect(setup.isGranted, isFalse);
  });

  test('folder salah: ditolak dengan pesan yang jelas', () async {
    openSafTreeShouldThrowWrongFolder = true;
    final setup = makeSetup();
    await setup.load();
    expect(await setup.requestGrant(), isFalse);
    expect(setup.isGranted, isFalse);
    expect(setup.lastError, contains('Pictures/DN Galery'));
  });

  test('"Nanti saja" menyembunyikan kartu sampai dibuka lagi', () async {
    final setup = makeSetup();
    await setup.load();
    await setup.dismiss();
    expect(setup.isDismissed, isTrue);
    final fresh = makeSetup();
    await fresh.load();
    expect(fresh.isDismissed, isTrue);
    await fresh.reopen();
    expect(fresh.isDismissed, isFalse);
  });

  test('izin dicabut di sistem: simpanan dihapus', () async {
    openSafTreeResponse = 'content://com.android.externalstorage.documents/tree/primary%3APictures%2FDN%20Galery';
    final setup = makeSetup();
    await setup.load();
    expect(await setup.requestGrant(), isTrue);
    // Bridge melaporkan izin sudah tidak berlaku.
    hasSafGrantResponse = false;
    await setup.syncWithBridge();
    expect(setup.isGranted, isFalse);
    final fresh = makeSetup();
    await fresh.load();
    expect(fresh.isGranted, isFalse);
  });

  test('file status rusak = belum setup, bukan throw', () async {
    final file = File(p.join(docsDir.path, kSafStateFile));
    await file.writeAsString('rusak {{{');
    final setup = makeSetup();
    await setup.load();
    expect(setup.isGranted, isFalse);
    expect(setup.isDismissed, isFalse);
  });
}
