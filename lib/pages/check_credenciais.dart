import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CheckCredenciaisPage extends StatefulWidget {
  const CheckCredenciaisPage({super.key});

  @override
  State<CheckCredenciaisPage> createState() => _CheckCredenciaisPageState();
}

class _CheckCredenciaisPageState extends State<CheckCredenciaisPage> {
  final emailController = TextEditingController();
  final senhaController = TextEditingController();
  bool carregando = false;

  Future<void> validarCredenciais() async {
    setState(() => carregando = true);

    try {
      // Chamada ao Supabase usando RPC (função SQL) para validar
      final response = await Supabase.instance.client
          .rpc('validar_admin', params: {
        'p_email': emailController.text.trim(),
        'p_senha': senhaController.text
      });

      setState(() => carregando = false);

      if (response != null && response == true) {
        // Usuário é admin → retorna true para a tela anterior
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Credenciais inválidas ou sem permissão')),
        );
      }
    } catch (e) {
      setState(() => carregando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao validar: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verificação de acesso')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: emailController,
              decoration: const InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: senhaController,
              decoration: const InputDecoration(labelText: 'Senha'),
              obscureText: true,
            ),
            const SizedBox(height: 20),
            carregando
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: validarCredenciais,
                    child: const Text('Verificar'),
                  ),
          ],
        ),
      ),
    );
  }
}
