import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../dados/repositorio.dart';
import '../dominio/exportacao.dart';
import '../dominio/filtro_convenios.dart';
import '../dominio/modelos.dart';
import 'comum.dart';
import 'convenio_detalhe.dart';
import 'convenio_form.dart';
import 'filtros.dart';
import 'tema.dart';

class ConveniosPage extends StatefulWidget {
  const ConveniosPage({
    required this.repo,
    DateTime Function()? agora,
    this.salvarArquivo,
    super.key,
  }) : agora = agora ?? DateTime.now;

  final Repositorio repo;
  final DateTime Function() agora;

  /// PD08: grava a planilha exportada; sem ele, o botão não aparece.
  final SalvarArquivo? salvarArquivo;

  @override
  State<ConveniosPage> createState() => _ConveniosPageState();
}

class _ConveniosPageState extends State<ConveniosPage> {
  var _filtro = const FiltroConvenios();
  final _busca = TextEditingController();
  int _pagina = 1;
  final _rolagem = ScrollController();
  // Guardados para não reabrir os streams a cada busca ou filtro.
  late final _concedentes = widget.repo.concedentes();
  late final _convenios = widget.repo.convenios();

  @override
  void initState() {
    super.initState();
    // PD06: convênios com etapas registradas antes da cópia da etapa atual
    // ganham a cópia; a lista se atualiza sozinha pelo stream. Se falhar, a
    // lista só fica sem a etapa desses convênios.
    widget.repo.preencherEtapasAtuais().catchError((_) => 0);
  }

  @override
  void dispose() {
    _busca.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  /// Muda busca ou filtro e volta à primeira página.
  void _filtrar(FiltroConvenios filtro) => setState(() {
    _filtro = filtro;
    _pagina = 1;
  });

  void _limparFiltros() {
    _busca.clear();
    _filtrar(const FiltroConvenios());
  }

  void _irPara(int pagina) {
    setState(() => _pagina = pagina);
    if (_rolagem.hasClients) _rolagem.jumpTo(0);
  }

  void _novo() => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => ConvenioForm(repo: widget.repo)),
  );

  Future<void> _exportar(
    List<Convenio> lista,
    Map<String?, Concedente> concedentes,
  ) async {
    final hoje = widget.agora();
    final csv = conveniosCsv(lista, {
      for (final e in concedentes.entries)
        if (e.key != null) e.key!: e.value,
    }, hoje);
    try {
      await widget.salvarArquivo!(nomeArquivoExportacao(hoje), bytesCsv(csv));
      if (mounted) {
        avisar(
          context,
          lista.length == 1
              ? '1 convênio exportado.'
              : '${lista.length} convênios exportados.',
        );
      }
    } on Exception {
      if (mounted) avisar(context, 'Não foi possível exportar.');
    }
  }

  void _abrir(Convenio c) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          ConvenioDetalhe(repo: widget.repo, id: c.id!, agora: widget.agora),
    ),
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, restricoes) {
      final largo = restricoes.maxWidth >= larguraLarga;
      final margem = math.max(
        largo ? 32.0 : 16.0,
        (restricoes.maxWidth - 1200) / 2,
      );
      return Scaffold(
        floatingActionButton: largo
            ? null
            : FloatingActionButton.extended(
                // As seções ficam montadas: cada botão precisa de tag própria.
                heroTag: 'novo-convenio',
                onPressed: _novo,
                icon: const Icon(Icons.add),
                label: const Text('Novo convênio'),
              ),
        body: StreamBuilder<List<Concedente>>(
          stream: _concedentes,
          builder: (context, snapK) => StreamBuilder<List<Convenio>>(
            stream: _convenios,
            builder: (context, snap) {
              if (snap.hasError) {
                return const Center(child: Text('Não foi possível carregar.'));
              }
              final todos = snap.data;
              // Sem as concedentes (erro), a lista segue com o nome copiado.
              if (todos == null || (snapK.data == null && !snapK.hasError)) {
                return const Center(child: CircularProgressIndicator());
              }
              final concedentes = {
                for (final k in snapK.data ?? const <Concedente>[]) k.id: k,
              };
              final nomes = {
                for (final c in todos)
                  c.id: nomesDaConcedente(c, concedentes[c.concedenteId]),
              };
              final hoje = widget.agora();
              final itens = [
                for (final c in todos)
                  ItemConvenio(c, concedentes[c.concedenteId], hoje),
              ];
              final contagem = _filtro.contar(itens, hoje);
              final lista = _filtro.aplicar(itens, hoje);

              final pagina = paginar(lista, _pagina);

              return CustomScrollView(
                controller: _rolagem,
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(margem, 28, margem, 0),
                    sliver: SliverList.list(
                      children: [
                        CabecalhoPagina(
                          titulo: 'Convênios',
                          subtitulo:
                              'Convênios de estágio da UFF com as concedentes.',
                          acoes: [
                            if (widget.salvarArquivo != null)
                              OutlinedButton.icon(
                                onPressed: () => _exportar(lista, concedentes),
                                icon: const Icon(Icons.download),
                                label: const Text('Exportar planilha'),
                              ),
                            if (largo)
                              FilledButton.icon(
                                onPressed: _novo,
                                icon: const Icon(Icons.add),
                                label: const Text('Novo convênio'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        _Filtros(
                          filtro: _filtro,
                          contagem: contagem,
                          resultado: lista.length,
                          total: todos.length,
                          busca: _busca,
                          aoFiltrar: _filtrar,
                          aoLimpar: _limparFiltros,
                        ),
                      ],
                    ),
                  ),
                  if (lista.isEmpty)
                    SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: margem),
                      sliver: const SliverToBoxAdapter(
                        child: Moldura(
                          ultimo: true,
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: Center(child: Text('Nenhum convênio.')),
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: margem),
                      sliver: SliverList.builder(
                        itemCount: pagina.itens.length,
                        itemBuilder: (context, i) {
                          final c = pagina.itens[i];
                          return Moldura(
                            ultimo: i == pagina.itens.length - 1,
                            child: _LinhaConvenio(
                              c: c,
                              nomes: nomes[c.id]!,
                              hoje: hoje,
                              largo: largo,
                              aoTocar: () => _abrir(c),
                            ),
                          );
                        },
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(margem, 12, margem, 96),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lista.length == 1
                                ? '1 convênio'
                                : '${lista.length} convênios',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Cores.textoFraco,
                            ),
                          ),
                          if (pagina.paginas > 1) ...[
                            const SizedBox(height: 12),
                            Center(
                              child: Paginacao(
                                pagina: pagina.pagina,
                                paginas: pagina.paginas,
                                aoMudar: _irPara,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      );
    },
  );
}

/// Busca e filtros, no topo do cartão da lista.
class _Filtros extends StatelessWidget {
  const _Filtros({
    required this.filtro,
    required this.contagem,
    required this.resultado,
    required this.total,
    required this.busca,
    required this.aoFiltrar,
    required this.aoLimpar,
  });

  final FiltroConvenios filtro;
  final ContagemFiltros contagem;

  /// Quantos convênios o filtro trouxe, de quantos há.
  final int resultado;
  final int total;
  final TextEditingController busca;
  final ValueChanged<FiltroConvenios> aoFiltrar;
  final VoidCallback aoLimpar;

  @override
  Widget build(BuildContext context) => PainelFiltros(
    children: [
      TextField(
        controller: busca,
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          hintText: 'Buscar por concedente, número ou processo SEI',
        ),
        onChanged: (v) => aoFiltrar(filtro.comBusca(v)),
      ),
      GrupoFiltro(
        nome: 'Situação',
        opcoes: [
          OpcaoUnica(
            texto: 'Todos',
            n: contagem.todasVigencias,
            selecionada: filtro.vigencia == null,
            aoEscolher: () => aoFiltrar(filtro.comVigencia(null)),
          ),
          for (final v in ordemVigencias)
            OpcaoUnica(
              texto: v.rotulo,
              n: contagem.vigencias[v]!,
              selecionada: filtro.vigencia == v,
              aoEscolher: () => aoFiltrar(filtro.comVigencia(v)),
            ),
        ],
      ),
      GrupoTipos(
        tipos: filtro.tipos,
        contagem: contagem.tipos,
        todos: contagem.todosTipos,
        aoMudar: (t) => aoFiltrar(filtro.comTipos(t)),
      ),
      _FraseVencimento(
        faixa: filtro.venceEm,
        maiorPrazo: contagem.maiorPrazo,
        aoMudar: (f) => aoFiltrar(filtro.comVenceEm(f)),
      ),
      LinhaResultado(
        ativo: filtro.ativo,
        resultado: resultado,
        total: total,
        aoLimpar: aoLimpar,
        // PD12: some só quando não há mais o que revisar.
        antes: contagem.haAvisos || filtro.comAvisos
            ? FilterChip(
                avatar: Icon(
                  Icons.warning_amber_rounded,
                  size: 18,
                  color: filtro.comAvisos ? Colors.white : Cores.alerta,
                ),
                label: rotuloContagem(
                  'Com aviso da importação',
                  contagem.comAvisos,
                ),
                selected: filtro.comAvisos,
                showCheckmark: false,
                labelStyle: estiloChip(filtro.comAvisos),
                onSelected: (v) => aoFiltrar(filtro.soComAvisos(v)),
              )
            : null,
      ),
    ],
  );
}

/// PD17: "Com vencimento entre __ e __ dias", com os campos como lacunas da
/// frase. Sem filtro, mostram 0 e o prazo do vigente mais distante de vencer:
/// entre esses dois valores cabe a lista inteira.
class _FraseVencimento extends StatefulWidget {
  const _FraseVencimento({
    required this.faixa,
    required this.maiorPrazo,
    required this.aoMudar,
  });

  final FaixaDias? faixa;
  final int maiorPrazo;
  final ValueChanged<FaixaDias?> aoMudar;

  @override
  State<_FraseVencimento> createState() => _FraseVencimentoState();
}

class _FraseVencimentoState extends State<_FraseVencimento> {
  late final _de = TextEditingController(text: '$_min');
  late final _ate = TextEditingController(text: '$_max');
  late final _focoDe = FocusNode()..addListener(_completar);
  late final _focoAte = FocusNode()..addListener(_completar);

  int get _min => widget.faixa?.min ?? 0;
  int get _max => widget.faixa?.max ?? widget.maiorPrazo;

  // Campo vazio vale o padrão; acima do maior prazo dá no mesmo que ele.
  int get _minDigitado => int.tryParse(_de.text) ?? 0;
  int get _maxDigitado =>
      math.min(int.tryParse(_ate.text) ?? widget.maiorPrazo, widget.maiorPrazo);

  @override
  void didUpdateWidget(_FraseVencimento antes) {
    super.didUpdateWidget(antes);
    // A faixa mudou por fora (limpar, outra situação, dados novos). Quando ela
    // veio do próprio campo, o valor já bate e o cursor não se mexe.
    if (!_focoDe.hasFocus || _minDigitado != _min) _escrever(_de, _min);
    if (!_focoAte.hasFocus || _maxDigitado != _max) _escrever(_ate, _max);
  }

  @override
  void dispose() {
    _focoDe.dispose();
    _focoAte.dispose();
    _de.dispose();
    _ate.dispose();
    super.dispose();
  }

  void _escrever(TextEditingController campo, int valor) {
    if (campo.text != '$valor') campo.text = '$valor';
  }

  /// Ao sair do campo, o que ficou vazio volta ao valor padrão.
  void _completar() {
    if (!_focoDe.hasFocus) _escrever(_de, _min);
    if (!_focoAte.hasFocus) _escrever(_ate, _max);
  }

  void _mudou() => widget.aoMudar(
    FaixaDias.de(
      _minDigitado,
      _maxDigitado == widget.maiorPrazo ? null : _maxDigitado,
    ),
  );

  WidgetSpan _lacuna(
    String nome,
    TextEditingController campo,
    FocusNode foco,
  ) => WidgetSpan(
    alignment: PlaceholderAlignment.baseline,
    baseline: TextBaseline.alphabetic,
    child: SizedBox(
      width: 56,
      child: Semantics(
        label: 'Vencimento, $nome, em dias',
        child: TextField(
          key: ValueKey('vencimento-$nome'),
          controller: campo,
          focusNode: foco,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(4),
          ],
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Cores.marinho,
          ),
          decoration: const InputDecoration(
            isDense: true,
            filled: false,
            contentPadding: EdgeInsets.symmetric(vertical: 4),
            border: UnderlineInputBorder(),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: Cores.textoFraco),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: Cores.azul, width: 2),
            ),
          ),
          onChanged: (_) => _mudou(),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              const TextSpan(text: 'Com vencimento entre '),
              _lacuna('de', _de, _focoDe),
              const TextSpan(text: ' e '),
              _lacuna('até', _ate, _focoAte),
              const TextSpan(text: ' dias'),
            ],
          ),
          style: const TextStyle(fontSize: 15, color: Cores.texto),
        ),
        if (_min > _max)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'O primeiro número de dias precisa ser menor ou igual ao segundo.',
              style: TextStyle(fontSize: 13, color: Cores.alertaTexto),
            ),
          ),
      ],
    ),
  );
}

class _LinhaConvenio extends StatelessWidget {
  const _LinhaConvenio({
    required this.c,
    required this.nomes,
    required this.hoje,
    required this.largo,
    required this.aoTocar,
  });

  final Convenio c;
  final ({String razaoSocial, String fantasia}) nomes;
  final DateTime hoje;
  final bool largo;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final vigencia = c.vigencia(hoje);
    final fim = c.fimVigencia;
    final prazo = prazoConvenio(c, hoje);
    final fracao = fracaoVigencia(c, hoje);
    // PD06: em que etapa está o processo, em todos os convênios.
    final emAndamento =
        vigencia == Vigencia.emTramitacao || vigencia == Vigencia.comPendencia;
    final etapa = c.etapaAtual;
    final identificacao = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NomeConcedente(
          razaoSocial: nomes.razaoSocial,
          fantasia: nomes.fantasia,
        ),
        const SizedBox(height: 2),
        Text(
          '${c.numero.isEmpty ? 'sem número' : c.numero}'
          '${fim == null ? '' : ' · até ${dataBr(fim)}'}',
          style: const TextStyle(fontSize: 14, color: Cores.texto),
        ),
        if (c.processoSei.isNotEmpty)
          Text(
            'SEI ${c.processoSei}',
            style: const TextStyle(
              fontSize: 13,
              color: Cores.textoFraco,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
      ],
    );
    final andamento = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (fracao != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: fracao,
              minHeight: 6,
              color: prazo?.urgente ?? false
                  ? Cores.alerta
                  : tomVigencia(vigencia),
              backgroundColor: Cores.trilho,
            ),
          ),
        if (prazo != null) ...[
          const SizedBox(height: 6),
          Text(
            prazo.texto,
            style: TextStyle(
              fontSize: 13,
              fontWeight: prazo.urgente ? FontWeight.w600 : FontWeight.w400,
              color: prazo.urgente ? Cores.alertaTexto : Cores.textoFraco,
            ),
          ),
        ],
        if (fracao != null || prazo != null) const SizedBox(height: 8),
        if (etapa != null) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.flag_outlined, size: 16, color: tomVigencia(vigencia)),
              const SizedBox(width: 6),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(
                        text: 'Etapa atual: ',
                        style: TextStyle(color: Cores.textoFraco),
                      ),
                      TextSpan(
                        text: etapa.rotulo,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Cores.marinho,
                        ),
                      ),
                    ],
                  ),
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
          if (c.etapaAtualData != null)
            Padding(
              padding: const EdgeInsets.only(left: 22, top: 2),
              child: Text(
                'desde ${dataBr(c.etapaAtualData!)}',
                style: const TextStyle(fontSize: 12, color: Cores.textoFraco),
              ),
            ),
        ] else if (emAndamento && c.observacoesInternas.isNotEmpty)
          // Convênio importado das planilhas: a etapa veio como texto.
          Text(
            c.observacoesInternas,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: Cores.textoFraco),
          )
        else
          const Text(
            'Nenhuma etapa registrada',
            style: TextStyle(fontSize: 13, color: Cores.textoFraco),
          ),
      ],
    );
    return InkWell(
      onTap: aoTocar,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Cores.trilho)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: largo
            ? Row(
                children: [
                  Expanded(flex: 5, child: identificacao),
                  const SizedBox(width: 24),
                  Expanded(flex: 3, child: andamento),
                  const SizedBox(width: 24),
                  SizedBox(
                    width: 120,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: SeloVigencia(vigencia),
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: identificacao),
                      const SizedBox(width: 12),
                      SeloVigencia(vigencia),
                    ],
                  ),
                  const SizedBox(height: 10),
                  andamento,
                ],
              ),
      ),
    );
  }
}
