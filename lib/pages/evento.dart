import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'avaliacao.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:math';

class EventoPublicoPage extends StatefulWidget {
  final String eventoId;
  const EventoPublicoPage({super.key, required this.eventoId});

  @override
  State<EventoPublicoPage> createState() => _EventoPublicoPageState();
}

class _EventoPublicoPageState extends State<EventoPublicoPage> {
  bool _carregando = true;
  Map<String, dynamic>? _evento;
  List<Map<String, dynamic>> _cervejas = [];
  String? _deviceId;
  Map<String, int> _notasAvaliadas = {};
  
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy', 'pt_BR');

  @override
  void initState() {
    super.initState();
    _initDeviceId();
  }

  Future<void> _initDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    var savedId = prefs.getString('device_id');
    if (savedId == null) {
      savedId = 'dev-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(999999)}';
      await prefs.setString('device_id', savedId);
    }
    _deviceId = savedId;
    _carregarDados();
  }

  Future<void> _carregarDados() async {
    if (_deviceId == null) return;

    setState(() => _carregando = true);

    // Evento
    final evento = await Supabase.instance.client
        .from('eventos')
        .select('id, nome, descricao, data_inicio, data_fim, banner_url')
        .eq('id', widget.eventoId)
        .single();

    // Cervejas
    final cervejas = await Supabase.instance.client
        .from('cervejas')
        .select('id, nome, cervejaria, estilo, teor_alcoolico, descricao, imagem_url')
        .eq('evento_id', widget.eventoId)
        .order('nome');

    // Avaliações já feitas por este device
    final avaliacoes = await Supabase.instance.client
        .from('avaliacoes')
        .select('cerveja_id, total')
        .eq('evento_id', widget.eventoId)
        .eq('device_id', _deviceId!);

    // Transforma em Map: {cerveja_id: total}
    final Map<String, int> notasAvaliadas = {};
    for (final a in avaliacoes) {
      notasAvaliadas[a['cerveja_id']] = a['total'] as int;
    }        

    setState(() {
      _evento = evento;
      _cervejas = List<Map<String, dynamic>>.from(cervejas);
      _notasAvaliadas = notasAvaliadas;
      _carregando = false;
    });
  }

  void _avaliarCerveja(Map<String, dynamic> cerveja) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AvaliacaoPage(
          cerveja: cerveja,
          eventoId: _evento!['id'],
        ),
      ),
    ).then((atualizou) {
      if (atualizou == true) {
        _carregarDados(); // recarrega para atualizar botões
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_carregando) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_evento == null) {
      return const Scaffold(
        body: Center(child: Text('Evento não encontrado')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(_evento!['nome'])),
      body: RefreshIndicator(
        onRefresh: _carregarDados,
        child: ListView(
          children: [
            if (_evento!['banner_url'] != null)
              Image.network(_evento!['banner_url'], fit: BoxFit.cover),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _evento!['nome'],
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(_evento!['descricao'] ?? ''),
                  const SizedBox(height: 8),
                  Text(
                    'De ${_dateFormat.format(DateTime.parse(_evento!['data_inicio']))} '
                    'até ${_dateFormat.format(DateTime.parse(_evento!['data_fim']))}',
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Cervejas disponíveis',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
            ..._cervejas.map((cerveja) {
              final nota = _notasAvaliadas[cerveja['id']];

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  leading: cerveja['imagem_url'] != null
                      ? Image.network(
                          cerveja['imagem_url'],
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                        )
                      : const Icon(Icons.local_drink, size: 40),
                  title: Text(cerveja['nome']),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${cerveja['estilo'] ?? ''} • ${cerveja['teor_alcoolico'] ?? '-'}%',
                      ),
                      if (nota != null)
                        Text(
                          '🍺 Sua nota: $nota pontos',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.brown,
                          ),
                        ),
                    ],
                  ),
                  trailing: ElevatedButton(
                    onPressed: nota != null ? null : () => _avaliarCerveja(cerveja),
                    child: const Text('Avaliar'),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
