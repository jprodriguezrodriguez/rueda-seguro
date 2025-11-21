import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rueda_seguro/services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    setState(() => _loading = true);
    final ok = await AuthService.login(_emailCtrl.text.trim(), _pinCtrl.text);
    setState(() => _loading = false);

    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Inicio de sesión correcto')),
      );
      Navigator.of(context).pushReplacementNamed('/checklist');
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Usuario o PIN inválidos')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          children: [
            SizedBox(
              height: 500, // o un alto fijo si estás en un ListView
              width: double.infinity,
              child: Stack(
                children: [
                  // Background que cubre toda el área
                  Positioned.fill(
                    child: Image.asset(
                      'assets/images/login_bg.jpg',
                      fit: BoxFit
                          .cover, // llena sin deformar; recorta si es necesario
                    ),
                  ),
                  // Logo centrado
                  Center(
                    child: Image.asset(
                      'assets/images/logo_app_login.png',
                      width: 280, // ajusta según tu diseño
                      fit: BoxFit.contain,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(color: Colors.white),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Inicia Sesión',
                        style: GoogleFonts.interTight(
                          fontSize: 32, // 32 px
                          fontWeight: FontWeight.w900, // peso 900
                          height: 1.1,
                          color: cs.primary,
                        ),
                      ),

                      const SizedBox(height: 32),

                      Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _emailCtrl,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Usuario',
                                hintText: 'correo@ejemplo.com',
                                filled: true,
                                fillColor: Colors.white,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 18,
                                ),
                                labelStyle: TextStyle(fontSize: 16),
                                hintStyle: TextStyle(
                                  fontSize: 14,
                                  color: Colors.black45,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.black12),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.blue),
                                ),
                              ),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty)
                                  return 'Ingresa tu correo';
                                final ok = RegExp(
                                  r'^\S+@\S+\.\S+$',
                                ).hasMatch(v);
                                return ok ? null : 'Correo inválido';
                              },
                            ),
                            const SizedBox(height: 24),
                            TextFormField(
                              controller: _pinCtrl,
                              obscureText: true,
                              decoration: const InputDecoration(
                                labelText: 'Contraseña / PIN',
                                hintText: '••••',
                                filled: true,
                                fillColor: Colors.white,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 18,
                                ),
                                labelStyle: TextStyle(fontSize: 16),
                                hintStyle: TextStyle(
                                  fontSize: 14,
                                  color: Colors.black45,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.black12),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.blue),
                                ),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty)
                                  return 'Ingresa tu PIN';
                                if (v.length < 4) return 'Mínimo 4 caracteres';
                                return null;
                              },
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _loading ? null : _onSubmit,
                                style: ButtonStyle(
                                  textStyle: const WidgetStatePropertyAll(
                                    TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  backgroundColor: WidgetStateProperty.resolveWith((
                                    states,
                                  ) {
                                    // color cuando está deshabilitado vs normal
                                    if (states.contains(WidgetState.disabled)) {
                                      return const Color(
                                        0xFF052393,
                                      ).withOpacity(0.5);
                                    }
                                    return const Color(0xFF052393);
                                  }),
                                  foregroundColor: const WidgetStatePropertyAll(
                                    Colors.white,
                                  ),
                                  padding: const WidgetStatePropertyAll(
                                    EdgeInsets.symmetric(vertical: 18),
                                  ),
                                  shape: WidgetStatePropertyAll(
                                    RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                                child: _loading
                                    ? const SizedBox(
                                        height: 22,
                                        width: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text('Iniciar sesión'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
