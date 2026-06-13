import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import '../models/inspection_form_model.dart';

class CameraService {
  static final ImagePicker _picker = ImagePicker();

  static Future<PhotoData?> capturePhoto({
    required String surveyorName,
    required String label,
  }) async {
    try {
      // Ambil foto via kamera (bukan galeri)
      final XFile? xfile = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1200,
      );
      if (xfile == null) return null;

      final timestamp = DateTime.now();
      final position = await _getPosition();
      final lat = position?.latitude ?? 0.0;
      final lng = position?.longitude ?? 0.0;

      // Buat metadata sementara untuk watermark
      final meta = PhotoData(
        filePath: '',
        latitude: lat,
        longitude: lng,
        timestamp: timestamp,
        surveyorName: surveyorName,
      );

      // Terapkan watermark
      final watermarked = await _applyWatermark(File(xfile.path), meta);

      // Kompres hasil watermark → JPEG
      final dir = await getApplicationDocumentsDirectory();
      final filename = 'foto_${label}_${timestamp.millisecondsSinceEpoch}.jpg';
      final outputPath = '${dir.path}/$filename';

      final compressed = await FlutterImageCompress.compressAndGetFile(
        watermarked.path,
        outputPath,
        quality: 80,
        format: CompressFormat.jpeg,
      );

      // Hapus file watermark sementara
      try {
        await watermarked.delete();
      } catch (_) {}

      final finalPath = compressed?.path ?? outputPath;

      return PhotoData(
        filePath: finalPath,
        latitude: lat,
        longitude: lng,
        timestamp: timestamp,
        surveyorName: surveyorName,
      );
    } catch (e) {
      debugPrint('capturePhoto error: $e');
      return null;
    }
  }

  static Future<Position?> _getPosition() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return null;
      }
      if (permission == LocationPermission.deniedForever) return null;

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 6),
        ),
      );
    } catch (_) {
      return await Geolocator.getLastKnownPosition();
    }
  }

  // Ambil posisi untuk form (bukan foto)
  static Future<Position?> getCurrentPosition() => _getPosition();

  static Future<File> _applyWatermark(File imageFile, PhotoData meta) async {
    final bytes = await imageFile.readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final uiImage = frame.image;

    final w = uiImage.width.toDouble();
    final h = uiImage.height.toDouble();
    final fontSize = (w * 0.022).clamp(16.0, 28.0);
    final barHeight = fontSize * 4.2;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, w, h));

    // Gambar foto asli
    canvas.drawImage(uiImage, Offset.zero, Paint());

    // Background semi-transparan untuk watermark
    canvas.drawRect(
      Rect.fromLTWH(0, h - barHeight, w, barHeight),
      Paint()..color = const Color(0xCC000000),
    );

    final dateStr = DateFormat('dd/MM/yyyy HH:mm:ss').format(meta.timestamp);
    final lines = [
      'GPS: ${meta.latitude.toStringAsFixed(6)}, ${meta.longitude.toStringAsFixed(6)}',
      dateStr,
      'Surveyor: ${meta.surveyorName}',
    ];

    double y = h - barHeight + fontSize * 0.4;
    for (final line in lines) {
      final tp = TextPainter(
        text: TextSpan(
          text: line,
          style: TextStyle(
            color: Colors.white,
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
            shadows: const [Shadow(color: Colors.black, blurRadius: 3)],
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      );
      tp.layout(maxWidth: w - 20);
      tp.paint(canvas, Offset(10, y));
      y += fontSize * 1.35;
    }

    final picture = recorder.endRecording();
    final result = await picture.toImage(uiImage.width, uiImage.height);
    final byteData = await result.toByteData(format: ui.ImageByteFormat.png);

    uiImage.dispose();
    result.dispose();

    final dir = await getTemporaryDirectory();
    final tmpFile = File(
      '${dir.path}/wm_${DateTime.now().millisecondsSinceEpoch}.png',
    );
    await tmpFile.writeAsBytes(byteData!.buffer.asUint8List());

    return tmpFile;
  }
}
