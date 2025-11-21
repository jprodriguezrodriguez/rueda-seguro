import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:rueda_seguro/services/auth_service.dart';
import '../../config.dart';

/// Modelo para representar cada pregunta del checklist.
class ChecklistQuestion {
  final int id;
  final String category;
  final String question;
  final String? hint;

  ChecklistQuestion({
    required this.id,
    required this.category,
    required this.question,
    this.hint,
  });

  factory ChecklistQuestion.fromJson(Map<String, dynamic> json) {
    return ChecklistQuestion(
      id: json['id'] as int,
      category: json['category'] as String,
      question: json['question'] as String,
      hint: json['hint'] as String?,
    );
  }
}

/// Enum para mapear las respuestas del usuario.
enum ResponseOption { yes, no, none }

/// Pantalla de checklist. Obtiene las preguntas desde el servidor y
/// permite al usuario responder “Sí”, “No” o “Sin revisar”.
class ChecklistScreen extends StatefulWidget {
  const ChecklistScreen({super.key});

  @override
  State<ChecklistScreen> createState() => _ChecklistScreenState();
}

class _ChecklistScreenState extends State<ChecklistScreen> {
  bool _loading = true;
  bool _submitting = false;
  List<ChecklistQuestion> _questions = [];
  final Map<int, ResponseOption> _responses = {};

  @override
  void initState() {
    super.initState();
    _fetchQuestions();
  }

  Future<void> _fetchQuestions() async {
    try {
      final uri = Uri.parse('${AppConfig.baseUrl}/api/checklist');
      final resp = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          // Si utilizas tokens de autenticación, añádelos aquí como
          // 'Authorization': 'Bearer <TOKEN>'
        },
      );
      if (resp.statusCode == 200) {
        final List<dynamic> data = jsonDecode(resp.body) as List<dynamic>;
        setState(() {
          _questions = data
              .map((e) => ChecklistQuestion.fromJson(e as Map<String, dynamic>))
              .toList();
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error cargando preguntas: ${resp.statusCode}'),
          ),
        );
      }
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error de conexión: $e')));
    }
  }

  void _selectResponse(int questionId, ResponseOption value) {
    setState(() {
      _responses[questionId] = value;
    });
  }

  Future<void> _submitChecklist() async {
    setState(() => _submitting = true);
    try {
      final body = {
        // TODO: Ajustar userId con el ID del usuario autenticado. En este ejemplo
        // usamos 1 por simplicidad. Puedes obtenerlo de tu authService o state.
        'userId': 1,
        'questionsList': _responses.entries
            .map(
              (e) => {
                'id': e.key,
                'user_response': e.value == ResponseOption.yes
                    ? 'SÍ'
                    : e.value == ResponseOption.no
                    ? 'NO'
                    : 'SIN REVISAR',
              },
            )
            .toList(),
      };
      final uri = Uri.parse('${AppConfig.baseUrl}/api/checklist');
      final resp = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
      if (resp.statusCode == 200 || resp.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Checklist enviado con éxito')),
        );
        await showChecklistSuccessDialog(context);
        // Después de enviar podrías navegar a otra pantalla, limpiar,
        // o recargar preguntas. Aquí simplemente reiniciamos estados.
        setState(() {
          _responses.clear();
          _submitting = false;
        });
      } else {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error enviando checklist (${resp.statusCode})'),
          ),
        );
      }
    } catch (e) {
      setState(() => _submitting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error al enviar: $e')));
    }
  }

  Future<void> showChecklistSuccessDialog(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false, // obligar a pulsar Aceptar
      builder: (context) {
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
                  'Hemos enviado tu checklist del\ndía con éxito',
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

            // Cuerpo
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 160),
                      itemCount: _questions.length,
                      itemBuilder: (context, index) {
                        final q = _questions[index];
                        final selected = _responses[q.id];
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
                                  q.question,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (q.hint != null && q.hint!.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4.0),
                                    child: Text(
                                      q.hint!,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    _buildOptionButton(
                                      label: 'Sí',
                                      color: Colors.green,
                                      isSelected:
                                          selected == ResponseOption.yes,
                                      onTap: () => _selectResponse(
                                        q.id,
                                        ResponseOption.yes,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    _buildOptionButton(
                                      label: 'No',
                                      color: Colors.red,
                                      isSelected: selected == ResponseOption.no,
                                      onTap: () => _selectResponse(
                                        q.id,
                                        ResponseOption.no,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    _buildOptionButton(
                                      label: 'Sin revisar',
                                      color: Colors.blue,
                                      isSelected:
                                          selected == ResponseOption.none ||
                                          selected == null,
                                      onTap: () => _selectResponse(
                                        q.id,
                                        ResponseOption.none,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),

      // ✅ Botón enviar checklist fijo
      bottomSheet: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(32, 12, 32, 12),
          color: Colors.white,
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _loading || _submitting ? null : _submitChecklist,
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
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              child: _submitting
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Enviar checklist'),
            ),
          ),
        ),
      ),

      // ✅ Barra de navegación INTEGRADA correctamente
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
              currentIndex: 0, // Estás en Checklist
              onTap: (index) {
                switch (index) {
                  case 0:
                    break; // ya estás aquí
                  case 1:
                    Navigator.pushReplacementNamed(context, '/reportar');
                    break;
                  case 2:
                    Navigator.pushReplacementNamed(context, '/recordatorios');
                    break;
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
            style: TextStyle(
              fontSize: 14,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
