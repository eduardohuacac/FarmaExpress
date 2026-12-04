import 'package:material_ui/material_ui.dart';
import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import '../pharmacy/pharmacy_login.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FxColors.maroon,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Spacer(),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(26)),
              child: const FxLogo(size: 72),
            ),
            const SizedBox(height: 24),
            const Text('FarmaExpress',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 38,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text(
                'Encuentra, reserva y recoge tus medicamentos sin colas, en farmacias verificadas del Cusco.',
                style: TextStyle(color: FxColors.light, fontSize: 17, height: 1.4)),
            const SizedBox(height: 26),
            const _Benefit(Icons.search, 'Stock en farmacias cercanas'),
            const _Benefit(Icons.verified_user_outlined,
                'Validación de receta por químico-farmacéutico'),
            const _Benefit(Icons.qr_code_2, 'Recojo prioritario con código QR'),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: FxColors.maroon),
                onPressed: () => go(context, const LoginScreen()),
                child: const Text('Ingresar con mi celular'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white70)),
                onPressed: AppState.instance.loginDemo,
                child: const Text('Explorar con cuenta demo'),
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: () => go(context, const PharmacyLoginScreen()),
                icon: const Icon(Icons.storefront_outlined, size: 18),
                label: const Text('Soy farmacia: entrar al panel'),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Benefit(this.icon, this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          Icon(icon, color: FxColors.pink),
          const SizedBox(width: 12),
          Expanded(
              child: Text(text,
                  style: const TextStyle(color: Colors.white, fontSize: 15))),
        ]),
      );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(24), children: [
          const Text('Ingresa tu número de celular',
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: FxColors.dark)),
          const SizedBox(height: 6),
          const Text('Te enviaremos un código por SMS para verificarlo.',
              style: TextStyle(color: FxColors.grey)),
          const SizedBox(height: 24),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            maxLength: 9,
            decoration: fieldDecoration('Celular', icon: Icons.phone_iphone)
                .copyWith(prefixText: '+51  ', counterText: ''),
            validator: (v) {
              final t = (v ?? '').trim();
              if (!RegExp(r'^9\d{8}$').hasMatch(t)) {
                return 'Ingresa un celular válido de 9 dígitos (empieza con 9)';
              }
              return null;
            },
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () {
              if (_form.currentState!.validate()) {
                go(context, OtpScreen(_phone.text.trim()));
              }
            },
            child: const Text('Enviar código'),
          ),
        ]),
      ),
    );
  }
}

class OtpScreen extends StatefulWidget {
  final String phone;
  const OtpScreen(this.phone, {super.key});
  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _code = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _verify() {
    if (!RegExp(r'^\d{4}$').hasMatch(_code.text.trim())) {
      setState(() => _error = 'Ingresa los 4 dígitos del código');
      return;
    }
    final s = AppState.instance;
    if (s.isKnownPhone(widget.phone)) {
      s.login();
      Navigator.of(context).popUntil((r) => r.isFirst);
    } else {
      go(context, RegisterScreen(widget.phone));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        const Text('Verifica tu número',
            style: TextStyle(
                fontSize: 24, fontWeight: FontWeight.w800, color: FxColors.dark)),
        const SizedBox(height: 6),
        Text('Ingresa el código de 4 dígitos enviado al +51 ${widget.phone}.',
            style: const TextStyle(color: FxColors.grey)),
        const SizedBox(height: 24),
        TextField(
          controller: _code,
          keyboardType: TextInputType.number,
          maxLength: 4,
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontSize: 28, letterSpacing: 16, fontWeight: FontWeight.w800),
          decoration: fieldDecoration('Código')
              .copyWith(counterText: '', errorText: _error),
          onChanged: (v) {
            if (_error != null) setState(() => _error = null);
            if (v.length == 4) _verify();
          },
        ),
        const SizedBox(height: 8),
        const Text('Prototipo: cualquier código de 4 dígitos es válido.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: FxColors.grey)),
        const SizedBox(height: 24),
        FilledButton(onPressed: _verify, child: const Text('Verificar')),
        TextButton(
          onPressed: () => toast(context, 'Código reenviado por SMS'),
          child: const Text('Reenviar código'),
        ),
      ]),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  final String phone;
  const RegisterScreen(this.phone, {super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  String _district = 'Wanchaq';
  bool _accept = false;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crea tu cuenta')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(24), children: [
          TextFormField(
            controller: _first,
            textCapitalization: TextCapitalization.words,
            decoration: fieldDecoration('Nombres', icon: Icons.person_outline),
            validator: (v) =>
                (v ?? '').trim().length < 2 ? 'Ingresa tu nombre' : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _last,
            textCapitalization: TextCapitalization.words,
            decoration: fieldDecoration('Apellidos', icon: Icons.badge_outlined),
            validator: (v) =>
                (v ?? '').trim().length < 2 ? 'Ingresa tus apellidos' : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: fieldDecoration('Correo (opcional)',
                icon: Icons.mail_outline),
            validator: (v) {
              final t = (v ?? '').trim();
              if (t.isEmpty) return null;
              return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)
                  ? null
                  : 'Correo no válido';
            },
          ),
          const SizedBox(height: 14),
          PickerField(
            label: 'Distrito',
            value: _district,
            options: districts,
            icon: Icons.place_outlined,
            onChanged: (v) => setState(() => _district = v),
          ),
          const SizedBox(height: 10),
          CheckboxListTile(
            value: _accept,
            onChanged: (v) => setState(() => _accept = v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            title: const Text(
                'Acepto la política de privacidad y el tratamiento de mis datos y recetas para gestionar mis reservas.',
                style: TextStyle(fontSize: 13)),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              if (!_form.currentState!.validate()) return;
              if (!_accept) {
                toast(context, 'Debes aceptar la política de privacidad');
                return;
              }
              AppState.instance.register(UserProfile(
                firstName: _first.text.trim(),
                lastName: _last.text.trim(),
                phone: widget.phone,
                email: _email.text.trim(),
                district: _district,
              ));
              Navigator.of(context).popUntil((r) => r.isFirst);
            },
            child: const Text('Crear cuenta'),
          ),
        ]),
      ),
    );
  }
}
