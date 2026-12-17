import '../../core/theme/theme_preferences.dart';
import '../../core/components/theme_toggle.dart';
import '../../core/theme/theme_palette.dart';

import 'package:flutter/material.dart';

import '../../app/app_session.dart';
import '../../core/api/learning_session.dart';
import '../../core/api/bacatepat_api.dart';
import '../../app/navigation_plan.dart';
import '../../core/components/reference_design.dart';
import '../teacher/teacher_demo_store.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({required this.role, super.key});
  final AppRole role;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  late bool _isTeacher;
  bool _obscurePassword = true;
  bool _working = false;
  bool _demoAvailable = false;
  bool _demoChecking = LearningSession.enabled;
  String _demoMessage = '';

  String get _homePath => _isTeacher ? '/guru' : '/siswa';

  @override
  void initState() {
    super.initState();
    _isTeacher = widget.role == AppRole.teacher;
    if (LearningSession.enabled) _checkDemoAvailability();
  }

  Future<void> _checkDemoAvailability() async {
    try {
      final response = await LearningSession.api.request('auth/demo/availability');
      if (mounted) setState(() => _demoAvailable = response['data']?['available'] == true);
    } on ApiError {
      if (mounted) setState(() => _demoMessage = 'Mode demo belum dapat dihubungi.');
    } finally {
      if (mounted) setState(() => _demoChecking = false);
    }
  }

  Future<void> _enterDemo() async {
    if (!_demoAvailable || _working || LearningSession.busy) return;
    setState(() { _working = true; _demoMessage = ''; });
    try {
      await LearningSession.startDemo(_isTeacher ? 'guru' : 'siswa');
      if (mounted) Navigator.pushNamedAndRemoveUntil(context, _homePath, (_) => false);
    } on ApiError catch (error) {
      if (mounted) setState(() => _demoMessage = error.message);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _enterPreview() async {
    if (_working) return;
    if (!_formKey.currentState!.validate()) return;
    final store = TeacherDemoStore.instance;
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    if (LearningSession.enabled) {
      if (LearningSession.busy) return;
      final path = _homePath;
      setState(() => _working = true);
      try {
        await LearningSession.login(
          username,
          password,
          _isTeacher ? 'guru' : 'siswa',
        );
        if (mounted) {
          Navigator.pushNamedAndRemoveUntil(context, path, (_) => false);
        }
      } on ApiError catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.message)));
        }
      } finally {
        if (mounted) setState(() => _working = false);
      }
      return;
    }
    if (_isTeacher) {
      if (!store.authenticateTeacher(username, password)) {
        _showInvalidLogin();
        return;
      }
      final teacherId = store.demoTeacherId!;
      AppSession.startTeacher(user: teacherId, teacher: teacherId);
    } else {
      final student = store.studentByUsername(username);
      if (!store.authenticateStudent(username, password) || student == null) {
        _showInvalidLogin();
        return;
      }
      AppSession.startStudent(user: student.userId, student: student.id);
    }
    Navigator.pushNamedAndRemoveUntil(context, _homePath, (_) => false);
  }

  void _selectRole(bool teacher) {
    if (_isTeacher == teacher) return;
    ThemePreferences.instance.setTeacher(teacher);
    setState(() => _isTeacher = teacher);
  }

  void _showInvalidLogin() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Nama pengguna atau kata sandi tidak sesuai.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final page = SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(22, 30, 22, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => Navigator.pushNamedAndRemoveUntil(
                              context,
                              '/welcome',
                              (_) => false,
                            ),
                            icon: const Icon(Icons.chevron_left, size: 22),
                            label: const Text('Pilih peran lain'),
                            style: TextButton.styleFrom(
                              foregroundColor: ThemePalette.of(context)
                                  .mutedText,
                              padding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                      ),
                      const ThemeToggle(),
                    ],
                  ),
                  const SizedBox(height: 48),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _brandName(context),
                  ),
                  const SizedBox(height: 60),
                  _formPanel(context),
                ],
              ),
            ),
          );
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: page,
            ),
          );
        },
      ),
    ),
  );

  Widget _brandName(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Expanded(child: ReferenceBrand(size: 44, teacher: _isTeacher)),
      const SizedBox(width: 8),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
        decoration: BoxDecoration(
          color: _isTeacher
              ? ThemePalette.of(context).fillTone(0xFFDCE9F4)
              : ThemePalette.of(context).fill(ThemePalette.of(context).mint),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          _isTeacher ? 'RUANG GURU' : 'RUANG SISWA',
          style: TextStyle(
            color: _isTeacher
                ? ThemePalette.of(context).resolve(ReferenceDesign.teacher)
                : ThemePalette.of(context).primary,
            fontSize: 9,
            letterSpacing: 1.1,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    ],
  );

  Widget _formPanel(BuildContext context) => Form(
    key: _formKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _isTeacher ? 'Selamat datang kembali' : 'Selamat datang kembali',
          style: TextStyle(
            color: _isTeacher
                ? ThemePalette.of(context).resolve(ReferenceDesign.teacher)
                : ThemePalette.of(context).primary,
            fontSize: 11,
            letterSpacing: 1.15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          _isTeacher
              ? 'Mari dampingi langkah mereka.'
              : 'Siap membaca hari ini?',
          style: TextStyle(
            color: ThemePalette.of(context).text,
            fontSize: 36,
            letterSpacing: -1.8,
            height: 1.12,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _isTeacher
              ? 'Masuk untuk melihat perkembangan kelas.'
              : 'Masukkan nama pengguna dari Gurumu.',
          style: TextStyle(
            color: ThemePalette.of(context).mutedText,
            fontSize: 16,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 34),
        const _LoginLabel('Nama pengguna'),
        const SizedBox(height: 6),
        TextFormField(
          key: const ValueKey('login-username'),
          controller: _usernameController,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            hintText: _isTeacher ? 'Contoh: rina.guru' : 'Contoh: andi.1a',
            contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          ),
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Isi nama pengguna untuk pratinjau'
              : null,
        ),
        const SizedBox(height: 16),
        const _LoginLabel('Kata sandi'),
        const SizedBox(height: 6),
        TextFormField(
          key: const ValueKey('login-password'),
          controller: _passwordController,
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _enterPreview(),
          decoration: InputDecoration(
            hintText: 'Masukkan kata sandi',
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 15,
            ),
            suffixIcon: IconButton(
              tooltip: _obscurePassword
                  ? 'Tampilkan kata sandi'
                  : 'Sembunyikan kata sandi',
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
              icon: Text(
                _obscurePassword ? 'Lihat' : 'Tutup',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          validator: (value) => value == null || value.isEmpty
              ? 'Isi kata sandi untuk pratinjau'
              : null,
        ),
        const SizedBox(height: 18),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: ThemePalette.of(context).dark
                ? const []
                : [
                    BoxShadow(
                      color: _isTeacher
                          ? ThemePalette.of(context).tone(0xFF22476E)
                          : ThemePalette.of(context).primaryDark,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          constraints: const BoxConstraints(minHeight: 56),
          child: FilledButton(
            key: const ValueKey('login-submit'),
            onPressed: _working ? null : _enterPreview,
            style: FilledButton.styleFrom(
              backgroundColor: _isTeacher
                  ? ThemePalette.of(context)
                        .actionFill(ThemePalette.of(context).secondary)
                  : ThemePalette.of(context)
                        .actionFill(ThemePalette.of(context).primary),
              foregroundColor: ThemePalette.of(context).onPrimaryAction,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
              elevation: 0,
              shadowColor: Colors.transparent,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    _working ? 'Sedang masuk…' : _isTeacher
                        ? 'Masuk ke ruang guru'
                        : 'Masuk ke ruang belajar',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                const Icon(Icons.arrow_forward, size: 20),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Row(children: [
          const Expanded(child: Divider()),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('atau', style: TextStyle(color: ThemePalette.of(context).mutedText))),
          const Expanded(child: Divider()),
        ]),
        const SizedBox(height: 14),
        OutlinedButton(
          key: const ValueKey('login-demo'),
          onPressed: _demoAvailable && !_working ? _enterDemo : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(_working ? 'Menyiapkan akun demo…' : _isTeacher
                ? 'Login dengan akun demo guru' : 'Login dengan akun demo siswa'),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _demoMessage.isNotEmpty ? _demoMessage : _demoChecking
              ? 'Memeriksa mode demo…' : !_demoAvailable
              ? 'Mode demo belum diaktifkan pada server ini.' : _isTeacher
              ? 'Jelajahi fitur guru tanpa perlu mendaftar.'
              : 'Coba BACATEPAT tanpa perlu mendaftar.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: ThemePalette.of(context).mutedText),
        ),
        const SizedBox(height: 12),
        Divider(height: 1, color: ThemePalette.of(context).tone(0xFFDDE5E2)),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                _isTeacher
                    ? 'Ingin melihat aplikasi Siswa?'
                    : 'Ingin melihat ruang Guru?',
                style: TextStyle(
                  color: ThemePalette.of(context).mutedText,
                  fontSize: 11,
                ),
              ),
            ),
            Flexible(
              flex: MediaQuery.textScalerOf(context).scale(16) > 24 ? 1 : 0,
              child: TextButton(
                key: const ValueKey('login-toggle-role'),
                onPressed: () => _selectRole(!_isTeacher),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  minimumSize: const Size(48, 36),
                ),
                child: Text(
                  _isTeacher ? 'Login Siswa  ›' : 'Login Guru  ›',
                  style: TextStyle(
                    color: ThemePalette.of(context).secondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _LoginLabel extends StatelessWidget {
  const _LoginLabel(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Text(
    label,
    style: TextStyle(
      color: ThemePalette.of(context).text,
      fontSize: 16,
      fontWeight: FontWeight.w700,
    ),
  );
}
