import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:signature/signature.dart';

class SignatureWidget extends StatefulWidget {
  final String? existingSignaturePath;
  final void Function(String path) onSigned;
  final void Function() onCleared;

  const SignatureWidget({
    super.key,
    this.existingSignaturePath,
    required this.onSigned,
    required this.onCleared,
  });

  @override
  State<SignatureWidget> createState() => _SignatureWidgetState();
}

class _SignatureWidgetState extends State<SignatureWidget> {
  late final SignatureController _controller;
  bool _showExisting = false;

  @override
  void initState() {
    super.initState();
    _controller = SignatureController(
      penStrokeWidth: 3,
      penColor: Colors.black,
      exportBackgroundColor: Colors.white,
    );
    _showExisting =
        widget.existingSignaturePath != null &&
        File(widget.existingSignaturePath!).existsSync();

    _controller.addListener(_onDraw);
  }

  void _onDraw() {
    if (_controller.isNotEmpty) {
      _showExisting = false;
      _exportAndNotify();
    }
  }

  Future<void> _exportAndNotify() async {
    final bytes = await _controller.toPngBytes();
    if (bytes == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/signature.png');
    await file.writeAsBytes(bytes);
    widget.onSigned(file.path);
  }

  void _clear() {
    _controller.clear();
    setState(() => _showExisting = false);
    widget.onCleared();
  }

  @override
  void dispose() {
    _controller.removeListener(_onDraw);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_showExisting) ...[
          const Text(
            'Tanda tangan tersimpan:',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 6),
          Container(
            height: 120,
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.green),
              borderRadius: BorderRadius.circular(8),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: Image.file(
                File(widget.existingSignaturePath!),
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Gambar ulang di bawah untuk mengganti:',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 6),
        ],
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade400),
            borderRadius: BorderRadius.circular(8),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(7),
            child: Signature(
              controller: _controller,
              height: 160,
              backgroundColor: Colors.grey.shade50,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _clear,
            icon: const Icon(Icons.clear, size: 16),
            label: const Text('Hapus Tanda Tangan'),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
          ),
        ),
      ],
    );
  }
}
