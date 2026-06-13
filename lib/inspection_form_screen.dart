import 'dart:async';

import 'package:flutter/material.dart';

import 'models/inspection_form_model.dart';
import 'services/camera_service.dart';
import 'services/storage_service.dart';
import 'widgets/custom_text_field.dart';
import 'widgets/photo_picker_widget.dart';
import 'widgets/signature_widget.dart';

class InspectionFormScreen extends StatefulWidget {
  const InspectionFormScreen({super.key});

  @override
  State<InspectionFormScreen> createState() => _InspectionFormScreenState();
}

class _InspectionFormScreenState extends State<InspectionFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _surveyorNameController = TextEditingController();
  final _nomorPolisiController = TextEditingController();
  final _kilometerController = TextEditingController();
  final _lokasiKeteranganController = TextEditingController();
  final _alasanController = TextEditingController();
  final _catatanController = TextEditingController();

  late InspectionFormData _data;

  bool _isLoadingGps = false;
  bool _isSubmitting = false;
  bool _isDraftLoaded = false;

  Timer? _autosaveTimer;

  static const _kondisiEksteriorOptions = [
    'Baik',
    'Lecet Ringan',
    'Rusak',
    'Sangat Rusak',
  ];
  static const _kondisiMesinOptions = [
    'Hidup Normal',
    'Hidup Tidak Normal',
    'Mati',
  ];

  // Regex plat nomor Indonesia: 1-2 huruf, spasi, 1-4 angka, spasi, 1-3 huruf
  static final _platRegex = RegExp(r'^[A-Z]{1,2} \d{1,4} [A-Z]{1,3}$');

  @override
  void initState() {
    super.initState();
    _data = InspectionFormData();
    _loadDraft();
  }

  @override
  void dispose() {
    _autosaveTimer?.cancel();
    _surveyorNameController.dispose();
    _nomorPolisiController.dispose();
    _kilometerController.dispose();
    _lokasiKeteranganController.dispose();
    _alasanController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _loadDraft() async {
    final saved = await StorageService.load();
    if (saved == null || !mounted) return;
    setState(() {
      _data = saved;
      _surveyorNameController.text = saved.surveyorName;
      _nomorPolisiController.text = saved.nomorPolisi;
      _kilometerController.text = saved.kilometer;
      _lokasiKeteranganController.text = saved.lokasiKeterangan;
      _alasanController.text = saved.alasanTidakDipindahkan;
      _catatanController.text = saved.catatan;
      _isDraftLoaded = true;
    });
  }

  void _scheduleAutosave() {
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(const Duration(seconds: 3), () {
      _syncControllersToData();
      StorageService.save(_data);
    });
  }

  void _syncControllersToData() {
    _data.surveyorName = _surveyorNameController.text;
    _data.nomorPolisi = _nomorPolisiController.text;
    _data.kilometer = _kilometerController.text;
    _data.lokasiKeterangan = _lokasiKeteranganController.text;
    _data.alasanTidakDipindahkan = _alasanController.text;
    _data.catatan = _catatanController.text;
  }

  Future<void> _fetchGps() async {
    setState(() => _isLoadingGps = true);
    try {
      final pos = await CameraService.getCurrentPosition();
      if (!mounted) return;
      if (pos != null) {
        setState(() {
          _data.lokasiLatitude = pos.latitude;
          _data.lokasiLongitude = pos.longitude;
        });
        _scheduleAutosave();
      } else {
        _showSnackbar('GPS tidak tersedia. Periksa izin lokasi perangkat.');
      }
    } finally {
      if (mounted) setState(() => _isLoadingGps = false);
    }
  }

  Future<void> _submit() async {
    _syncControllersToData();

    if (!_formKey.currentState!.validate()) return;

    // Validasi manual: foto
    final missingPhotos = <String>[];
    if (_data.fotoDepan == null) missingPhotos.add('Depan');
    if (_data.fotoBelakang == null) missingPhotos.add('Belakang');
    if (_data.fotoKiri == null) missingPhotos.add('Kiri');
    if (_data.fotoKanan == null) missingPhotos.add('Kanan');
    if (_data.fotoSpeedometer == null) missingPhotos.add('Speedometer');
    if (missingPhotos.isNotEmpty) {
      _showSnackbar('Foto belum lengkap: ${missingPhotos.join(', ')}');
      return;
    }

    // Validasi manual: tanda tangan
    if (_data.signaturePath == null || _data.signaturePath!.isEmpty) {
      _showSnackbar('Tanda tangan wajib tersedia sebelum submit.');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await StorageService.markSubmitted();
      await StorageService.clear();
      if (!mounted) return;

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          title: const Text('Berhasil'),
          content: const Text(
            'Data inspeksi berhasil disimpan dan siap untuk dikirim.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _resetForm();
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _resetForm() {
    _autosaveTimer?.cancel();
    _surveyorNameController.clear();
    _nomorPolisiController.clear();
    _kilometerController.clear();
    _lokasiKeteranganController.clear();
    _alasanController.clear();
    _catatanController.clear();
    setState(() {
      _data = InspectionFormData();
      _isDraftLoaded = false;
    });
  }

  void _showSnackbar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Form Inspeksi Kendaraan'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        actions: [
          if (_isDraftLoaded)
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Tooltip(
                message: 'Draft tersimpan',
                child: Icon(Icons.cloud_done, color: Colors.white70, size: 20),
              ),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_isDraftLoaded) ...[
                _InfoBanner(
                  'Draft dari sesi sebelumnya dimuat. Lanjutkan pengisian.',
                ),
                const SizedBox(height: 4),
              ],

              // ── 1. Nama Surveyor ──────────────────────────────────
              _SectionHeader('Nama Surveyor'),
              CustomTextField(
                controller: _surveyorNameController,
                label: 'Nama Surveyor',
                hint: 'Masukkan nama lengkap surveyor',
                textCapitalization: TextCapitalization.words,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Nama surveyor wajib diisi'
                    : null,
                onChanged: (_) => _scheduleAutosave(),
              ),
              const SizedBox(height: 20),

              // ── 2. Nomor Polisi ───────────────────────────────────
              _SectionHeader('Informasi Kendaraan'),
              CustomTextField(
                controller: _nomorPolisiController,
                label: 'Nomor Polisi',
                hint: 'Contoh: B 1234 ABC',
                textCapitalization: TextCapitalization.characters,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Nomor polisi wajib diisi';
                  }
                  if (!_platRegex.hasMatch(v.trim())) {
                    return 'Format tidak valid. Contoh: B 1234 ABC';
                  }
                  return null;
                },
                onChanged: (_) => _scheduleAutosave(),
              ),
              const SizedBox(height: 20),

              // ── 3. Dokumentasi Foto ───────────────────────────────
              _SectionHeader('Dokumentasi Foto'),
              _PhotoNote(),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                children: [
                  PhotoPickerWidget(
                    label: 'Depan',
                    photo: _data.fotoDepan,
                    surveyorName: _surveyorNameController.text,
                    onPhotoCaptured: (p) {
                      setState(() => _data.fotoDepan = p);
                      _scheduleAutosave();
                    },
                  ),
                  PhotoPickerWidget(
                    label: 'Belakang',
                    photo: _data.fotoBelakang,
                    surveyorName: _surveyorNameController.text,
                    onPhotoCaptured: (p) {
                      setState(() => _data.fotoBelakang = p);
                      _scheduleAutosave();
                    },
                  ),
                  PhotoPickerWidget(
                    label: 'Kiri',
                    photo: _data.fotoKiri,
                    surveyorName: _surveyorNameController.text,
                    onPhotoCaptured: (p) {
                      setState(() => _data.fotoKiri = p);
                      _scheduleAutosave();
                    },
                  ),
                  PhotoPickerWidget(
                    label: 'Kanan',
                    photo: _data.fotoKanan,
                    surveyorName: _surveyorNameController.text,
                    onPhotoCaptured: (p) {
                      setState(() => _data.fotoKanan = p);
                      _scheduleAutosave();
                    },
                  ),
                  PhotoPickerWidget(
                    label: 'Speedometer',
                    photo: _data.fotoSpeedometer,
                    surveyorName: _surveyorNameController.text,
                    onPhotoCaptured: (p) {
                      setState(() => _data.fotoSpeedometer = p);
                      _scheduleAutosave();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ── 4 & 5. Kondisi ────────────────────────────────────
              _SectionHeader('Kondisi Kendaraan'),
              _DropdownField(
                label: 'Kondisi Eksterior',
                value: _data.kondisiEksterior,
                options: _kondisiEksteriorOptions,
                onChanged: (v) {
                  setState(() => _data.kondisiEksterior = v);
                  _scheduleAutosave();
                },
              ),
              const SizedBox(height: 12),
              _DropdownField(
                label: 'Kondisi Mesin',
                value: _data.kondisiMesin,
                options: _kondisiMesinOptions,
                onChanged: (v) {
                  setState(() => _data.kondisiMesin = v);
                  _scheduleAutosave();
                },
              ),
              const SizedBox(height: 20),

              // ── 6. Kilometer ──────────────────────────────────────
              _SectionHeader('Kilometer'),
              CustomTextField(
                controller: _kilometerController,
                label: 'Kilometer Kendaraan',
                hint: 'Contoh: 45000',
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Kilometer wajib diisi';
                  }
                  final km = int.tryParse(v.trim());
                  if (km == null) return 'Masukkan angka yang valid';
                  if (km <= 0) return 'Kilometer harus lebih dari 0';
                  return null;
                },
                onChanged: (_) => _scheduleAutosave(),
              ),
              const SizedBox(height: 20),

              // ── 7. Lokasi Kendaraan ───────────────────────────────
              _SectionHeader('Lokasi Kendaraan'),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _data.lokasiLatitude != null
                          ? 'GPS: ${_data.lokasiLatitude!.toStringAsFixed(6)}, '
                                '${_data.lokasiLongitude!.toStringAsFixed(6)}'
                          : 'Koordinat GPS belum diambil',
                      style: TextStyle(
                        fontSize: 13,
                        color: _data.lokasiLatitude != null
                            ? Colors.green.shade700
                            : Colors.grey.shade600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _isLoadingGps ? null : _fetchGps,
                    icon: _isLoadingGps
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.gps_fixed, size: 18),
                    label: Text(_isLoadingGps ? 'Mengambil...' : 'Ambil GPS'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              CustomTextField(
                controller: _lokasiKeteranganController,
                label: 'Keterangan Lokasi',
                hint: 'Nama jalan, kelurahan, kota, dll.',
                maxLines: 2,
                onChanged: (_) => _scheduleAutosave(),
              ),
              const SizedBox(height: 20),

              // ── 8. Status Kendaraan ───────────────────────────────
              _SectionHeader('Status Kendaraan'),
              const Text('Kendaraan Bisa Dipindahkan?'),
              const SizedBox(height: 8),
              Row(
                children: [
                  _StatusButton(
                    label: 'Ya',
                    selected: _data.bisaDipindahkan,
                    selectedColor: Colors.green,
                    onTap: () {
                      setState(() {
                        _data.bisaDipindahkan = true;
                        _data.alasanTidakDipindahkan = '';
                        _alasanController.clear();
                      });
                      _scheduleAutosave();
                    },
                  ),
                  const SizedBox(width: 12),
                  _StatusButton(
                    label: 'Tidak',
                    selected: !_data.bisaDipindahkan,
                    selectedColor: Colors.red,
                    onTap: () {
                      setState(() => _data.bisaDipindahkan = false);
                      _scheduleAutosave();
                    },
                  ),
                ],
              ),
              if (!_data.bisaDipindahkan) ...[
                const SizedBox(height: 12),
                CustomTextField(
                  controller: _alasanController,
                  label: 'Alasan Tidak Bisa Dipindahkan',
                  hint: 'Jelaskan alasan (minimal 30 karakter)',
                  maxLines: 3,
                  validator: (v) {
                    if (!_data.bisaDipindahkan) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Alasan wajib diisi';
                      }
                      if (v.trim().length < 30) {
                        return 'Alasan minimal 30 karakter '
                            '(saat ini: ${v.trim().length})';
                      }
                    }
                    return null;
                  },
                  onChanged: (_) => _scheduleAutosave(),
                ),
              ],
              const SizedBox(height: 20),

              // ── 9. Catatan Tambahan ───────────────────────────────
              _SectionHeader('Catatan Tambahan'),
              CustomTextField(
                controller: _catatanController,
                label: 'Catatan Tambahan (opsional)',
                hint: 'Informasi lain yang perlu dicatat',
                maxLines: 3,
                onChanged: (_) => _scheduleAutosave(),
              ),
              const SizedBox(height: 20),

              // ── 10. Tanda Tangan ──────────────────────────────────
              _SectionHeader('Tanda Tangan Surveyor'),
              const Text(
                'Gambar tanda tangan menggunakan jari di area di bawah.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 8),
              SignatureWidget(
                existingSignaturePath: _data.signaturePath,
                onSigned: (path) {
                  setState(() => _data.signaturePath = path);
                  _scheduleAutosave();
                },
                onCleared: () {
                  setState(() => _data.signaturePath = null);
                  _scheduleAutosave();
                },
              ),
              const SizedBox(height: 32),

              // ── 11. Submit ────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Submit Inspeksi',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Private helper widgets ──────────────────────────────────────────────────

class _DropdownField extends StatelessWidget {
  final String label;
  final String value;
  final List<String> options;
  final void Function(String) onChanged;

  const _DropdownField({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isDense: true,
          items: options
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  final String message;
  const _InfoBanner(this.message);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        border: Border.all(color: Colors.blue.shade200),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: Colors.blue.shade700, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(fontSize: 12, color: Colors.blue.shade800),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoNote extends StatelessWidget {
  const _PhotoNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        border: Border.all(color: Colors.orange.shade200),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          Icon(Icons.camera_alt, size: 16, color: Colors.orange.shade700),
          const SizedBox(width: 6),
          const Expanded(
            child: Text(
              'Foto wajib diambil via kamera — bukan galeri. '
              'Isi nama surveyor terlebih dahulu sebelum memotret.',
              style: TextStyle(fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusButton extends StatelessWidget {
  final String label;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  const _StatusButton({
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? selectedColor : Colors.grey.shade100,
          border: Border.all(
            color: selected ? selectedColor : Colors.grey.shade400,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : Colors.grey.shade700,
          ),
        ),
      ),
    );
  }
}
