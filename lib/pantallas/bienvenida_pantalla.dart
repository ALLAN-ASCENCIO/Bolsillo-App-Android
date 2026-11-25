// Bienvenida: 3 páginas de presentación y una última para crear tu perfil.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../estado/app_estado.dart';
import '../modelos/moneda.dart';
import '../tema.dart';
import '../utilidades/formato.dart';
import 'inicio_pantalla.dart';

class BienvenidaPantalla extends StatefulWidget {
  const BienvenidaPantalla({super.key, required this.estado});

  final AppEstado estado;

  @override
  State<BienvenidaPantalla> createState() => _BienvenidaPantallaState();
}

class _Pagina {
  const _Pagina(this.icono, this.titulo, this.texto);
  final IconData icono;
  final String titulo;
  final String texto;
}

class _BienvenidaPantallaState extends State<BienvenidaPantalla> {
  static const List<_Pagina> _intro = <_Pagina>[
    _Pagina(
      Icons.account_balance_wallet_rounded,
      'Tu dinero, a la vista',
      'Anota tus ingresos y gastos en segundos y mira cuánto te queda.',
    ),
    _Pagina(
      Icons.donut_large_rounded,
      'Entiende en qué gastas',
      'Clasifica por categoría y revisa cada mes a dónde se va tu dinero.',
    ),
    _Pagina(
      Icons.lock_rounded,
      'Solo tuyo',
      'Tus datos se quedan en este teléfono. Sin cuentas y sin internet.',
    ),
  ];

  final PageController _paginas = PageController();
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _nombre = TextEditingController();
  final TextEditingController _pin = TextEditingController();
  final TextEditingController _repite = TextEditingController();

  int _actual = 0;
  Moneda _moneda = Moneda.porDefecto;
  bool _usarPin = true;
  bool _guardando = false;

  int get _ultima => _intro.length; // la página del perfil

  @override
  void dispose() {
    _paginas.dispose();
    _nombre.dispose();
    _pin.dispose();
    _repite.dispose();
    super.dispose();
  }

  void _ir(int pagina) {
    _paginas.animateToPage(
      pagina,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  Future<void> _empezar() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;

    setState(() => _guardando = true);
    try {
      await widget.estado.crearPerfil(
        nombre: _nombre.text,
        moneda: _moneda,
        pin: _usarPin ? _pin.text : null,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (BuildContext _) => InicioPantalla(estado: widget.estado),
        ),
        (Route<dynamic> _) => false,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo guardar tu perfil. Inténtalo de nuevo.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColores c = context.colores;
    final bool enPerfil = _actual == _ultima;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: <Widget>[
                // Omitir presentación.
                SizedBox(
                  height: 52,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: enPerfil
                        ? null
                        : TextButton(
                            onPressed: () => _ir(_ultima),
                            child: const Text('Omitir'),
                          ),
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _paginas,
                    onPageChanged: (int i) {
                      FocusScope.of(context).unfocus();
                      setState(() => _actual = i);
                    },
                    children: <Widget>[
                      for (final _Pagina p in _intro) _paginaIntro(c, p),
                      _paginaPerfil(c),
                    ],
                  ),
                ),
                // Puntos y botón.
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                  child: Column(
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          for (int i = 0; i <= _ultima; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              width: i == _actual ? 22 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: i == _actual ? c.tinta : c.linea,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                          onPressed: _guardando
                              ? null
                              : (enPerfil ? _empezar : () => _ir(_actual + 1)),
                          child: _guardando
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2.5),
                                )
                              : Text(enPerfil ? 'Empezar' : 'Siguiente'),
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
    );
  }

  Widget _paginaIntro(AppColores c, _Pagina p) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Container(
            width: 132,
            height: 132,
            decoration: BoxDecoration(color: c.tinta, shape: BoxShape.circle),
            child: Icon(p.icono, size: 60, color: c.acento),
          ),
          const SizedBox(height: 36),
          Text(
            p.titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5),
          ),
          const SizedBox(height: 12),
          Text(
            p.texto,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, height: 1.45, color: c.textoSuave),
          ),
        ],
      ),
    );
  }

  Widget _paginaPerfil(AppColores c) {
    final List<TextInputFormatter> soloNumeros = <TextInputFormatter>[
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(4),
    ];
    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: <Widget>[
          const Text(
            'Crea tu perfil',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5),
          ),
          const SizedBox(height: 6),
          Text('Solo tarda un momento.', style: TextStyle(color: c.textoSuave)),
          const SizedBox(height: 24),
          TextFormField(
            controller: _nombre,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            inputFormatters: <TextInputFormatter>[LengthLimitingTextInputFormatter(20)],
            decoration: const InputDecoration(
              labelText: 'Tu nombre',
              prefixIcon: Icon(Icons.person_rounded),
            ),
            validator: Validadores.nombre,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<Moneda>(
            initialValue: _moneda,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Moneda',
              prefixIcon: Icon(Icons.payments_rounded),
            ),
            items: <DropdownMenuItem<Moneda>>[
              for (final Moneda m in Moneda.todas)
                DropdownMenuItem<Moneda>(
                  value: m,
                  child: Text('${m.codigo}  ${m.simbolo}  ${m.nombre}', overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (Moneda? m) {
              if (m != null) setState(() => _moneda = m);
            },
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Proteger con PIN'),
            subtitle: const Text('Se pedirá al abrir la app. Puedes cambiarlo en Ajustes.'),
            value: _usarPin,
            onChanged: (bool v) => setState(() => _usarPin = v),
          ),
          if (_usarPin) ...<Widget>[
            const SizedBox(height: 8),
            TextFormField(
              controller: _pin,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: soloNumeros,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'PIN de 4 números',
                prefixIcon: Icon(Icons.lock_rounded),
              ),
              validator: Validadores.pin,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _repite,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: soloNumeros,
              decoration: const InputDecoration(
                labelText: 'Repite el PIN',
                prefixIcon: Icon(Icons.lock_outline_rounded),
              ),
              validator: (String? v) => v == _pin.text ? null : 'Los PIN no coinciden',
            ),
          ],
        ],
      ),
    );
  }
}
