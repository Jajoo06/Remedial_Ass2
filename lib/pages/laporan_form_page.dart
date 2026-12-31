import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/connectivity_cubit.dart';
import '../cubits/laporan_cubit.dart';
import '../cubits/laporan_state.dart';
import '../cubits/sensor_cubit.dart';
import '../cubits/sensor_state.dart';
import '../models/laporan.dart';
import '../models/sensor.dart';
import '../models/upload_file.dart';
import '../utils/helpers.dart';

class LaporanFormPage extends StatefulWidget {
  final Laporan? laporan;

  const LaporanFormPage({super.key, this.laporan});

  @override
  State<LaporanFormPage> createState() => _LaporanFormPageState();
}

class _LaporanFormPageState extends State<LaporanFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _deskripsiController;
  int? _selectedSensorId;
  UploadFile? _selectedFile;
  bool _isSubmitting = false;

  bool get _isEdit => widget.laporan != null;

  @override
  void initState() {
    super.initState();
    final l = widget.laporan;
    _deskripsiController =
        TextEditingController(text: l?.deskripsiLaporan ?? '');
    _selectedSensorId = l?.sensorId;
  }

  @override
  void dispose() {
    _deskripsiController.dispose();
    super.dispose();
  }

  List<Sensor> _getSensors(SensorState state) {
    if (state is SensorLoaded) return state.sensors;
    if (state is SensorLoading) return state.cached;
    if (state is SensorError) return state.cached;
    return const [];
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.any,
      );
      if (result.isEmpty) return;

      final picked = result.first;
      final ext = fileExtension(picked.name);
      if (!allowedFileExtensions.contains(ext)) {
        showMessage(
          'Format file tidak didukung. Gunakan: jpg, png, atau pdf',
          isError: true,
        );
        return;
      }

      final bytes = await picked.readAsBytes();

      if (bytes.length > maxFileSize) {
        showMessage(
          'Ukuran file terlalu besar. Maksimal 2 MB',
          isError: true,
        );
        return;
      }

      setState(() {
        _selectedFile = UploadFile(name: picked.name, bytes: bytes);
      });
    } catch (e) {
      showMessage('Gagal memilih file: $e', isError: true);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final isOnline = context.read<ConnectivityCubit>().state;
    if (!isOnline) {
      showMessage('Perubahan hanya dapat dilakukan saat online', isError: true);
      return;
    }

    if (_selectedSensorId == null) {
      showMessage('Silakan pilih sensor terlebih dahulu', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    final cubit = context.read<LaporanCubit>();
    final deskripsi = _deskripsiController.text.trim();
    final ok = _isEdit
        ? await cubit.updateLaporan(
            widget.laporan!.id,
            sensorId: _selectedSensorId!,
            deskripsiLaporan: deskripsi,
            file: _selectedFile,
          )
        : await cubit.createLaporan(
            sensorId: _selectedSensorId!,
            deskripsiLaporan: deskripsi,
            file: _selectedFile,
          );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (ok) {
      showMessage(
        _isEdit
            ? 'Laporan berhasil diperbarui'
            : 'Laporan berhasil dikirim',
      );
      Navigator.pop(context, true);
    } else {
      final state = cubit.state;
      if (state is LaporanError) {
        showMessage(state.message, isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sensors = _getSensors(context.watch<SensorCubit>().state);
    final hasSelected =
        sensors.any((s) => s.id == _selectedSensorId);
    final dropdownValue = hasSelected
        ? _selectedSensorId
        : (sensors.isNotEmpty && !_isEdit ? sensors.first.id : null);

    if (_selectedSensorId == null && dropdownValue != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _selectedSensorId == null) {
          setState(() => _selectedSensorId = dropdownValue);
        }
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Ubah Laporan' : 'Kirim Laporan'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<int>(
              initialValue: dropdownValue,
              decoration: const InputDecoration(
                labelText: 'Pilih Sensor',
                prefixIcon: Icon(Icons.sensors),
              ),
              isExpanded: true,
              items: sensors
                  .map(
                    (s) => DropdownMenuItem<int>(
                      value: s.id,
                      child: Text(
                        '${s.namaSensor} (${s.lokasiLahan})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _selectedSensorId = v),
              validator: (v) => v == null ? 'Sensor wajib dipilih' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _deskripsiController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Deskripsi Kondisi Sensor',
                hintText: 'Jelaskan kondisi atau kendala sensor...',
                alignLabelWithHint: true,
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Deskripsi kondisi wajib diisi'
                  : null,
            ),
            const SizedBox(height: 16),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'File Bukti (opsional)',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Format: jpg, png, atau pdf • Maksimal 2 MB',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 12),
                    if (_selectedFile != null)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          fileIcon(_selectedFile!.name),
                          color: fileColor(_selectedFile!.name),
                        ),
                        title: Text(
                          _selectedFile!.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(_selectedFile!.sizeText),
                        trailing: IconButton(
                          icon: const Icon(Icons.close),
                          tooltip: 'Hapus file',
                          onPressed: () =>
                              setState(() => _selectedFile = null),
                        ),
                      )
                    else if (_isEdit &&
                        widget.laporan!.namaFile != null &&
                        widget.laporan!.namaFile!.isNotEmpty)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          fileIcon(widget.laporan!.namaFile!),
                          color: fileColor(widget.laporan!.namaFile!),
                        ),
                        title: Text(
                          widget.laporan!.namaFile!,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: const Text('File saat ini (pilih ulang untuk mengganti)'),
                      ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _isSubmitting ? null : _pickFile,
                      icon: const Icon(Icons.attach_file),
                      label: Text(
                        _selectedFile != null || (_isEdit && widget.laporan!.namaFile != null)
                            ? 'Ganti File Bukti'
                            : 'Pilih File Bukti',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isSubmitting ? null : _submit,
              icon: _isSubmitting
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              label: Text(
                _isEdit ? 'Simpan Perubahan' : 'Kirim Laporan',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
