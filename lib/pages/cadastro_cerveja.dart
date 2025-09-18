import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';

class CadastroCervejaPage extends StatefulWidget {
  final Map<String, dynamic>? cerveja;
  const CadastroCervejaPage({super.key, this.cerveja});

  @override
  State<CadastroCervejaPage> createState() => _CadastroCervejaPageState();
}

class _CadastroCervejaPageState extends State<CadastroCervejaPage> {
  final _formKey = GlobalKey<FormState>();

  String? _eventoSelecionado;
  List<Map<String, dynamic>> _eventos = [];

  final _nomeController = TextEditingController();
  final _estiloController = TextEditingController();
  final _teorController = TextEditingController();
  final _descricaoController = TextEditingController();
  final _cervejariaController = TextEditingController();

  bool _carregando = false;

  File? _imagemSelecionada;
  final ImagePicker _picker = ImagePicker();
  String? _imagemUrlExistente;

  @override
  void initState() {
    super.initState();
    _carregarEventos().then((_) {
      if (widget.cerveja != null) {
        _eventoSelecionado = widget.cerveja!['evento_id'];
        _nomeController.text = widget.cerveja!['nome'] ?? '';
        _estiloController.text = widget.cerveja!['estilo'] ?? '';
        _teorController.text =
            widget.cerveja!['teor_alcoolico']?.toString() ?? '';
        _descricaoController.text = widget.cerveja!['descricao'] ?? '';
        _cervejariaController.text = widget.cerveja!['cervejaria'] ?? '';
        _imagemUrlExistente = widget.cerveja!['imagem_url'];
      }
    });
  }

  Future<void> _excluirCerveja() async {
    if (widget.cerveja == null) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir cerveja'),
        content: const Text('Tem certeza que deseja excluir esta cerveja? Esta ação não poderá ser desfeita.'),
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
      if (_imagemUrlExistente != null) {
        await _removerImagemDoBucket(_imagemUrlExistente!);
      }

      // Remove registro da tabela
      await Supabase.instance.client
          .from('cervejas')
          .delete()
          .eq('id', widget.cerveja!['id']);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cerveja excluída com sucesso!')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao excluir cerveja: $e')),
        );
      }
    }
  }

  Future<void> _carregarEventos() async {
    final response = await Supabase.instance.client
        .from('eventos')
        .select('id, nome')
        .order('nome');

    setState(() {
      _eventos = List<Map<String, dynamic>>.from(response);
    });
  }

  Future<void> _selecionarImagem() async {
    final XFile? imagem = await _picker.pickImage(source: ImageSource.gallery);
    if (imagem != null) {
      setState(() {
        _imagemSelecionada = File(imagem.path);
      });
    }
  }

  Future<String?> _uploadImagem(File imagem) async {
    try {
      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${imagem.path.split('/').last}';
      final path = 'imagens/$fileName';

      await Supabase.instance.client.storage
          .from('cervejas-imagens')
          .upload(path, imagem);

      final publicUrl = Supabase.instance.client.storage
          .from('cervejas-imagens')
          .getPublicUrl(path);

      return publicUrl;
    } catch (e) {
      debugPrint('Erro ao fazer upload: $e');
      return null;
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

  Future<void> _salvarCerveja() async {
    if (!_formKey.currentState!.validate()) return;
    if (_eventoSelecionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione um evento')),
      );
      return;
    }

    setState(() => _carregando = true);

    try {
      String? imagemUrl = _imagemUrlExistente;

      // Usuário removeu imagem
      if (_imagemSelecionada == null && _imagemUrlExistente == null) {
        imagemUrl = null;
      }

      // Usuário selecionou nova imagem
      if (_imagemSelecionada != null) {
        final uploadedUrl = await _uploadImagem(_imagemSelecionada!);
        if (uploadedUrl != null) {
          imagemUrl = uploadedUrl;
        }
      }

      final dados = {
        'evento_id': _eventoSelecionado,
        'nome': _nomeController.text.trim(),
        'estilo': _estiloController.text.trim().isEmpty
            ? null
            : _estiloController.text.trim(),
        'teor_alcoolico': _teorController.text.trim().isEmpty
            ? null
            : double.tryParse(_teorController.text.trim()),
        'descricao': _descricaoController.text.trim().isEmpty
            ? null
            : _descricaoController.text.trim(),
        'cervejaria': _cervejariaController.text.trim().isEmpty
            ? null
            : _cervejariaController.text.trim(),            
        'imagem_url': imagemUrl,
      };

      if (widget.cerveja == null) {
        await Supabase.instance.client.from('cervejas').insert(dados);
      } else {
        await Supabase.instance.client
            .from('cervejas')
            .update(dados)
            .eq('id', widget.cerveja!['id']);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.cerveja == null
                ? 'Cerveja cadastrada com sucesso!'
                : 'Cerveja atualizada com sucesso!'),
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Widget _buildImagemWidget() {
    if (_imagemSelecionada != null) {
      return Column(
        children: [
          Image.file(_imagemSelecionada!, height: 150, fit: BoxFit.cover),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton.icon(
                onPressed: _selecionarImagem,
                icon: const Icon(Icons.image),
                label: const Text('Trocar'),
              ),
              TextButton.icon(
                onPressed: () async {
                  if (_imagemUrlExistente != null) {
                    await _removerImagemDoBucket(_imagemUrlExistente!);
                  }
                  setState(() {
                    _imagemSelecionada = null;
                    _imagemUrlExistente = null;
                  });
                },
                icon: const Icon(Icons.delete),
                label: const Text('Remover'),
              ),
            ],
          ),
        ],
      );
    } else if (_imagemUrlExistente != null) {
      return Column(
        children: [
          Image.network(_imagemUrlExistente!, height: 150, fit: BoxFit.cover),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton.icon(
                onPressed: _selecionarImagem,
                icon: const Icon(Icons.image),
                label: const Text('Trocar'),
              ),
              TextButton.icon(
                onPressed: () async {
                  await _removerImagemDoBucket(_imagemUrlExistente!);
                  setState(() {
                    _imagemUrlExistente = null;
                  });
                },
                icon: const Icon(Icons.delete),
                label: const Text('Remover'),
              ),
            ],
          ),
        ],
      );
    } else {
      return GestureDetector(
        onTap: _selecionarImagem,
        child: Container(
          height: 150,
          color: Colors.grey[300],
          child: const Icon(Icons.add_a_photo, size: 50),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cadastro de Cerveja'),
        actions: [
          if (widget.cerveja != null)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: _excluirCerveja,
            ),
        ],
      ),
      body: _carregando
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(labelText: 'Evento'),
                      value: _eventoSelecionado,
                      items: _eventos
                          .map((evento) => DropdownMenuItem<String>(
                                value: evento['id'],
                                child: Text(evento['nome']),
                              ))
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          _eventoSelecionado = value;
                        });
                      },
                      validator: (value) =>
                          value == null ? 'Selecione um evento' : null,
                    ),
                    TextFormField(
                      controller: _nomeController,
                      decoration:
                          const InputDecoration(labelText: 'Nome da cerveja'),
                      validator: (value) =>
                          value == null || value.isEmpty
                              ? 'Informe o nome'
                              : null,
                    ),
                    TextFormField(
                      controller: _cervejariaController,
                      decoration: const InputDecoration(labelText: 'Cervejaria'),
                    ),                    
                    TextFormField(
                      controller: _estiloController,
                      decoration: const InputDecoration(labelText: 'Estilo'),
                    ),
                    TextFormField(
                      controller: _teorController,
                      decoration: const InputDecoration(labelText: 'Teor alcoólico (%)'),
                      keyboardType: TextInputType.number,
                    ),
                    TextFormField(
                      controller: _descricaoController,
                      decoration: const InputDecoration(labelText: 'Descrição'),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),
                    const Text('Imagem da cerveja:'),
                    const SizedBox(height: 8),
                    _buildImagemWidget(),
                    const SizedBox(height: 8),
                    Text(
                      '📌 Dica: Use uma imagem quadrada (proporção 1:1), com pelo menos 800px de largura e altura, formato JPG ou PNG, e tamanho máximo de ~500KB para melhor qualidade.',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _salvarCerveja,
                      child: const Text('Salvar'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
