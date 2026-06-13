import 'dart:io';

import 'package:flutter/material.dart';

import '../models/inspection_form_model.dart';
import '../services/camera_service.dart';

class PhotoPickerWidget extends StatelessWidget {
  final String label;
  final PhotoData? photo;
  final String surveyorName;
  final void Function(PhotoData) onPhotoCaptured;

  const PhotoPickerWidget({
    super.key,
    required this.label,
    required this.photo,
    required this.surveyorName,
    required this.onPhotoCaptured,
  });

  Future<void> _takePhoto(BuildContext context) async {
    if (surveyorName.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Isi Nama Surveyor terlebih dahulu')),
      );
      return;
    }

    final result = await CameraService.capturePhoto(
      surveyorName: surveyorName,
      label: label.toLowerCase().replaceAll(' ', '_'),
    );

    if (result != null) {
      onPhotoCaptured(result);
    } else if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal mengambil foto $label')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _takePhoto(context),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(
            color: photo != null ? Colors.green : Colors.grey.shade400,
            width: photo != null ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
          color: Colors.grey.shade100,
        ),
        child: photo != null
            ? Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: Image.file(File(photo!.filePath), fit: BoxFit.cover),
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      decoration: const BoxDecoration(
                        color: Color(0xCC000000),
                        borderRadius: BorderRadius.vertical(
                          bottom: Radius.circular(7),
                        ),
                      ),
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const Positioned(
                    top: 6,
                    right: 6,
                    child: Icon(
                      Icons.check_circle,
                      color: Colors.green,
                      size: 20,
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.camera_alt, size: 32, color: Colors.grey.shade500),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
      ),
    );
  }
}
