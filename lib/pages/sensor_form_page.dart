import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/sensor_cubit.dart';
import '../models/sensor.dart';

class SensorFormPage extends StatefulWidget {
  final Sensor? sensor;

  const SensorFormPage({super.key, this.sensor});

  @override
  State<SensorFormPage> createState() => _SensorFormPageState();
}

class _SensorFormPageState extends State<SensorFormPage> {
  static const List<String> _jenisOptions = [
    'kelembapan tanah',
    'suhu',
    'pH',
    'curah hujan',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaController;
  late final TextEditingController _lokasiController;
  late final TextEditingController _deskripsiController;
  late final TextEditingController _ambangController;
  String? _jenisSensor;
  bool _isSubmitting = false;

  bool get _isEdit => widget.sensor != null;

  @override
  void initState() {
    super.initState();
    final s = widget.sensor;
    _namaController = TextEditingController(text: s?.namaSensor ?? '');
    _lokasiController = TextEditingController(text: s?.lokasiLahan ?? '');
    _deskripsiController = TextEditingController(text: s?.deskripsi ?? '');
    _ambangController =
        TextEditingController(text: s?.ambangBatas?.toString() ?? '');
    _jenisSensor = s != null && _jenisOptions.contains(s.jenisSensor)
        ? s.jenisSensor
        : _jenisOptions.first;
  }

  @override
  void dispose() {
    _namaController.dispose();
    _lokasiController.dispose();
    _deskripsiController.dispose();
    _ambangController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    final ambangText = _ambangController.text.trim();
    final ambang = ambangText.isEmpty ? null : int.tryParse(ambangText);
    final deskripsi = _deskripsiController.text.trim();

    final cubit = context.read<SensorCubit>();
    final ok = _isEdit
        ? await cubit.updateSensor(
            widget.sensor!.id,
            namaSensor: _namaController.text.trim(),
            jenisSensor: _jenisSensor!,
            lokasiLahan: _lokasiController.text.trim(),
            deskripsi: deskripsi.isEmpty ? null : deskripsi,
            ambangBatas: ambang,
          )
        : await cubit.createSensor(
            namaSensor: _namaController.text.trim(),
            jenisSensor: _jenisSensor!,
            lokasiLahan: _lokasiController.text.trim(),
            deskripsi: deskripsi.isEmpty ? null : deskripsi,
            ambangBatas: ambang,
          );

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEdit
                  ? 'Sensor berhasil diperbarui'
                  : 'Sensor berhasil ditambahkan',
            ),
          ),
        );
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Ubah Sensor' : 'Tambah Sensor'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _namaController,
              decoration: const InputDecoration(
                labelText: 'Nama Sensor',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Nama sensor wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _jenisSensor,
              decoration: const InputDecoration(
                labelText: 'Jenis Sensor',
                border: OutlineInputBorder(),
              ),
              items: _jenisOptions
                  .map((j) => DropdownMenuItem(value: j, child: Text(j)))
                  .toList(),
              onChanged: (v) => setState(() => _jenisSensor = v),
              validator: (v) =>
                  v == null || v.isEmpty ? 'Jenis sensor wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _lokasiController,
              decoration: const InputDecoration(
                labelText: 'Lokasi Lahan',
                border: OutlineInputBorder(),
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Lokasi lahan wajib diisi'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _ambangController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Ambang Batas (opsional)',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                if (v != null && v.trim().isNotEmpty) {
                  if (int.tryParse(v.trim()) == null) {
                    return 'Ambang batas harus berupa angka';
                  }
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _deskripsiController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Deskripsi (opsional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isSubmitting ? null : _submit,
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_isEdit ? 'Simpan Perubahan' : 'Simpan Sensor'),
            ),
          ],
        ),
      ),
    );
  }
}
