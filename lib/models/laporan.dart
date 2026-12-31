import 'sensor.dart';
import 'user.dart';

class Laporan {
  final int id;
  final int userId;
  final int sensorId;
  final String deskripsiLaporan;
  final String? namaFile;
  final String? fileUrl;
  final Sensor? sensor;
  final User? user;
  final String createdAt;

  Laporan({
    required this.id,
    required this.userId,
    required this.sensorId,
    required this.deskripsiLaporan,
    this.namaFile,
    this.fileUrl,
    this.sensor,
    this.user,
    required this.createdAt,
  });

  factory Laporan.fromJson(Map<String, dynamic> json) {
    return Laporan(
      id: int.parse(json['id'].toString()),
      userId: int.parse((json['user_id'] ?? 0).toString()),
      sensorId: int.parse((json['sensor_id'] ?? 0).toString()),
      deskripsiLaporan: json['deskripsi_laporan'] ?? '',
      namaFile: json['nama_file']?.toString(),
      fileUrl: json['file_url']?.toString(),
      sensor: json['sensor'] is Map<String, dynamic>
          ? Sensor.fromJson(json['sensor'] as Map<String, dynamic>)
          : null,
      user: json['user'] is Map<String, dynamic>
          ? User.fromJson(json['user'] as Map<String, dynamic>)
          : null,
      createdAt: json['created_at']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'sensor_id': sensorId,
      'deskripsi_laporan': deskripsiLaporan,
      'nama_file': namaFile,
      'file_url': fileUrl,
      if (sensor != null) 'sensor': sensor!.toJson(),
      if (user != null) 'user': user!.toJson(),
      'created_at': createdAt,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'sensor_id': sensorId,
      'deskripsi_laporan': deskripsiLaporan,
      'nama_file': namaFile,
      'file_url': fileUrl,
      'sensor_nama': sensor?.namaSensor,
      'sensor_lokasi': sensor?.lokasiLahan,
      'user_name': user?.name,
      'created_at': createdAt,
    };
  }

  factory Laporan.fromMap(Map<String, dynamic> map) {
    final sensorNama = map['sensor_nama'] as String?;
    final sensorLokasi = map['sensor_lokasi'] as String?;
    final userName = map['user_name'] as String?;

    return Laporan(
      id: map['id'] as int,
      userId: map['user_id'] as int,
      sensorId: map['sensor_id'] as int,
      deskripsiLaporan: map['deskripsi_laporan'] as String,
      namaFile: map['nama_file'] as String?,
      fileUrl: map['file_url'] as String?,
      sensor: sensorNama != null
          ? Sensor(
              id: map['sensor_id'] as int,
              namaSensor: sensorNama,
              jenisSensor: '',
              lokasiLahan: sensorLokasi ?? '',
              createdAt: '',
            )
          : null,
      user: userName != null
          ? User(
              id: map['user_id'] as int,
              name: userName,
              email: '',
            )
          : null,
      createdAt: map['created_at'] as String,
    );
  }
}
