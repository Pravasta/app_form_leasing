import 'dart:convert';

class PhotoData {
  final String filePath;
  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final String surveyorName;

  const PhotoData({
    required this.filePath,
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    required this.surveyorName,
  });

  Map<String, dynamic> toJson() => {
    'filePath': filePath,
    'latitude': latitude,
    'longitude': longitude,
    'timestamp': timestamp.toIso8601String(),
    'surveyorName': surveyorName,
  };

  factory PhotoData.fromJson(Map<String, dynamic> json) => PhotoData(
    filePath: json['filePath'] as String,
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    timestamp: DateTime.parse(json['timestamp'] as String),
    surveyorName: json['surveyorName'] as String,
  );
}

class InspectionFormData {
  String surveyorName;
  String nomorPolisi;
  PhotoData? fotoDepan;
  PhotoData? fotoBelakang;
  PhotoData? fotoKiri;
  PhotoData? fotoKanan;
  PhotoData? fotoSpeedometer;
  String kondisiEksterior;
  String kondisiMesin;
  String kilometer;
  double? lokasiLatitude;
  double? lokasiLongitude;
  String lokasiKeterangan;
  bool bisaDipindahkan;
  String alasanTidakDipindahkan;
  String catatan;
  String? signaturePath;

  InspectionFormData({
    this.surveyorName = '',
    this.nomorPolisi = '',
    this.fotoDepan,
    this.fotoBelakang,
    this.fotoKiri,
    this.fotoKanan,
    this.fotoSpeedometer,
    this.kondisiEksterior = 'Baik',
    this.kondisiMesin = 'Hidup Normal',
    this.kilometer = '',
    this.lokasiLatitude,
    this.lokasiLongitude,
    this.lokasiKeterangan = '',
    this.bisaDipindahkan = true,
    this.alasanTidakDipindahkan = '',
    this.catatan = '',
    this.signaturePath,
  });

  Map<String, dynamic> toJson() => {
    'surveyorName': surveyorName,
    'nomorPolisi': nomorPolisi,
    'fotoDepan': fotoDepan?.toJson(),
    'fotoBelakang': fotoBelakang?.toJson(),
    'fotoKiri': fotoKiri?.toJson(),
    'fotoKanan': fotoKanan?.toJson(),
    'fotoSpeedometer': fotoSpeedometer?.toJson(),
    'kondisiEksterior': kondisiEksterior,
    'kondisiMesin': kondisiMesin,
    'kilometer': kilometer,
    'lokasiLatitude': lokasiLatitude,
    'lokasiLongitude': lokasiLongitude,
    'lokasiKeterangan': lokasiKeterangan,
    'bisaDipindahkan': bisaDipindahkan,
    'alasanTidakDipindahkan': alasanTidakDipindahkan,
    'catatan': catatan,
    'signaturePath': signaturePath,
  };

  factory InspectionFormData.fromJson(Map<String, dynamic> json) =>
      InspectionFormData(
        surveyorName: json['surveyorName'] as String? ?? '',
        nomorPolisi: json['nomorPolisi'] as String? ?? '',
        fotoDepan: json['fotoDepan'] != null
            ? PhotoData.fromJson(json['fotoDepan'] as Map<String, dynamic>)
            : null,
        fotoBelakang: json['fotoBelakang'] != null
            ? PhotoData.fromJson(json['fotoBelakang'] as Map<String, dynamic>)
            : null,
        fotoKiri: json['fotoKiri'] != null
            ? PhotoData.fromJson(json['fotoKiri'] as Map<String, dynamic>)
            : null,
        fotoKanan: json['fotoKanan'] != null
            ? PhotoData.fromJson(json['fotoKanan'] as Map<String, dynamic>)
            : null,
        fotoSpeedometer: json['fotoSpeedometer'] != null
            ? PhotoData.fromJson(
                json['fotoSpeedometer'] as Map<String, dynamic>,
              )
            : null,
        kondisiEksterior: json['kondisiEksterior'] as String? ?? 'Baik',
        kondisiMesin: json['kondisiMesin'] as String? ?? 'Hidup Normal',
        kilometer: json['kilometer'] as String? ?? '',
        lokasiLatitude: json['lokasiLatitude'] != null
            ? (json['lokasiLatitude'] as num).toDouble()
            : null,
        lokasiLongitude: json['lokasiLongitude'] != null
            ? (json['lokasiLongitude'] as num).toDouble()
            : null,
        lokasiKeterangan: json['lokasiKeterangan'] as String? ?? '',
        bisaDipindahkan: json['bisaDipindahkan'] as bool? ?? true,
        alasanTidakDipindahkan: json['alasanTidakDipindahkan'] as String? ?? '',
        catatan: json['catatan'] as String? ?? '',
        signaturePath: json['signaturePath'] as String?,
      );

  String toJsonString() => jsonEncode(toJson());

  factory InspectionFormData.fromJsonString(String jsonString) =>
      InspectionFormData.fromJson(
        jsonDecode(jsonString) as Map<String, dynamic>,
      );
}
