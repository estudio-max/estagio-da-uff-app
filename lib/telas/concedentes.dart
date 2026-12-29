import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../dados/repositorio.dart';
import '../dominio/documentos.dart';
import '../dominio/exportacao.dart';
import '../dominio/filtro_concedentes.dart';
import '../dominio/modelos.dart';
import 'comum.dart';
import 'filtros.dart';
import 'tema.dart';

class ConcedentesPage extends StatefulWidget {
  const ConcedentesPage({
    required this.repo,
    DateTime Function()? agora,
    this.salvarArquivo,
    super.key,
  }) : agora = agora ?? DateTime.now;

  final Repositorio repo;
  final DateTime Function() agora;

  /// PD10: grava a planilha exportada; sem ele, o botão não aparece.
  final SalvarArquivo? salvarArquivo;

  @override
  State<ConcedentesPage> createState() => _ConcedentesPageState();
}

class _ConcedentesPageState extends State<ConcedentesPage> {
  var _filtro = const FiltroConcedentes();
  final _busca = TextEditingController();
  int _pagina = 1;
  final _rolagem = ScrollController();

  @override
  void dispose() {
    _busca.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  void _irPara(int pagina) {
    setState(() => _pagina = pagina);
    if (_rolagem.hasClients) _rolagem.jumpTo(0);
  }

  // Guardados para não reabrir os streams a cada letra da busca.
  late final _concedentes = widget.repo.concedentes();
  late final _convenios = widget.repo.convenios();

  void _nova() => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => ConcedenteForm(repo: widget.repo)),
  );

  /// Muda busca ou filtro e volta à primeira página.
  void _filtrar(FiltroConcedentes filtro) => setState(() {
    _filtro = filtro;
    _pagina = 1;
  });

  void _limparFiltros() {
    _busca.clear();
    _filtrar(const FiltroConcedentes());
  }

  /// PD10: exporta para planilha as concedentes que estão na tela.
  Future<void> _exportar(List<Concedente> lista) async {
    final hoje = widget.agora();
    try {
      await widget.salvarArquivo!(
        nomeArquivoConcedentes(hoje),
        bytesCsv(concedentesCsv(lista)),
      );
      if (mounted) {
        avisar(
          context,
          lista.length == 1
              ? '1 concedente exportada.'
              : '${lista.length} concedentes exportadas.',
        );
      }
    } on Exception {
      if (mounted) avisar(context, 'Não foi possível exportar.');
    }
  }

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
                heroTag: 'nova-concedente',
                onPressed: _nova,
                icon: const Icon(Icons.add),
                label: const Text('Nova concedente'),
              ),
        body: StreamBuilder<List<Concedente>>(
          stream: _concedentes,
          builder: (context, snap) => StreamBuilder<List<Convenio>>(
            stream: _convenios,
            builder: (context, snapC) {
              if (snap.hasError) {
                return const Center(child: Text('Não foi possível carregar.'));
              }
              final todas = snap.data;
              if (todas == null) {
                return const Center(child: CircularProgressIndicator());
              }
              return _conteudo(todas, snapC.data, largo, margem);
            },
          ),
        ),
      );
    },
  );

  Widget _conteudo(
    List<Concedente> todas,
    List<Convenio>? convenios,
    bool largo,
    double margem,
  ) {
    final hoje = widget.agora();
    final porConcedente = <String?, List<Convenio>>{};
    for (final c in convenios ?? const <Convenio>[]) {
      (porConcedente[c.concedenteId] ??= []).add(c);
    }
    final itens = [
      for (final k in todas)
        ItemConcedente(k, porConcedente[k.id] ?? const [], hoje),
    ];
    final lista = _filtro.aplicar(itens);
    final pagina = paginar(lista, _pagina);
    return CustomScrollView(
      controller: _rolagem,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(margem, 28, margem, 0),
          sliver: SliverList.list(
            children: [
              CabecalhoPagina(
                titulo: 'Concedentes',
                subtitulo:
                    'Empresas, órgãos e profissionais que oferecem estágio.',
                acoes: [
                  if (widget.salvarArquivo != null)
                    OutlinedButton.icon(
                      onPressed: () => _exportar(lista),
                      icon: const Icon(Icons.download),
                      label: const Text('Exportar planilha'),
                    ),
                  if (largo)
                    FilledButton.icon(
                      onPressed: _nova,
                      icon: const Icon(Icons.add),
                      label: const Text('Nova concedente'),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              _Filtros(
                filtro: _filtro,
                contagem: _filtro.contar(itens),
                nomesCidades: {
                  for (final i in itens) i.cidade: i.concedente.cidade.trim(),
                },
                comConvenios: convenios != null,
                resultado: lista.length,
                total: todas.length,
                busca: _busca,
                aoFiltrar: _filtrar,
                aoLimpar: _limparFiltros,
              ),
            ],
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: margem),
          sliver: lista.isEmpty
              ? const SliverToBoxAdapter(
                  child: Moldura(
                    ultimo: true,
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: Text('Nenhuma concedente.')),
                    ),
                  ),
                )
              : SliverList.builder(
                  itemCount: pagina.itens.length,
                  itemBuilder: (context, i) => Moldura(
                    ultimo: i == pagina.itens.length - 1,
                    child: _linha(pagina.itens[i]),
                  ),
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
                      ? '1 concedente'
                      : '${lista.length} concedentes',
                  style: const TextStyle(fontSize: 13, color: Cores.textoFraco),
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
  }

  Widget _linha(Concedente c) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
    title: NomeConcedente(
      razaoSocial: c.razaoSocial,
      fantasia: c.fantasiaDistinta,
      estilo: const TextStyle(
        fontWeight: FontWeight.w600,
        color: Cores.marinho,
      ),
      estiloFantasia: const TextStyle(color: Cores.texto),
    ),
    subtitle: Text(
      '${c.documentoFormatado.isEmpty ? 'sem documento' : c.documentoFormatado}'
      ' · ${c.tipo.rotulo} · ${c.cidade}/${c.uf}',
      style: const TextStyle(color: Cores.textoFraco),
    ),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ConcedenteForm(repo: widget.repo, concedente: c),
      ),
    ),
  );
}

/// Busca e filtros, no topo do cartão da lista (PD17).
class _Filtros extends StatelessWidget {
  const _Filtros({
    required this.filtro,
    required this.contagem,
    required this.nomesCidades,
    required this.comConvenios,
    required this.resultado,
    required this.total,
    required this.busca,
    required this.aoFiltrar,
    required this.aoLimpar,
  });

  final FiltroConcedentes filtro;
  final ContagemConcedentes contagem;

  /// Da cidade sem acento nem caixa para o nome como foi cadastrado.
  final Map<String, String> nomesCidades;

  /// Sem os convênios (carregando ou erro), não há como filtrar por eles.
  final bool comConvenios;
  final int resultado;
  final int total;
  final TextEditingController busca;
  final ValueChanged<FiltroConcedentes> aoFiltrar;
  final VoidCallback aoLimpar;

  /// Lista para escolher, onde se pode digitar para achar a opção.
  Widget _escolha({
    required String nome,
    required String todas,
    required String? valor,
    required Map<String, int> opcoes,
    required String Function(String) rotulo,
    required ValueChanged<String?> aoMudar,
  }) {
    // A escolhida fica na lista mesmo que os outros filtros a zerem.
    final chaves = {...opcoes.keys, ?valor}.toList()..sort();
    return DropdownMenu<String>(
      // Refaz o campo quando a escolha muda por fora (limpar, trocar a UF).
      key: ValueKey('$nome-$valor'),
      label: Text(nome),
      width: nome == 'UF' ? 140 : 280,
      menuHeight: 320,
      enableFilter: true,
      requestFocusOnTap: true,
      initialSelection: valor,
      filterCallback: (entradas, texto) {
        final t = paraBusca(texto);
        return [
          for (final e in entradas)
            if (e.value.isEmpty || paraBusca(e.label).contains(t)) e,
        ];
      },
      onSelected: (v) => aoMudar(v == null || v.isEmpty ? null : v),
      dropdownMenuEntries: [
        // Sem escolha, o campo fica vazio, pronto para digitar.
        if (valor != null) DropdownMenuEntry(value: '', label: todas),
        for (final k in chaves)
          DropdownMenuEntry(
            value: k,
            label: '${rotulo(k)} · ${opcoes[k] ?? 0}',
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => PainelFiltros(
    children: [
      TextField(
        controller: busca,
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          hintText: 'Buscar por nome, CPF ou CNPJ',
        ),
        onChanged: (v) => aoFiltrar(filtro.comBusca(v)),
      ),
      GrupoTipos(
        tipos: filtro.tipos,
        contagem: contagem.tipos,
        todos: contagem.todosTipos,
        aoMudar: (t) => aoFiltrar(filtro.comTipos(t)),
      ),
      if (comConvenios)
        GrupoFiltro(
          nome: 'Convênio',
          opcoes: [
            OpcaoUnica(
              texto: 'Todas',
              n: contagem.todasVigencias,
              selecionada: filtro.vigencia == null && !filtro.semConvenio,
              aoEscolher: () => aoFiltrar(filtro.comVigencia(null)),
            ),
            for (final v in ordemVigencias)
              OpcaoUnica(
                texto: v.rotulo,
                n: contagem.vigencias[v]!,
                selecionada: filtro.vigencia == v,
                aoEscolher: () => aoFiltrar(filtro.comVigencia(v)),
              ),
            OpcaoUnica(
              texto: 'Sem convênio',
              n: contagem.semConvenio,
              selecionada: filtro.semConvenio,
              aoEscolher: () => aoFiltrar(filtro.soSemConvenio()),
            ),
          ],
        ),
      GrupoFiltro(
        nome: 'Local',
        opcoes: [
          _escolha(
            nome: 'UF',
            todas: 'Todas',
            valor: filtro.uf,
            opcoes: contagem.ufs,
            rotulo: (uf) => uf,
            aoMudar: (v) => aoFiltrar(filtro.comUf(v)),
          ),
          _escolha(
            nome: 'Cidade',
            todas: 'Todas',
            valor: filtro.cidade,
            opcoes: contagem.cidades,
            rotulo: (c) => nomesCidades[c] ?? c,
            aoMudar: (v) => aoFiltrar(filtro.comCidade(v)),
          ),
        ],
      ),
      LinhaResultado(
        ativo: filtro.ativo,
        resultado: resultado,
        total: total,
        aoLimpar: aoLimpar,
      ),
    ],
  );
}

class ConcedenteForm extends StatefulWidget {
  const ConcedenteForm({required this.repo, this.concedente, super.key});

  final Repositorio repo;
  final Concedente? concedente;

  @override
  State<ConcedenteForm> createState() => _ConcedenteFormState();
}

class _ConcedenteFormState extends State<ConcedenteForm> {
  late final _documento = TextEditingController(
    text: widget.concedente?.documentoFormatado ?? '',
  );
  late final _razao = TextEditingController(
    text: widget.concedente?.razaoSocial ?? '',
  );
  late final _fantasia = TextEditingController(
    text: widget.concedente?.nomeFantasia ?? '',
  );
  late final _cidade = TextEditingController(
    text: widget.concedente?.cidade ?? '',
  );
  late final _ramo = TextEditingController(
    text: widget.concedente?.ramoAtividade ?? '',
  );
  late final _email = TextEditingController(
    text: widget.concedente?.email ?? '',
  );
  late TipoConcedente _tipo = widget.concedente?.tipo ?? TipoConcedente.privada;
  late String _uf = widget.concedente?.uf ?? 'RJ';
  Map<String, String> _erros = {};
  bool _salvando = false;

  @override
  void dispose() {
    for (final c in [_documento, _razao, _fantasia, _cidade, _ramo, _email]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _salvar() async {
    final c = Concedente(
      id: widget.concedente?.id,
      documento: normalizar(_documento.text),
      razaoSocial: _razao.text.trim(),
      nomeFantasia: _fantasia.text.trim(),
      tipo: _tipo,
      uf: _uf,
      cidade: _cidade.text.trim(),
      ramoAtividade: _ramo.text.trim(),
      email: _email.text.trim(),
    );
    final erros = c.validar();
    if (erros.isNotEmpty) {
      setState(() => _erros = erros);
      return;
    }
    setState(() {
      _salvando = true;
      _erros = {};
    });
    try {
      await widget.repo.salvarConcedente(c);
      if (!mounted) return;
      Navigator.of(context).pop();
      avisar(context, 'Concedente salva.');
    } on ErroNegocio catch (e) {
      if (mounted) setState(() => _erros = e.campos);
    } on Exception {
      if (mounted) avisar(context, 'Não foi possível salvar. Tente de novo.');
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.concedente == null ? 'Nova concedente' : 'Editar concedente',
      ),
    ),
    body: Centralizado(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _documento,
            decoration: InputDecoration(
              labelText: 'CPF ou CNPJ',
              helperText: 'Com ou sem pontuação. Profissional liberal usa CPF.',
              errorText: _erros['documento'],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _razao,
            decoration: InputDecoration(
              labelText: 'Razão social / nome',
              errorText: _erros['razao_social'],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _fantasia,
            decoration: const InputDecoration(labelText: 'Nome fantasia'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<TipoConcedente>(
            initialValue: _tipo,
            decoration: const InputDecoration(labelText: 'Tipo'),
            isExpanded: true,
            items: [
              for (final t in TipoConcedente.values)
                DropdownMenuItem(value: t, child: Text(t.rotulo)),
            ],
            onChanged: (v) => setState(() => _tipo = v ?? _tipo),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 110,
                child: DropdownButtonFormField<String>(
                  initialValue: _uf,
                  decoration: InputDecoration(
                    labelText: 'UF',
                    errorText: _erros['uf'],
                  ),
                  items: [
                    for (final u in ufs)
                      DropdownMenuItem(value: u, child: Text(u)),
                  ],
                  onChanged: (v) => setState(() => _uf = v ?? _uf),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _cidade,
                  decoration: InputDecoration(
                    labelText: 'Cidade',
                    errorText: _erros['cidade'],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ramo,
            decoration: const InputDecoration(labelText: 'Ramo de atividade'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'E-mail'),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _salvando ? null : _salvar,
            child: const Text('Salvar'),
          ),
        ],
      ),
    ),
  );
}
