import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:math';

class AvaliacaoPage extends StatefulWidget {
  final Map<String, dynamic> cerveja;
  final String eventoId;

  const AvaliacaoPage({
    super.key,
    required this.cerveja,
    required this.eventoId,
  });

  @override
  State<AvaliacaoPage> createState() => _AvaliacaoPageState();
}

class _AvaliacaoPageState extends State<AvaliacaoPage> {
  final _formKey = GlobalKey<FormState>();

  int aroma = 1;
  int aparencia = 1;
  int sabor = 1;
  int sensacaoBoca = 1;
  int geral = 1;

  String? _deviceId;
  bool _salvando = false;

  int get total => aroma + aparencia + sabor + sensacaoBoca + geral;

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
    setState(() {
      _deviceId = savedId;
    });
  }

  Future<bool> _jaAvaliou() async {
    final result = await Supabase.instance.client
        .from('avaliacoes')
        .select('id')
        .eq('cerveja_id', widget.cerveja['id'])
        .eq('device_id', _deviceId!)
        .maybeSingle();

    return result != null;
  }

  Future<void> _confirmarEnvio() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar envio'),
        content: const Text(
          'Tem certeza que deseja enviar sua avaliação?\n\n'
          '⚠️ Atenção: Não será possível alterar ou excluir depois.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      _salvarAvaliacao();
    }
  }

  Future<void> _salvarAvaliacao() async {
    if (_deviceId == null) return;

    setState(() => _salvando = true);

    try {
      if (await _jaAvaliou()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Você já avaliou esta cerveja.')),
          );
        }
        return;
      }

      await Supabase.instance.client.from('avaliacoes').insert({
        'evento_id': widget.eventoId,
        'cerveja_id': widget.cerveja['id'],
        'aroma': aroma,
        'aparencia': aparencia,
        'sabor': sabor,
        'sensacao_boca': sensacaoBoca,
        'geral': geral,
        'total': total,
        'device_id': _deviceId,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Avaliação registrada com sucesso!')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar avaliação: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Widget _buildSlider(String label, int max, int valorAtual, void Function(int) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label: $valorAtual', style: const TextStyle(fontWeight: FontWeight.bold)),
        Slider(
          value: valorAtual.toDouble(),
          min: 1,
          max: max.toDouble(),
          divisions: max - 1,
          label: valorAtual.toString(),
          onChanged: (v) => setState(() => onChanged(v.toInt())),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cerveja = widget.cerveja;

    return Scaffold(
      appBar: AppBar(title: const Text('Avaliar Cerveja')),
      body: _salvando || _deviceId == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (cerveja['imagem_url'] != null)
                      Center(
                        child: Image.network(
                          cerveja['imagem_url'],
                          height: 150,
                          width: 150,
                          fit: BoxFit.cover,
                        ),
                      ),
                    const SizedBox(height: 12),
                    Text(
                      cerveja['nome'] ?? '',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    Text('Cervejaria: ${cerveja['cervejaria'] ?? '-'}'),
                    Text('Estilo: ${cerveja['estilo'] ?? '-'}'),
                    Text('Teor alcoólico: ${cerveja['teor_alcoolico'] ?? '-'}%'),
                    const SizedBox(height: 8),
                    Text(cerveja['descricao'] ?? ''),
                    const Divider(height: 32),

                    _buildSlider('Aroma (1-12)', 12, aroma, (v) => aroma = v),
                    _buildSlider('Aparência (1-3)', 3, aparencia, (v) => aparencia = v),
                    _buildSlider('Sabor (1-20)', 20, sabor, (v) => sabor = v),
                    _buildSlider('Sensação de Boca (1-5)', 5, sensacaoBoca, (v) => sensacaoBoca = v),
                    _buildSlider('Geral (1-10)', 10, geral, (v) => geral = v),

                    const SizedBox(height: 16),
                    Text('Total: $total pontos', style: const TextStyle(fontWeight: FontWeight.bold)),

                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _confirmarEnvio,
                        child: const Text('Enviar Avaliação'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
