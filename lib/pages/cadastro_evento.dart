import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';

class CadastroEventoPage extends StatefulWidget {
  final Map<String, dynamic>? evento;

  const CadastroEventoPage({super.key, this.evento});

  @override
  State<CadastroEventoPage> createState() => _CadastroEventoPageState();
}

class _CadastroEventoPageState extends State<CadastroEventoPage> {
  final _formKey = GlobalKey<FormState>();

  final _nomeController = TextEditingController();
  final _descricaoController = TextEditingController();
  final _localController = TextEditingController();
  final _codigoAcessoController = TextEditingController();

  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy', 'pt_BR');

  DateTime? _dataInicio;
  DateTime? _dataFim;
  String _status = 'rascunho';

  File? _imagemSelecionada;
  final ImagePicker _picker = ImagePicker();
  String? _bannerUrlExistente;

  @override
  void initState() {
    super.initState();

    if (widget.evento != null) {
      _nomeController.text = widget.evento!['nome'] ?? '';
      _descricaoController.text = widget.evento!['descricao'] ?? '';
      _localController.text = widget.evento!['local'] ?? '';
      _codigoAcessoController.text = widget.evento!['codigo_acesso'] ?? '';
      _status = widget.evento!['status'] ?? 'rascunho';
      _bannerUrlExistente = widget.evento!['banner_url'];

      if (widget.evento!['data_inicio'] != null) {
        _dataInicio = DateTime.parse(widget.evento!['data_inicio']);
      }
      if (widget.evento!['data_fim'] != null) {
        _dataFim = DateTime.parse(widget.evento!['data_fim']);
      }
    }
  }

  Future<void> _selecionarData(bool inicio) async {
    final data = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: const Locale('pt', 'BR'),
    );
    if (data != null) {
      setState(() {
        if (inicio) {
          _dataInicio = data;
        } else {
          _dataFim = data;
        }
      });
    }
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
      final path = 'banners/$fileName';

      await Supabase.instance.client.storage
          .from('eventos-banners')
          .upload(path, imagem);

      final publicUrl = Supabase.instance.client.storage
          .from('eventos-banners')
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
          .split('/storage/v1/object/public/eventos-banners/')
          .last;

      await Supabase.instance.client.storage
          .from('eventos-banners')
          .remove([path]);

      debugPrint('Imagem removida do bucket com sucesso.');
    } catch (e) {
      debugPrint('Erro ao remover imagem do bucket: $e');
    }
  }

  Future<void> _salvarEvento() async {
    if (!_formKey.currentState!.validate()) return;

    String? bannerUrl = _bannerUrlExistente;

    // Usuário removeu imagem
    if (_imagemSelecionada == null && _bannerUrlExistente == null) {
      bannerUrl = null;
    }

    // Usuário selecionou nova imagem
    if (_imagemSelecionada != null) {
      final uploadedUrl = await _uploadImagem(_imagemSelecionada!);
      if (uploadedUrl != null) {
        bannerUrl = uploadedUrl;
      }
    }

    final dados = {
      'nome': _nomeController.text,
      'descricao': _descricaoController.text.isEmpty
          ? null
          : _descricaoController.text,
      'data_inicio': _dataInicio?.toIso8601String(),
      'data_fim': _dataFim?.toIso8601String(),
      'local': _localController.text.isEmpty ? null : _localController.text,
      'codigo_acesso':
          _codigoAcessoController.text.isEmpty ? null : _codigoAcessoController.text,
      'status': _status,
      'banner_url': bannerUrl,
    };

    try {
      if (widget.evento == null) {
        await Supabase.instance.client.from('eventos').insert(dados);
      } else {
        await Supabase.instance.client
            .from('eventos')
            .update(dados)
            .eq('id', widget.evento!['id']);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.evento == null
              ? 'Evento cadastrado com sucesso!'
              : 'Evento atualizado com sucesso!'),
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao salvar evento: $e')),
      );
    }
  }

  Widget _buildBannerWidget() {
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
                  if (_bannerUrlExistente != null) {
                    await _removerImagemDoBucket(_bannerUrlExistente!);
                  }
                  setState(() {
                    _imagemSelecionada = null;
                    _bannerUrlExistente = null;
                  });
                },
                icon: const Icon(Icons.delete),
                label: const Text('Remover'),
              ),
            ],
          ),
        ],
      );
    } else if (_bannerUrlExistente != null) {
      return Column(
        children: [
          Image.network(_bannerUrlExistente!, height: 150, fit: BoxFit.cover),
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
                  await _removerImagemDoBucket(_bannerUrlExistente!);
                  setState(() {
                    _bannerUrlExistente = null;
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
      appBar: AppBar(title: const Text('Cadastro de Evento')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _nomeController,
                decoration: const InputDecoration(labelText: 'Nome do evento'),
                validator: (value) =>
                    value!.isEmpty ? 'Informe o nome' : null,
              ),
              TextFormField(
                controller: _descricaoController,
                decoration: const InputDecoration(labelText: 'Descrição'),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              Text('Banner do evento:'),
              const SizedBox(height: 8),
              _buildBannerWidget(),
              const SizedBox(height: 8),
              Text(
                '📌 Dica: Use uma imagem retangular (proporção 16:9 ou 3:1), '
                'com pelo menos 1200px de largura, formato JPG ou PNG, '
                'e tamanho máximo de 500KB para melhor qualidade.',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ListTile(
                      title: Text(
                        _dataInicio == null
                            ? 'Data início'
                            : 'Início: ${_dateFormat.format(_dataInicio!)}',
                      ),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: () => _selecionarData(true),
                    ),
                  ),
                  Expanded(
                    child: ListTile(
                      title: Text(
                        _dataFim == null
                            ? 'Data fim'
                            : 'Fim: ${_dateFormat.format(_dataFim!)}',
                      ),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: () => _selecionarData(false),
                    ),
                  ),
                ],
              ),
              TextFormField(
                controller: _localController,
                decoration: const InputDecoration(labelText: 'Local'),
              ),
              TextFormField(
                controller: _codigoAcessoController,
                decoration: const InputDecoration(labelText: 'Código de acesso'),
              ),
              DropdownButtonFormField<String>(
                value: _status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: const [
                  DropdownMenuItem(value: 'rascunho', child: Text('Rascunho')),
                  DropdownMenuItem(value: 'ativo', child: Text('Ativo')),
                  DropdownMenuItem(value: 'finalizado', child: Text('Finalizado')),
                ],
                onChanged: (value) => setState(() => _status = value!),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _salvarEvento,
                child: const Text('Salvar Evento'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
