class Sensor {
  final int id;
  final String namaSensor;
  final String jenisSensor;
  final String lokasiLahan;
  final String? deskripsi;
  final int? ambangBatas;
  final String createdAt;

  Sensor({
    required this.id,
    required this.namaSensor,
    required this.jenisSensor,
    required this.lokasiLahan,
    this.deskripsi,
    this.ambangBatas,
    required this.createdAt,
  });

  factory Sensor.fromJson(Map<String, dynamic> json) {
    return Sensor(
      id: int.parse(json['id'].toString()),
      namaSensor: json['nama_sensor'] ?? '',
      jenisSensor: json['jenis_sensor'] ?? '',
      lokasiLahan: json['lokasi_lahan'] ?? '',
      deskripsi: json['deskripsi']?.toString(),
      ambangBatas: json['ambang_batas'] != null
          ? int.tryParse(json['ambang_batas'].toString())
          : null,
      createdAt: json['created_at']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nama_sensor': namaSensor,
      'jenis_sensor': jenisSensor,
      'lokasi_lahan': lokasiLahan,
      'deskripsi': deskripsi,
      'ambang_batas': ambangBatas,
      'created_at': createdAt,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama_sensor': namaSensor,
      'jenis_sensor': jenisSensor,
      'lokasi_lahan': lokasiLahan,
      'deskripsi': deskripsi,
      'ambang_batas': ambangBatas,
      'created_at': createdAt,
    };
  }

  factory Sensor.fromMap(Map<String, dynamic> map) {
    return Sensor(
      id: map['id'] as int,
      namaSensor: map['nama_sensor'] as String,
      jenisSensor: map['jenis_sensor'] as String,
      lokasiLahan: map['lokasi_lahan'] as String,
      deskripsi: map['deskripsi'] as String?,
      ambangBatas: map['ambang_batas'] as int?,
      createdAt: map['created_at'] as String,
    );
  }
}
