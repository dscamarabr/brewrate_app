import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'pages/cadastro_evento.dart';
import 'pages/check_credenciais.dart';
import 'pages/cadastro_cerveja.dart';
import 'pages/lista_cervejas.dart';
import 'pages/lista_eventos.dart';
import 'pages/evento.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa o Supabase
  await Supabase.initialize(
    url: 'https://lllthpsqicxwtuyvntgm.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImxsbHRocHNxaWN4d3R1eXZudGdtIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTczNzU5NDQsImV4cCI6MjA3Mjk1MTk0NH0.XiKp1nklgBhKf2_WxyoQ-0GHsRv8lba-pBIb9i4HL1M',
  );

  runApp(const BrewRateApp());
}

class BrewRateApp extends StatelessWidget {
  const BrewRateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BrewRate',
      theme: ThemeData(
        primarySwatch: Colors.amber,
        useMaterial3: true,
      ),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('pt', 'BR'),
      ],
      // Aqui tratamos as rotas dinâmicas
      onGenerateRoute: (settings) {
        // Exemplo de rota: /evento-publico?id=123
        if (settings.name != null && settings.name!.startsWith('/evento-publico')) {
          final uri = Uri.parse(settings.name!);
          final eventoId = uri.queryParameters['id'] ?? '';
          return MaterialPageRoute(
            builder: (_) => EventoPublicoPage(eventoId: eventoId),
          );
        }

        // Rota padrão (home)
        return MaterialPageRoute(builder: (_) => const HomePage());
      },
      initialRoute: '/', // rota inicial padrão
    );
  }

}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('BrewRate')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () async {
                // Abre a tela de verificação
                final autorizado = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => const CheckCredenciaisPage()),
                );

                // Se autorizado == true, abre o cadastro de evento
                if (autorizado == true) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CadastroEventoPage()),
                  );
                } else if (autorizado == false) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Acesso negado')),
                  );
                }
              },
              child: const Text('Cadastrar Evento'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ListaEventosPage()),
                );
              },
              child: const Text('Listar Eventos'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CadastroCervejaPage()),
                );
              },
              child: const Text('Cadastrar Cerveja'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ListaCervejasPage()),
                );
              },
              child: const Text('Listar Cervejas'),
            ),            
          ],
        ),
      ),
    );
  }
}
