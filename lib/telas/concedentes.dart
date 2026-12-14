import 'package:material_ui/material_ui.dart';

import '../dados/repositorio.dart';
import '../dominio/documentos.dart';
import '../dominio/exportacao.dart';
import '../dominio/modelos.dart';
import 'comum.dart';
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
  String _busca = '';
  int _pagina = 1;
  final _rolagem = ScrollController();

  @override
  void dispose() {
    _rolagem.dispose();
    super.dispose();
  }

  void _irPara(int pagina) {
    setState(() => _pagina = pagina);
    if (_rolagem.hasClients) _rolagem.jumpTo(0);
  }

  // Guardado para não reabrir o stream a cada letra da busca.
  late final _concedentes = widget.repo.concedentes();

  void _nova() => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => ConcedenteForm(repo: widget.repo)),
  );

  /// As concedentes que combinam com a busca.
  List<Concedente> _filtrar(List<Concedente> todas) {
    final termo = _busca.trim().toLowerCase();
    final doc = normalizar(_busca).toLowerCase();
    return todas.where((c) {
      if (termo.isEmpty) return true;
      return c.razaoSocial.toLowerCase().contains(termo) ||
          c.nomeFantasia.toLowerCase().contains(termo) ||
          (doc.isNotEmpty && (c.documento ?? '').toLowerCase().contains(doc));
    }).toList();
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
      final margem = largo ? 32.0 : 16.0;
      return Scaffold(
        floatingActionButton: largo
            ? null
            : FloatingActionButton.extended(
                heroTag: 'nova-concedente',
                onPressed: _nova,
                icon: const Icon(Icons.add),
                label: const Text('Nova concedente'),
              ),
        body: Centralizado(
          larguraMaxima: 1200 + 2 * margem,
          child: Padding(
            padding: EdgeInsets.fromLTRB(margem, 28, margem, 0),
            child: StreamBuilder<List<Concedente>>(
              stream: _concedentes,
              builder: (context, snap) {
                final todas = snap.data;
                final lista = todas == null ? null : _filtrar(todas);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CabecalhoPagina(
                      titulo: 'Concedentes',
                      subtitulo: 'Empresas, órgãos e profissionais que oferecem estágio.',
                      acoes: [
                        if (widget.salvarArquivo != null)
                          OutlinedButton.icon(
                            onPressed: lista == null
                                ? null
                                : () => _exportar(lista),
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
                    Expanded(
                      child: Card(
                        clipBehavior: Clip.antiAlias,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(16),
                          ),
                          side: BorderSide(color: Cores.borda),
                        ),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: TextField(
                                decoration: const InputDecoration(
                                  prefixIcon: Icon(Icons.search),
                                  hintText: 'Buscar por nome, CPF ou CNPJ',
                                ),
                                onChanged: (v) => setState(() {
                                  _busca = v;
                                  _pagina = 1;
                                }),
                              ),
                            ),
                            const Divider(height: 1),
                            Expanded(child: _lista(snap.hasError, lista)),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
    },
  );

  Widget _lista(bool erro, List<Concedente>? lista) {
    if (erro) {
      return const Center(child: Text('Não foi possível carregar.'));
    }
    if (lista == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (lista.isEmpty) {
      return const Center(child: Text('Nenhuma concedente.'));
    }
    final pagina = paginar(lista, _pagina);
    return ListView.separated(
      controller: _rolagem,
      padding: const EdgeInsets.only(bottom: 88),
      // Com mais de uma página, o último item é a navegação entre elas.
      itemCount: pagina.itens.length + (pagina.paginas > 1 ? 1 : 0),
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        if (i == pagina.itens.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Paginacao(
              pagina: pagina.pagina,
              paginas: pagina.paginas,
              aoMudar: _irPara,
            ),
          );
        }
        final c = pagina.itens[i];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 4,
          ),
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
      },
    );
  }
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
