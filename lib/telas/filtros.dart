/// PD17: as peças dos filtros, iguais nas listas de convênios e de concedentes.
library;

import 'package:material_ui/material_ui.dart';

import '../dominio/modelos.dart';
import 'tema.dart';

/// Do mais comum ao menos comum no dia a dia da Divisão.
const ordemVigencias = [
  Vigencia.vigente,
  Vigencia.aIniciar,
  Vigencia.emTramitacao,
  Vigencia.comPendencia,
  Vigencia.vencido,
  Vigencia.cancelado,
];

// O tema do chip não pinta o texto do selecionado no Material 3: vai aqui.
TextStyle estiloChip(bool selecionado) => TextStyle(
  fontWeight: FontWeight.w500,
  fontSize: 14,
  color: selecionado ? Colors.white : Cores.texto,
);

/// O nome da opção e quantos itens ela traz.
Widget rotuloContagem(String texto, int n) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    Flexible(child: Text(texto, overflow: TextOverflow.ellipsis)),
    Text(' · $n'),
  ],
);

/// Opção de um grupo em que só uma vale por vez.
class OpcaoUnica extends StatelessWidget {
  const OpcaoUnica({
    required this.texto,
    required this.n,
    required this.selecionada,
    required this.aoEscolher,
    super.key,
  });

  final String texto;
  final int n;
  final bool selecionada;
  final VoidCallback aoEscolher;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: rotuloContagem(texto, n),
    selected: selecionada,
    showCheckmark: false,
    labelStyle: estiloChip(selecionada),
    onSelected: (_) => aoEscolher(),
  );
}

/// O topo do cartão da lista, com a busca e os filtros.
class PainelFiltros extends StatelessWidget {
  const PainelFiltros({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: Cores.borda),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
    ),
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );
}

/// Um grupo de opções, com o nome ao lado (tela larga) ou em cima (celular).
class GrupoFiltro extends StatelessWidget {
  const GrupoFiltro({required this.nome, required this.opcoes, super.key});

  final String nome;
  final List<Widget> opcoes;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Semantics(
      container: true,
      explicitChildNodes: true,
      label: nome,
      child: LayoutBuilder(
        builder: (context, r) {
          final rotulo = ExcludeSemantics(
            child: Text(
              '$nome:',
              style: const TextStyle(fontSize: 14, color: Cores.textoFraco),
            ),
          );
          final linha = Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: opcoes,
          );
          return r.maxWidth < 600
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [rotulo, const SizedBox(height: 6), linha],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: SizedBox(width: 80, child: rotulo),
                    ),
                    Expanded(child: linha),
                  ],
                );
        },
      ),
    ),
  );
}

/// Os 7 tipos de concedente (RN05); aceita mais de um ao mesmo tempo.
class GrupoTipos extends StatelessWidget {
  const GrupoTipos({
    required this.tipos,
    required this.contagem,
    required this.todos,
    required this.aoMudar,
    super.key,
  });

  /// Os escolhidos; vazio = todos.
  final Set<TipoConcedente> tipos;
  final Map<TipoConcedente, int> contagem;
  final int todos;
  final ValueChanged<Set<TipoConcedente>> aoMudar;

  @override
  Widget build(BuildContext context) => GrupoFiltro(
    nome: 'Tipo',
    opcoes: [
      OpcaoUnica(
        texto: 'Todos os tipos',
        n: todos,
        selecionada: tipos.isEmpty,
        aoEscolher: () => aoMudar(const {}),
      ),
      for (final t in TipoConcedente.values)
        FilterChip(
          label: rotuloContagem(t.rotulo, contagem[t]!),
          selected: tipos.contains(t),
          labelStyle: estiloChip(tipos.contains(t)),
          onSelected: (marcado) =>
              aoMudar(marcado ? {...tipos, t} : ({...tipos}..remove(t))),
        ),
    ],
  );
}

/// "Mostrando X de Y" e "Limpar filtros", quando há filtro ligado, depois do
/// que mais a tela puser na linha ([antes]).
class LinhaResultado extends StatelessWidget {
  const LinhaResultado({
    required this.ativo,
    required this.resultado,
    required this.total,
    required this.aoLimpar,
    this.antes,
    super.key,
  });

  final bool ativo;
  final int resultado;
  final int total;
  final VoidCallback aoLimpar;
  final Widget? antes;

  @override
  Widget build(BuildContext context) => !ativo && antes == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ?antes,
              if (ativo) ...[
                Semantics(
                  liveRegion: true,
                  child: Text(
                    'Mostrando $resultado de $total',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Cores.marinho,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: aoLimpar,
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Limpar filtros'),
                ),
              ],
            ],
          ),
        );
}

/// Bordas laterais (e a de baixo, no último) do cartão que abraça a lista.
class Moldura extends StatelessWidget {
  const Moldura({required this.child, required this.ultimo, super.key});

  final Widget child;
  final bool ultimo;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      border: const Border(
        left: BorderSide(color: Cores.borda),
        right: BorderSide(color: Cores.borda),
        bottom: BorderSide(color: Cores.borda),
      ),
      borderRadius: ultimo
          ? const BorderRadius.vertical(bottom: Radius.circular(16))
          : null,
    ),
    // Para o realce do toque aparecer sobre o fundo branco.
    child: Material(type: MaterialType.transparency, child: child),
  );
}
