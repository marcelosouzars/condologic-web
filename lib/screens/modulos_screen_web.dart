// ==========================================>>> modulos_screen_web.dart
// Tela onde o MASTER ou o SÍNDICO liga e desliga os módulos do condomínio.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service_web.dart';

class ModulosScreenWeb extends StatefulWidget {
  final int tenantId;
  final String nomeCondominio;

  const ModulosScreenWeb({super.key, required this.tenantId, required this.nomeCondominio});

  @override
  State<ModulosScreenWeb> createState() => _ModulosScreenWebState();
}

class _ModulosScreenWebState extends State<ModulosScreenWeb> {
  final ApiServiceWeb _api = ApiServiceWeb();
  List<dynamic> _modulos = [];
  bool _carregando = true;
  String? _salvandoChave;
  String _modoIA = 'dupla';
  bool _salvandoIA = false;

  static const Map<String, String> _opcoesIA = {
    'dupla': 'Dupla conferência (Gemini + Claude): mais precisa',
    'gemini': 'Só Google Gemini',
    'claude': 'Só Claude',
  };

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() => _carregando = true);
    try {
      final lista = await _api.getModulos(widget.tenantId);
      String modo = 'dupla';
      try {
        modo = await _api.getModoIA(widget.tenantId);
      } catch (_) {}
      if (mounted) {
        setState(() {
          _modulos = lista;
          _modoIA = _opcoesIA.containsKey(modo) ? modo : 'dupla';
        });
      }
    } catch (e) {
      _erro(e);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _alternar(Map<String, dynamic> modulo, bool ativo) async {
    setState(() => _salvandoChave = modulo['chave']);
    try {
      final lista = await _api.alterarModulo(widget.tenantId, modulo['chave'], ativo);
      if (mounted) {
        setState(() => _modulos = lista);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("${modulo['nome']} ${ativo ? 'ligado' : 'desligado'}."),
          backgroundColor: Colors.green,
        ));
      }
    } catch (e) {
      _erro(e);
    } finally {
      if (mounted) setState(() => _salvandoChave = null);
    }
  }

  Future<void> _salvarModoIA(String modo) async {
    setState(() => _salvandoIA = true);
    try {
      await _api.alterarModoIA(widget.tenantId, modo);
      if (mounted) {
        setState(() => _modoIA = modo);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Modo da IA atualizado.'), backgroundColor: Colors.green));
      }
    } catch (e) {
      _erro(e);
    } finally {
      if (mounted) setState(() => _salvandoIA = false);
    }
  }

  Widget _cardConfigIA() {
    return Card(
      color: Colors.blue[50],
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.auto_awesome, color: Colors.blue[900]),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('IA da leitura dos medidores', style: TextStyle(fontWeight: FontWeight.bold)),
                  Text('Na dupla conferência as duas IAs leem a foto e o app avisa o leiturista quando elas discordam.',
                      style: TextStyle(color: Colors.grey[700], fontSize: 13)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            _salvandoIA
                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                : DropdownButton<String>(
                    value: _modoIA,
                    items: _opcoesIA.entries
                        .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null && v != _modoIA) _salvarModoIA(v);
                    },
                  ),
          ],
        ),
      ),
    );
  }

  void _erro(Object e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(e.toString().replaceAll('Exception: ', '')),
      backgroundColor: Colors.red,
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (_carregando) return const Center(child: CircularProgressIndicator());

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Módulos do Condomínio',
              style: GoogleFonts.montserrat(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blue[900])),
          const SizedBox(height: 4),
          Text('${widget.nomeCondominio}: ligue apenas os módulos que este condomínio vai usar.',
              style: TextStyle(color: Colors.grey[700])),
          const SizedBox(height: 20),
          _cardConfigIA(),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              itemCount: _modulos.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final m = Map<String, dynamic>.from(_modulos[i]);
                final bool disponivel = m['disponivel'] == true;
                final bool ativo = m['ativo'] == true;
                final bool salvando = _salvandoChave == m['chave'];

                return Card(
                  elevation: 1,
                  child: ListTile(
                    leading: Icon(
                      ativo ? Icons.check_circle : Icons.extension_outlined,
                      color: ativo ? Colors.green : Colors.grey,
                    ),
                    title: Row(children: [
                      Flexible(child: Text(m['nome'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold))),
                      if (!disponivel) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: Colors.orange[100], borderRadius: BorderRadius.circular(10)),
                          child: Text('EM BREVE', style: TextStyle(fontSize: 11, color: Colors.orange[900], fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ]),
                    subtitle: Text(m['descricao'] ?? ''),
                    trailing: salvando
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                        : Switch(
                            value: ativo,
                            onChanged: disponivel ? (v) => _alternar(m, v) : null,
                          ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
