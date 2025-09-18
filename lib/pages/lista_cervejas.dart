import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'cadastro_cerveja.dart';

class ListaCervejasPage extends StatefulWidget {
  const ListaCervejasPage({super.key});

  @override
  State<ListaCervejasPage> createState() => _ListaCervejasPageState();
}

class _ListaCervejasPageState extends State<ListaCervejasPage> {
  List<Map<String, dynamic>> _cervejas = [];
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _carregarCervejas();
  }

  Future<void> _carregarCervejas() async {
    setState(() => _carregando = true);

    final response = await Supabase.instance.client
        .from('cervejas')
        .select(
            'id, nome, estilo, evento_id, teor_alcoolico, descricao, imagem_url, cervejaria, eventos(nome)')
        .order('nome');

    setState(() {
      _cervejas = List<Map<String, dynamic>>.from(response);
      _carregando = false;
    });
  }

  Future<void> _editarCerveja(Map<String, dynamic> cerveja) async {
    final atualizado = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CadastroCervejaPage(cerveja: cerveja),
      ),
    );

    if (atualizado == true) {
      _carregarCervejas();
    }
  }

  Future<void> _removerImagemDoBucket(String urlPublica) async {
    try {
      final path = urlPublica
          .split('/storage/v1/object/public/cervejas-imagens/')
          .last;

      await Supabase.instance.client.storage
          .from('cervejas-imagens')
          .remove([path]);

      debugPrint('Imagem removida do bucket com sucesso.');
    } catch (e) {
      debugPrint('Erro ao remover imagem do bucket: $e');
    }
  }

  Future<void> _excluirCerveja(Map<String, dynamic> cerveja) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir cerveja'),
        content: Text(
            'Tem certeza que deseja excluir "${cerveja['nome']}"? Esta ação não poderá ser desfeita.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    try {
      // Remove imagem do bucket, se existir
      if (cerveja['imagem_url'] != null) {
        await _removerImagemDoBucket(cerveja['imagem_url']);
      }

      // Remove registro da tabela
      await Supabase.instance.client
          .from('cervejas')
          .delete()
          .eq('id', cerveja['id']);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cerveja excluída com sucesso!')),
        );
        _carregarCervejas();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao excluir cerveja: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lista de Cervejas')),
      body: _carregando
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _carregarCervejas,
              child: ListView.builder(
                itemCount: _cervejas.length,
                itemBuilder: (context, index) {
                  final cerveja = _cervejas[index];
                  return ListTile(
                    title: Text(cerveja['nome']),
                    subtitle: Text(
                      '${cerveja['estilo'] ?? 'Sem estilo'}'
                      ' • Evento: ${cerveja['eventos']?['nome'] ?? '—'}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () => _editarCerveja(cerveja),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          color: Colors.red,
                          onPressed: () => _excluirCerveja(cerveja),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
    );
  }
}
