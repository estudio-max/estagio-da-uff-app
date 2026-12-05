import 'package:material_ui/material_ui.dart';

import '../dominio/cursos_uff.dart';
import '../dominio/modelos.dart';

/// Rótulo da concedente nas opções e no campo de busca.
String rotuloConcedente(Concedente c) =>
    '${c.razaoSocial}'
    '${c.fantasiaDistinta.isEmpty ? '' : ' (${c.fantasiaDistinta})'}'
    '${c.documentoFormatado.isEmpty ? '' : ' · ${c.documentoFormatado}'}';

/// PD07: escolhe a concedente digitando parte do nome ou do CPF/CNPJ, em vez
/// de procurar numa lista que cresce a cada cadastro.
class SeletorConcedente extends StatelessWidget {
  const SeletorConcedente({
    required this.concedentes,
    required this.selecionada,
    required this.aoEscolher,
    this.erro,
    super.key,
  });

  final List<Concedente> concedentes;
  final Concedente? selecionada;
  final ValueChanged<Concedente?> aoEscolher;
  final String? erro;

  static const _maximoOpcoes = 30;

  @override
  Widget build(BuildContext context) => Autocomplete<Concedente>(
    // A lista chega depois do primeiro quadro: recria o campo uma vez, com o
    // valor. Não depende da escolha, para não apagar o que se está digitando.
    key: ValueKey(concedentes.isEmpty),
    initialValue: TextEditingValue(
      text: selecionada == null ? '' : rotuloConcedente(selecionada!),
    ),
    displayStringForOption: rotuloConcedente,
    optionsBuilder: (valor) {
      final texto = valor.text;
      if (selecionada != null && texto == rotuloConcedente(selecionada!)) {
        return const [];
      }
      return concedentes.where((c) => c.corresponde(texto)).take(_maximoOpcoes);
    },
    onSelected: aoEscolher,
    fieldViewBuilder: (context, controller, foco, aoEnviar) => TextField(
      controller: controller,
      focusNode: foco,
      onSubmitted: (_) => aoEnviar(),
      onChanged: (texto) {
        if (selecionada != null && texto != rotuloConcedente(selecionada!)) {
          aoEscolher(null);
        }
      },
      decoration: InputDecoration(
        labelText: 'Concedente',
        helperText: 'Digite parte do nome, do nome fantasia ou do CNPJ',
        errorText: erro,
        prefixIcon: const Icon(Icons.search),
      ),
    ),
  );
}

/// Lista de textos editada como etiquetas (e-mails adicionais, cursos).
class CampoEtiquetas extends StatelessWidget {
  const CampoEtiquetas({
    required this.rotulo,
    required this.itens,
    required this.aoMudar,
    required this.botao,
    required this.aoAdicionar,
    this.erro,
    this.ajuda,
    super.key,
  });

  final String rotulo;
  final List<String> itens;
  final ValueChanged<List<String>> aoMudar;
  final String botao;

  /// Abre o diálogo e devolve a lista nova inteira, ou null se cancelado.
  final Future<List<String>?> Function(BuildContext) aoAdicionar;
  final String? erro;
  final String? ajuda;

  @override
  Widget build(BuildContext context) => InputDecorator(
    decoration: InputDecoration(
      labelText: rotulo,
      errorText: erro,
      helperText: ajuda,
    ),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final item in itens)
          InputChip(
            label: Text(item),
            onDeleted: () => aoMudar([
              for (final i in itens)
                if (i != item) i,
            ]),
            deleteButtonTooltipMessage: 'Remover',
          ),
        TextButton.icon(
          icon: const Icon(Icons.add, size: 18),
          label: Text(botao),
          onPressed: () async {
            // Devolve a lista inteira já atualizada (o diálogo de cursos
            // também desmarca).
            final novos = await aoAdicionar(context);
            if (novos != null) aoMudar(novos.toSet().toList());
          },
        ),
      ],
    ),
  );
}

/// Pede um e-mail num diálogo (PD01).
Future<List<String>?> pedirEmail(BuildContext context) async {
  final campo = TextEditingController();
  String? erro;
  final email = await showDialog<String>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        void confirmar() {
          final texto = campo.text.trim();
          if (!emailValido(texto)) {
            setState(() => erro = 'E-mail inválido.');
            return;
          }
          Navigator.of(context).pop(texto);
        }

        return AlertDialog(
          title: const Text('Adicionar e-mail'),
          content: TextField(
            controller: campo,
            autofocus: true,
            keyboardType: TextInputType.emailAddress,
            onSubmitted: (_) => confirmar(),
            decoration: InputDecoration(labelText: 'E-mail', errorText: erro),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(onPressed: confirmar, child: const Text('Adicionar')),
          ],
        );
      },
    ),
  );
  campo.dispose();
  return email == null ? null : [email];
}

/// Escolhe cursos da lista da UFF, com busca (PD01, D32).
Future<List<String>?> escolherCursos(
  BuildContext context,
  List<String> jaEscolhidos,
) => showDialog<List<String>>(
  context: context,
  builder: (_) => _DialogoCursos(jaEscolhidos: jaEscolhidos),
);

class _DialogoCursos extends StatefulWidget {
  const _DialogoCursos({required this.jaEscolhidos});

  final List<String> jaEscolhidos;

  @override
  State<_DialogoCursos> createState() => _DialogoCursosState();
}

class _DialogoCursosState extends State<_DialogoCursos> {
  late final Set<String> _marcados = {...widget.jaEscolhidos};
  String _busca = '';

  @override
  Widget build(BuildContext context) {
    final termo = paraBusca(_busca);
    final lista = [
      for (final c in cursosUff)
        if (paraBusca(c).contains(termo)) c,
    ];
    return AlertDialog(
      title: const Text('Cursos de preferência'),
      content: SizedBox(
        width: 520,
        height: 460,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Buscar curso ou cidade',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _busca = v),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                children: [
                  for (final c in lista)
                    CheckboxListTile(
                      dense: true,
                      value: _marcados.contains(c),
                      title: Text(c),
                      onChanged: (v) => setState(
                        () =>
                            v == true ? _marcados.add(c) : _marcados.remove(c),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop([
            for (final c in cursosUff)
              if (_marcados.contains(c)) c,
          ]),
          child: Text('Escolher (${_marcados.length})'),
        ),
      ],
    );
  }
}
