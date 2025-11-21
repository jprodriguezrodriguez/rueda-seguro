import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';

import '../../config.dart';

class AccidentType {
  final int id;
  final String name;
  final String description;
  AccidentType({
    required this.id,
    required this.name,
    required this.description,
  });
  factory AccidentType.fromJson(Map<String, dynamic> json) {
    return AccidentType(
      id: json['id'] as int,
      name: json['name'] as String,
      description: json['description'] as String,
    );
  }
}

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  List<AccidentType> _types = [];
  int? _selectedTypeId;
  bool _isSevere = false;
  final TextEditingController _msgCtrl = TextEditingController();
  XFile? _image;
  Position? _position;
  bool _loadingTypes = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _fetchTypes();
    _determinePosition();
  }

  Future<void> _fetchTypes() async {
    try {
      final uri = Uri.parse('${AppConfig.baseUrl}/api/report/types');
      final resp = await http.get(uri);
      if (resp.statusCode == 200) {
        final List<dynamic> data = jsonDecode(resp.body);
        setState(() {
          _types = data
              .map((e) => AccidentType.fromJson(e as Map<String, dynamic>))
              .toList();
          if (_types.isNotEmpty) {
            _selectedTypeId = _types.first.id;
          }
          _loadingTypes = false;
        });
      } else {
        setState(() => _loadingTypes = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error cargando tipos: ${resp.statusCode}')),
        );
      }
    } catch (e) {
      setState(() => _loadingTypes = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error de conexión: $e')));
    }
  }

  Future<void> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Los servicios de ubicación están deshabilitados.'),
        ),
      );
      return;
    }
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permiso de ubicación denegado.')),
        );
        return;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Los permisos de ubicación están permanentemente denegados.',
          ),
        ),
      );
      return;
    }
    final pos = await Geolocator.getCurrentPosition();
    setState(() => _position = pos);
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    try {
      final picked = await picker.pickImage(source: ImageSource.camera);
      if (picked != null) {
        setState(() => _image = picked);
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error al tomar fotografía: $e')));
    }
  }

  Future<void> _submitReport() async {
    if (_selectedTypeId == null) return;
    setState(() => _sending = true);
    try {
      final uri = Uri.parse('${AppConfig.baseUrl}/api/report');
      var request = http.MultipartRequest('POST', uri);
      request.fields['userId'] = '1'; // TODO: usar ID real del usuario
      request.fields['typeId'] = _selectedTypeId!.toString();
      request.fields['isSevere'] = _isSevere ? '1' : '0';
      if (_msgCtrl.text.isNotEmpty) {
        request.fields['message'] = _msgCtrl.text;
      }
      if (_position != null) {
        request.fields['latitude'] = _position!.latitude.toString();
        request.fields['longitude'] = _position!.longitude.toString();
      }
      if (_image != null) {
        request.files.add(
          await http.MultipartFile.fromPath('photo', _image!.path),
        );
      }
      final resp = await request.send();
      if (resp.statusCode == 201 || resp.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reporte enviado con éxito')),
        );

        await _showReportSuccessDialog();
        // limpiar estado
        setState(() {
          _isSevere = false;
          _msgCtrl.clear();
          _image = null;
          _sending = false;
        });
      } else {
        setState(() => _sending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error enviando reporte: ${resp.statusCode}')),
        );
      }
    } catch (e) {
      setState(() => _sending = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error al enviar reporte: $e')));
    }
  }

  Future<void> _showReportSuccessDialog() {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Ícono con aro verde
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF22C55E),
                      width: 4,
                    ),
                    color: const Color(0xFFEFFBF3),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.check,
                      size: 60,
                      color: Color(0xFF16A34A),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Hemos enviado tu reporte con\néxito',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: 140,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(
                        color: Color(0xFF0A2BA6),
                        width: 2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      foregroundColor: const Color(0xFF0A2BA6),
                    ),
                    child: const Text(
                      'Aceptar',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Colors.white,

      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: cs.primary,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Reportar',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.logout, color: Colors.white),
                    onPressed: () {
                      // Opcional: si tienes AuthService, limpia token aquí
                      // await AuthService().logout();

                      Navigator.pushNamedAndRemoveUntil(
                        context,
                        '/login',
                        (route) => false, // elimina todo el historial
                      );
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loadingTypes
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 180),
                      children: [
                        _buildTypeSelector(),
                        const SizedBox(height: 16),
                        _buildSeverityToggle(),
                        const SizedBox(height: 16),
                        _buildMessageInput(),
                        const SizedBox(height: 16),
                        _buildPhotoInput(),
                        const SizedBox(height: 16),
                        _buildLocationBlock(),
                        const SizedBox(height: 32),
                      ],
                    ),
            ),
          ],
        ),
      ),

      // ✅ botón flotante: siempre visible
      bottomSheet: SafeArea(
        top: false,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                blurRadius: 8,
                color: Colors.black12,
                offset: Offset(0, -2),
              ),
            ],
          ),
          child: ElevatedButton(
            onPressed: _sending || _loadingTypes ? null : _submitReport,
            style: ButtonStyle(
              textStyle: const WidgetStatePropertyAll(
                TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.disabled)) {
                  return const Color(0xFF00FFCC).withOpacity(0.5);
                }
                return const Color(0xFF00FFCC);
              }),
              foregroundColor: const WidgetStatePropertyAll(Colors.black),
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(vertical: 18),
              ),
              shape: WidgetStatePropertyAll(
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            child: _sending
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Enviar reporte'),
          ),
        ),
      ),
      // ✅ barra inferior y publicidad asignadas a bottomNavigationBar
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: cs.primary,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BottomNavigationBar(
              currentIndex: 0,
              onTap: (index) {
                // Navegar según índice. Ajusta nombres de rutas según tus pantallas.
                if (index == 0) {
                  Navigator.of(context).pushNamed('/checklist');
                } else if (index == 2) {
                  Navigator.of(context).pushNamed('/recordatorios');
                }
              },
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.checklist),
                  label: 'Checklist',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.report),
                  label: 'Reportar',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.notifications),
                  label: 'Recordatorios',
                ),
              ],
            ),
            // Publicidad o espacio para banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              alignment: Alignment.center,
              color: Colors.white,
              child: const Text(
                'Publicidad',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(12),
        color: Colors.white,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Selecciona el tipo de accidente',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          ..._types.map((t) {
            final selected = t.id == _selectedTypeId;
            return GestureDetector(
              onTap: () => setState(() => _selectedTypeId = t.id),
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: selected ? Colors.blue : Colors.grey.shade400,
                  ),
                  borderRadius: BorderRadius.circular(8),
                  color: selected
                      ? Colors.blue.withOpacity(0.1)
                      : Colors.transparent,
                ),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    // círculo de radio
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.blue, width: 2),
                        color: selected ? Colors.blue : Colors.transparent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.name,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: selected ? Colors.blue : Colors.black,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            t.description,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildSeverityToggle() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(12),
        color: Colors.white,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '¿Es grave?',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              Row(
                children: [
                  const Text('Sí'),
                  Switch(
                    value: _isSevere,
                    onChanged: (v) => setState(() => _isSevere = v),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Si hay riesgo vital, marca Sí',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(12),
        color: Colors.white,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ingresa un mensaje',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Opcional',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _msgCtrl,
            minLines: 3,
            maxLines: 4,
            decoration: InputDecoration(
              hintText:
                  'Ej. motociclista lesionado, vía húmeda, derrame de aceite...',
              contentPadding: const EdgeInsets.all(12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoInput() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(12),
        color: Colors.white,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Enviar fotografía',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Opcional',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 8),
          Container(
            height: 160,
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(8),
              color: Colors.grey.shade100,
            ),
            child: _image == null
                ? const Center(
                    child: Icon(Icons.image, size: 60, color: Colors.black26),
                  )
                : Image.file(File(_image!.path), fit: BoxFit.cover),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _pickImage,
              icon: const Icon(Icons.camera_alt),
              label: const Text('Tomar Fotografía'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationBlock() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(12),
        color: Colors.white,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ubicación',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Usaremos por defecto tu ubicación actual.',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 8),
          Container(
            height: 160,
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(8),
              color: Colors.grey.shade100,
            ),
            alignment: Alignment.center,
            child: _position == null
                ? const CircularProgressIndicator()
                : Text(
                    'Lat: ${_position!.latitude.toStringAsFixed(5)}, Long: ${_position!.longitude.toStringAsFixed(5)}',
                    style: const TextStyle(fontSize: 14),
                  ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _determinePosition,
              icon: const Icon(Icons.location_on),
              label: const Text('Cambiar ubicación'),
            ),
          ),
        ],
      ),
    );
  }
}
