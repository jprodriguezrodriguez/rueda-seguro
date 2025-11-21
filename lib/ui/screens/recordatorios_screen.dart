import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../config.dart';

/// Clase para representar cada ítem pendiente de recordatorio.
class ReminderItem {
  final int id; // id de la fila de respuestas, no de la pregunta
  final int questionId;
  final String category;
  final String question;
  final int response; // 1 sí, 0 no, -1 sin revisar
  final DateTime createdAt;

  ReminderItem({
    required this.id,
    required this.questionId,
    required this.category,
    required this.question,
    required this.response,
    required this.createdAt,
  });

  factory ReminderItem.fromJson(Map<String, dynamic> json) {
    return ReminderItem(
      id: json['id'] != null ? json['id'] as int : 0,
      questionId: json['question_id'] != null ? json['question_id'] as int : 0,
      category: json['category'] as String? ?? '',
      question: json['question'] as String? ?? '',
      response: json['response'] != null ? json['response'] as int : -1,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  /// Devuelve un string legible del estado original.
  String get originalStatus {
    if (response == 1) return 'Sí';
    if (response == 0) return 'No';
    return 'Sin Revisar';
  }
}

/// Enum para mapear las respuestas del usuario en recordatorios.
enum ReminderResponse { yes, no, none }

/// Pantalla de recordatorios.
class RecordatoriosScreen extends StatefulWidget {
  const RecordatoriosScreen({super.key});

  @override
  State<RecordatoriosScreen> createState() => _RecordatoriosScreenState();
}

class _RecordatoriosScreenState extends State<RecordatoriosScreen> {
  bool _loading = true;
  bool _sending = false;
  List<ReminderItem> _items = [];
  // ✅ Estado por ítem (item.id), NO por questionId, para que no “se seleccionen todas”.
  final Map<int, ReminderResponse> _updatesByItemId = {};

  @override
  void initState() {
    super.initState();
    _fetchReminders();
  }

  /// Obtiene los recordatorios pendientes desde el servidor.
  Future<void> _fetchReminders() async {
    setState(() => _loading = true);
    try {
      // TODO: ajustar userId con el usuario autenticado
      final uri = Uri.parse('${AppConfig.baseUrl}/api/checklist/pending/1');
      final resp = await http.get(uri);
      if (resp.statusCode == 200) {
        final List<dynamic> data = jsonDecode(resp.body) as List<dynamic>;
        setState(() {
          _items = data
              .map((e) => ReminderItem.fromJson(e as Map<String, dynamic>))
              .toList();
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error cargando recordatorios: ${resp.statusCode}'),
          ),
        );
      }
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error de conexión: $e')),
      );
    }
  }

  /// Selecciona una nueva respuesta para un ítem (clave = item.id).
  void _selectUpdate(int itemId, ReminderResponse value) {
    setState(() {
      _updatesByItemId[itemId] = value;
    });
  }

  /// Envía las actualizaciones de recordatorios al endpoint de checklist (POST).
  Future<void> _sendUpdates() async {
    if (_updatesByItemId.isEmpty) return;
    setState(() => _sending = true);
    try {
      // ✅ Construimos el payload con question_id (no id), mapeando desde el item.id guardado en el estado
      final List<Map<String, dynamic>> questionsList =
          _updatesByItemId.entries.map((entry) {
        final itemId = entry.key;
        final sel = entry.value;

        // Buscamos el item por su id (de respuesta) para obtener el questionId real
        final item = _items.firstWhere((it) => it.id == itemId);
        final qId = item.questionId;

        String resp;
        switch (sel) {
          case ReminderResponse.yes:
            resp = 'SÍ';
            break;
          case ReminderResponse.no:
            resp = 'NO';
            break;
          case ReminderResponse.none:
          default:
            resp = 'SIN REVISAR';
        }
        // 👇 El backend inserta en checklist_responses.question_id, así que enviamos 'question_id'
        return {'question_id': qId, 'user_response': resp};
      }).toList();

      final body = {
        'userId': 1, // TODO: reemplaza por el ID real del usuario autenticado
        'questionsList': questionsList,
      };

      final uri = Uri.parse('${AppConfig.baseUrl}/api/checklist');
      final resp = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      if (resp.statusCode == 200 || resp.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Actualización enviada con éxito')),
        );
        await _showReminderSuccessDialog();
        setState(() {
          _updatesByItemId.clear();
          _sending = false;
        });
        await _fetchReminders();
      } else {
        setState(() => _sending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error enviando actualización: ${resp.statusCode}'),
          ),
        );
      }
    } catch (e) {
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al enviar actualización: $e')),
      );
    }
  }

  DateTime _nextSunday() {
    final now = DateTime.now();
    final int daysToAdd = (7 - now.weekday) % 7; // Domingo = 7
    return now.add(Duration(days: daysToAdd));
  }

  String _formatDateSpanish(DateTime date) {
    const List<String> meses = [
      'Enero','Febrero','Marzo','Abril','Mayo','Junio',
      'Julio','Agosto','Septiembre','Octubre','Noviembre','Diciembre',
    ];
    const List<String> dias = [
      'Lunes','Martes','Miércoles','Jueves','Viernes','Sábado','Domingo',
    ];
    final String diaSemana = dias[date.weekday - 1];
    final String mes = meses[date.month - 1];
    return '$diaSemana ${date.day} de $mes';
    }

  Future<void> _showReminderSuccessDialog() {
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
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF22C55E), width: 4),
                    color: const Color(0xFFEFFBF3),
                  ),
                  child: const Center(
                    child: Icon(Icons.check, size: 60, color: Color(0xFF16A34A)),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Hemos enviado tu reporte con éxito',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: 140,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFF0A2BA6), width: 2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      foregroundColor: const Color(0xFF0A2BA6),
                    ),
                    child: const Text('Aceptar', style: TextStyle(fontWeight: FontWeight.w700)),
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
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Encabezado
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
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const Text(
                    'Recordatorios',
                    style: TextStyle(
                      color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.logout, color: Colors.white),
                    onPressed: () {
                      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
                    },
                  ),
                ],
              ),
            ),
            // Contenido
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : (_items.isEmpty)
                      ? const Center(child: Text('No hay recordatorios pendientes.'))
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 180),
                          children: [
                            // Fecha del domingo más próximo
                            Padding(
                              padding: const EdgeInsets.only(bottom: 16.0),
                              child: Text(
                                _formatDateSpanish(_nextSunday()),
                                style: const TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.w700, color: Color(0xFF052393),
                                ),
                              ),
                            ),
                            ..._items.map((item) {
                              final selected = _updatesByItemId[item.id];
                              return Card(
                                margin: const EdgeInsets.symmetric(vertical: 8),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(color: Colors.grey.shade300),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.question,
                                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                                      ),
                                      const SizedBox(height: 8),
                                      Divider(color: Colors.grey.shade300),
                                      const SizedBox(height: 4),
                                      Text(
                                        'El ${_formatDateSpanish(item.createdAt)} reportaste: ${item.originalStatus}',
                                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                      ),
                                      const SizedBox(height: 8),
                                      Divider(color: Colors.grey.shade300),
                                      const SizedBox(height: 8),
                                      // Badge de actualización
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFD6F5E7),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: const Text(
                                          'Actualización',
                                          style: TextStyle(
                                            fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF17A34A),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Revisa nuevamente este ítem para hacernos saber si ya lo tienes en orden.\n${item.question}',
                                        style: const TextStyle(fontSize: 13, color: Colors.black87),
                                      ),
                                      const SizedBox(height: 12),
                                      // Botones de respuesta (estado por ítem)
                                      Row(
                                        children: [
                                          _buildOptionButton(
                                            label: 'Sí',
                                            color: Colors.green,
                                            isSelected: selected == ReminderResponse.yes,
                                            onTap: () => _selectUpdate(item.id, ReminderResponse.yes),
                                          ),
                                          const SizedBox(width: 8),
                                          _buildOptionButton(
                                            label: 'No',
                                            color: Colors.red,
                                            isSelected: selected == ReminderResponse.no,
                                            onTap: () => _selectUpdate(item.id, ReminderResponse.no),
                                          ),
                                          const SizedBox(width: 8),
                                          _buildOptionButton(
                                            label: 'Sin revisar',
                                            color: Colors.blue,
                                            isSelected: selected == ReminderResponse.none || selected == null,
                                            onTap: () => _selectUpdate(item.id, ReminderResponse.none),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ],
                        ),
            ),
          ],
        ),
      ),
      // Botón flotante de envío
      bottomSheet: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(32, 12, 32, 12),
          color: Colors.white,
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              // ✅ usa _updatesByItemId
              onPressed: _updatesByItemId.isEmpty || _sending ? null : _sendUpdates,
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
                  ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Enviar actualización'),
            ),
          ),
        ),
      ),
      // Barra de navegación inferior
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: cs.primary,
          borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BottomNavigationBar(
              currentIndex: 2,
              onTap: (index) {
                switch (index) {
                  case 0:
                    Navigator.pushReplacementNamed(context, '/checklist');
                    break;
                  case 1:
                    Navigator.pushReplacementNamed(context, '/reportar');
                    break;
                  case 2:
                    // ya estás en Recordatorios
                    break;
                }
              },
              items: const [
                BottomNavigationBarItem(icon: Icon(Icons.checklist), label: 'Checklist'),
                BottomNavigationBarItem(icon: Icon(Icons.report), label: 'Reportar'),
                BottomNavigationBarItem(icon: Icon(Icons.notifications), label: 'Recordatorios'),
              ],
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              alignment: Alignment.center,
              color: Colors.white,
              child: const Text('Publicidad', style: TextStyle(fontSize: 12, color: Colors.black54)),
            ),
          ],
        ),
      ),
    );
  }

  /// Construye un botón de opción (sí/no/sin revisar) reutilizable.
  Widget _buildOptionButton({
    required String label,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? color.withOpacity(0.2) : Colors.transparent,
            border: Border.all(color: color),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            label,
            style: TextStyle(fontSize: 14, color: color, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}