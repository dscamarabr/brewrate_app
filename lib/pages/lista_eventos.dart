import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'cadastro_evento.dart';
import 'evento.dart';

class ListaEventosPage extends StatefulWidget {
  const ListaEventosPage({super.key});

  @override
  State<ListaEventosPage> createState() => _ListaEventosPageState();
}

class _ListaEventosPageState extends State<ListaEventosPage> {
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy', 'pt_BR');
  List<Map<String, dynamic>> _eventos = [];
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _carregarEventos();
  }

  Future<void> _carregarEventos() async {
    setState(() => _carregando = true);

    final response = await Supabase.instance.client
        .from('eventos')
        .select()
        .order('data_inicio', ascending: false);

    setState(() {
      _eventos = List<Map<String, dynamic>>.from(response);
      _carregando = false;
    });
  }

  Future<void> _removerImagemEvento(String urlPublica) async {
    try {
      final path = urlPublica
          .split('/storage/v1/object/public/eventos-banners/')
          .last;

      await Supabase.instance.client.storage
          .from('eventos-banners')
          .remove([path]);

      debugPrint('Banner do evento removido do bucket.');
    } catch (e) {
      debugPrint('Erro ao remover banner do evento: $e');
    }
  }

  Future<void> _removerImagemCerveja(String urlPublica) async {
    try {
      final path = urlPublica
          .split('/storage/v1/object/public/cervejas-imagens/')
          .last;

      await Supabase.instance.client.storage
          .from('cervejas-imagens')
          .remove([path]);

      debugPrint('Imagem da cerveja removida do bucket.');
    } catch (e) {
      debugPrint('Erro ao remover imagem da cerveja: $e');
    }
  }

  Future<void> _excluirEvento(Map<String, dynamic> evento) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir evento'),
        content: Text(
            'Tem certeza que deseja excluir o evento "${evento['nome']}"?\n\n'
            'Isso também excluirá todas as cervejas associadas e suas imagens.'),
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
      // 1. Remove banner do evento, se existir
      if (evento['banner_url'] != null) {
        await _removerImagemEvento(evento['banner_url']);
      }

      // 2. Busca cervejas associadas
      final cervejas = await Supabase.instance.client
          .from('cervejas')
          .select('id, imagem_url')
          .eq('evento_id', evento['id']);

      // 3. Remove imagens das cervejas
      for (final cerveja in cervejas) {
        if (cerveja['imagem_url'] != null) {
          await _removerImagemCerveja(cerveja['imagem_url']);
        }
      }

      // 4. Exclui cervejas associadas
      await Supabase.instance.client
          .from('cervejas')
          .delete()
          .eq('evento_id', evento['id']);

      // 5. Exclui o evento
      await Supabase.instance.client
          .from('eventos')
          .delete()
          .eq('id', evento['id']);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Evento e cervejas excluídos com sucesso!')),
        );
        _carregarEventos();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao excluir evento: $e')),
        );
      }
    }
  }

  Future<void> _editarEvento(Map<String, dynamic> evento) async {
    final atualizado = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CadastroEventoPage(evento: evento),
      ),
    );

    if (atualizado == true) {
      _carregarEventos();
    }
  }

  void _visualizarEvento(Map<String, dynamic> evento) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EventoPublicoPage(eventoId: evento['id']),
      ),
    );
  }  

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lista de Eventos')),
      body: _carregando
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _carregarEventos,
              child: ListView.builder(
                itemCount: _eventos.length,
                itemBuilder: (context, index) {
                  final evento = _eventos[index];
                  final inicio = evento['data_inicio'] != null
                      ? _dateFormat.format(DateTime.parse(evento['data_inicio']))
                      : '—';
                  final fim = evento['data_fim'] != null
                      ? _dateFormat.format(DateTime.parse(evento['data_fim']))
                      : '—';

                  return ListTile(
                    title: Text(evento['nome']),
                    subtitle: Text('De $inicio até $fim • ${evento['status']}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_red_eye),
                          tooltip: 'Visualizar evento',
                          onPressed: () => _visualizarEvento(evento),
                        ),                        
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () => _editarEvento(evento),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          color: Colors.red,
                          onPressed: () => _excluirEvento(evento),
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
