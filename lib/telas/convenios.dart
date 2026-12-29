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

/// O prazo do quadro "Vencem em 30 dias".
final _prazoCurto = FaixaDias.ate(faixasVencimento.first);

class _ConveniosPageState extends State<ConveniosPage> {
  var _filtro = const FiltroConvenios();
  final _busca = TextEditingController();
  final _de = TextEditingController();
  final _ate = TextEditingController();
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
    _de.dispose();
    _ate.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  /// Muda busca ou filtro e volta à primeira página.
  void _filtrar(FiltroConvenios filtro) {
    setState(() {
      _filtro = filtro;
      _pagina = 1;
    });
    // Atalho ou quadro mudou a faixa: os campos acompanham. Quando ela veio
    // dos próprios campos, o texto já bate e o cursor não se mexe.
    final faixa = filtro.venceEm;
    final min = faixa?.min ?? 0;
    if ((int.tryParse(_de.text) ?? 0) != min) {
      _de.text = min == 0 ? '' : '$min';
    }
    if (int.tryParse(_ate.text) != faixa?.max) {
      _ate.text = '${faixa?.max ?? ''}';
    }
  }

  void _filtrarFaixa() => _filtrar(
    _filtro.comVenceEm(
      FaixaDias.de(int.tryParse(_de.text), int.tryParse(_ate.text)),
    ),
  );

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
              final vencendo = contagem.resumoVencendo;
              final lista = _filtro.aplicar(itens, hoje);

              final pagina = paginar(lista, _pagina);

              Widget resumo(
                String rotulo,
                int valor,
                Color cor, {
                required bool selecionado,
                required VoidCallback aoTocar,
                bool alerta = false,
              }) => _CartaoResumo(
                rotulo: rotulo,
                valor: valor,
                cor: cor,
                selecionado: selecionado,
                alerta: alerta,
                aoTocar: aoTocar,
              );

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
                        _Grade(
                          children: [
                            resumo(
                              'Vigentes',
                              contagem.resumo[Vigencia.vigente]!,
                              corVigencia(Vigencia.vigente),
                              selecionado:
                                  _filtro.vigencia == Vigencia.vigente &&
                                  _filtro.venceEm == null,
                              aoTocar: () => _filtrar(
                                _filtro.comPrazo(Vigencia.vigente, null),
                              ),
                            ),
                            resumo(
                              'Vencem em ${faixasVencimento.first} dias',
                              vencendo,
                              Cores.alertaTexto,
                              alerta: vencendo > 0,
                              selecionado:
                                  _filtro.venceEm == _prazoCurto &&
                                  _filtro.vigencia == null,
                              aoTocar: () =>
                                  _filtrar(_filtro.comPrazo(null, _prazoCurto)),
                            ),
                            resumo(
                              'Em tramitação',
                              contagem.resumo[Vigencia.emTramitacao]!,
                              corVigencia(Vigencia.emTramitacao),
                              selecionado:
                                  _filtro.vigencia == Vigencia.emTramitacao,
                              aoTocar: () => _filtrar(
                                _filtro.comPrazo(Vigencia.emTramitacao, null),
                              ),
                            ),
                            resumo(
                              'Vencidos',
                              contagem.resumo[Vigencia.vencido]!,
                              corVigencia(Vigencia.vencido),
                              selecionado: _filtro.vigencia == Vigencia.vencido,
                              aoTocar: () => _filtrar(
                                _filtro.comPrazo(Vigencia.vencido, null),
                              ),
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
                          de: _de,
                          ate: _ate,
                          aoMudarFaixa: _filtrarFaixa,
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
                        child: _Moldura(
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
                          return _Moldura(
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

/// Bordas laterais (e a de baixo, no último) do cartão que abraça a lista.
class _Moldura extends StatelessWidget {
  const _Moldura({required this.child, required this.ultimo});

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
    child: child,
  );
}

class _CartaoResumo extends StatelessWidget {
  const _CartaoResumo({
    required this.rotulo,
    required this.valor,
    required this.cor,
    required this.selecionado,
    required this.aoTocar,
    this.alerta = false,
  });

  final String rotulo;
  final int valor;
  final Color cor;
  final bool selecionado;
  final bool alerta;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final borda = selecionado
        ? Cores.azul
        : alerta
        ? Cores.alerta
        : Cores.borda;
    return Semantics(
      button: true,
      selected: selecionado,
      child: Material(
        color: alerta ? Cores.alertaFundo : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: borda, width: selecionado || alerta ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: aoTocar,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    if (alerta) ...[
                      const Icon(
                        Icons.schedule,
                        size: 16,
                        color: Cores.alertaTexto,
                      ),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        rotulo,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: alerta
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: alerta ? Cores.alertaTexto : Cores.textoFraco,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '$valor',
                  style: TextStyle(
                    fontFamily: fonteTitulos,
                    fontWeight: FontWeight.w700,
                    fontSize: 34,
                    color: cor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Busca e filtros, no topo do cartão da lista.
class _Filtros extends StatelessWidget {
  const _Filtros({
    required this.filtro,
    required this.contagem,
    required this.resultado,
    required this.total,
    required this.busca,
    required this.de,
    required this.ate,
    required this.aoMudarFaixa,
    required this.aoFiltrar,
    required this.aoLimpar,
  });

  final FiltroConvenios filtro;
  final ContagemFiltros contagem;

  /// Quantos convênios o filtro trouxe, de quantos há.
  final int resultado;
  final int total;
  final TextEditingController busca;

  /// PD17: as pontas da faixa de dias de "Vence em".
  final TextEditingController de;
  final TextEditingController ate;
  final VoidCallback aoMudarFaixa;
  final ValueChanged<FiltroConvenios> aoFiltrar;
  final VoidCallback aoLimpar;

  /// Do mais comum ao menos comum no dia a dia da Divisão.
  static const _ordemFiltros = [
    Vigencia.vigente,
    Vigencia.aIniciar,
    Vigencia.emTramitacao,
    Vigencia.comPendencia,
    Vigencia.vencido,
    Vigencia.cancelado,
  ];

  // O tema do chip não pinta o texto do selecionado no Material 3: vai aqui.
  static TextStyle _estiloChip(bool selecionado) => TextStyle(
    fontWeight: FontWeight.w500,
    fontSize: 14,
    color: selecionado ? Colors.white : Cores.texto,
  );

  static const _estiloFaixa = TextStyle(fontSize: 14, color: Cores.texto);

  static Widget _rotulo(String texto, int n) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(child: Text(texto, overflow: TextOverflow.ellipsis)),
      Text(' · $n'),
    ],
  );

  /// Um grupo de opções, com o nome ao lado (tela larga) ou em cima (celular).
  static Widget _grupo(String nome, List<Widget> opcoes) => Padding(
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

  Widget _dias(String nome, TextEditingController campo) => SizedBox(
    width: 76,
    child: Semantics(
      label: 'Vence em, $nome, em dias',
      child: TextField(
        key: ValueKey('vence-em-$nome'),
        controller: campo,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(4),
        ],
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 14),
        decoration: const InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        ),
        onChanged: (_) => aoMudarFaixa(),
      ),
    ),
  );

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
      children: [
        TextField(
          controller: busca,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Buscar por concedente, número ou processo SEI',
          ),
          onChanged: (v) => aoFiltrar(filtro.comBusca(v)),
        ),
        _grupo('Situação', [
          ChoiceChip(
            label: _rotulo('Todos', contagem.todasVigencias),
            selected: filtro.vigencia == null,
            showCheckmark: false,
            labelStyle: _estiloChip(filtro.vigencia == null),
            onSelected: (_) => aoFiltrar(filtro.comVigencia(null)),
          ),
          for (final v in _ordemFiltros)
            ChoiceChip(
              label: _rotulo(v.rotulo, contagem.vigencias[v]!),
              selected: filtro.vigencia == v,
              showCheckmark: false,
              labelStyle: _estiloChip(filtro.vigencia == v),
              onSelected: (_) => aoFiltrar(filtro.comVigencia(v)),
            ),
        ]),
        // PD17: aceita mais de um tipo ao mesmo tempo.
        _grupo('Tipo', [
          ChoiceChip(
            label: _rotulo('Todos os tipos', contagem.todosTipos),
            selected: filtro.tipos.isEmpty,
            showCheckmark: false,
            labelStyle: _estiloChip(filtro.tipos.isEmpty),
            onSelected: (_) => aoFiltrar(filtro.comTipos(const {})),
          ),
          for (final t in TipoConcedente.values)
            FilterChip(
              label: _rotulo(t.rotulo, contagem.tipos[t]!),
              selected: filtro.tipos.contains(t),
              labelStyle: _estiloChip(filtro.tipos.contains(t)),
              onSelected: (_) => aoFiltrar(filtro.alternarTipo(t)),
            ),
        ]),
        _grupo('Vence em', [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('de', style: _estiloFaixa),
              const SizedBox(width: 8),
              _dias('de', de),
              const SizedBox(width: 8),
              const Text('a', style: _estiloFaixa),
              const SizedBox(width: 8),
              _dias('até', ate),
              const SizedBox(width: 8),
              const Text('dias', style: _estiloFaixa),
              const SizedBox(width: 8),
            ],
          ),
          for (final dias in faixasVencimento)
            FilterChip(
              label: _rotulo('até $dias dias', contagem.venceEm[dias]!),
              selected: filtro.venceEm == FaixaDias.ate(dias),
              labelStyle: _estiloChip(filtro.venceEm == FaixaDias.ate(dias)),
              onSelected: (marcado) => aoFiltrar(
                filtro.comVenceEm(marcado ? FaixaDias.ate(dias) : null),
              ),
            ),
        ]),
        if (filtro.venceEm?.invertida ?? false)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'O primeiro número de dias precisa ser menor ou igual ao segundo.',
              style: TextStyle(fontSize: 13, color: Cores.alertaTexto),
            ),
          ),
        if (contagem.haAvisos || filtro.ativo)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // PD12: some só quando não há mais o que revisar.
                if (contagem.haAvisos || filtro.comAvisos)
                  FilterChip(
                    avatar: Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: filtro.comAvisos ? Colors.white : Cores.alerta,
                    ),
                    label: _rotulo(
                      'Com aviso da importação',
                      contagem.comAvisos,
                    ),
                    selected: filtro.comAvisos,
                    showCheckmark: false,
                    labelStyle: _estiloChip(filtro.comAvisos),
                    onSelected: (v) => aoFiltrar(filtro.soComAvisos(v)),
                  ),
                if (filtro.ativo) ...[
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

/// Grade que mede a largura e põe de 1 a 4 cartões por linha, de altura livre.
class _Grade extends StatelessWidget {
  const _Grade({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, r) {
      const espaco = 16.0;
      final colunas = ((r.maxWidth + espaco) / (200 + espaco)).floor().clamp(
        1,
        4,
      );
      final largura = (r.maxWidth - espaco * (colunas - 1)) / colunas;
      return Wrap(
        spacing: espaco,
        runSpacing: espaco,
        children: [
          for (final c in children) SizedBox(width: largura, child: c),
        ],
      );
    },
  );
}
