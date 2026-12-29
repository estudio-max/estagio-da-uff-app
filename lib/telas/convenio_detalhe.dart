import 'package:material_ui/material_ui.dart';

import '../dados/repositorio.dart';
import '../dominio/modelos.dart';
import 'comum.dart';
import 'concedentes.dart';
import 'convenio_form.dart';
import 'tema.dart';

class ConvenioDetalhe extends StatelessWidget {
  const ConvenioDetalhe({
    required this.repo,
    required this.id,
    required this.agora,
    super.key,
  });

  final Repositorio repo;
  final String id;
  final DateTime Function() agora;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Concedente>>(
    stream: repo.concedentes(),
    builder: (context, snapK) => StreamBuilder<Convenio?>(
      stream: repo.convenio(id),
      builder: (context, snap) {
        final c = snap.data;
        final k = snapK.data?.where((k) => k.id == c?.concedenteId).firstOrNull;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Convênio'),
            actions: [
              if (c != null)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: IconButton(
                    tooltip: 'Editar',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ConvenioForm(repo: repo, convenio: c),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          body: c == null
              ? const Center(child: CircularProgressIndicator())
              : LayoutBuilder(
                  builder: (context, restricoes) {
                    final hoje = agora();
                    final principal = [
                      if (c.avisosImportacao.isNotEmpty) ...[
                        _AvisosImportacao(repo: repo, c: c, concedente: k),
                        const SizedBox(height: 24),
                      ],
                      _Etapas(repo: repo, c: c, tipo: k?.tipo),
                      const SizedBox(height: 24),
                      _Dados(c: c),
                    ];
                    final lateral = [
                      _Alertas(repo: repo, convenioId: id),
                      const SizedBox(height: 24),
                      _Historico(repo: repo, convenioId: id),
                    ];
                    return Centralizado(
                      larguraMaxima: 1140,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 48),
                        children: [
                          _Resumo(
                            c: c,
                            nomes: nomesDaConcedente(c, k),
                            hoje: hoje,
                          ),
                          if (c.inicioVigencia != null ||
                              c.fimVigencia != null) ...[
                            const SizedBox(height: 24),
                            _Vigencia(c: c, hoje: hoje),
                          ],
                          const SizedBox(height: 24),
                          if (restricoes.maxWidth >= larguraLarga)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Column(children: principal),
                                ),
                                const SizedBox(width: 24),
                                Expanded(
                                  flex: 2,
                                  child: Column(children: lateral),
                                ),
                              ],
                            )
                          else ...[
                            ...principal,
                            const SizedBox(height: 24),
                            ...lateral,
                          ],
                        ],
                      ),
                    );
                  },
                ),
        );
      },
    ),
  );
}

class _Linha extends StatelessWidget {
  const _Linha(this.rotulo, this.valor);

  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) => valor.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 150,
                child: Text(
                  rotulo,
                  style: const TextStyle(fontSize: 14, color: Cores.textoFraco),
                ),
              ),
              Expanded(child: Text(valor)),
            ],
          ),
        );
}

/// Concedente (razão social e nome fantasia), número, vigência derivada
/// (RN02) e processo.
class _Resumo extends StatelessWidget {
  const _Resumo({required this.c, required this.nomes, required this.hoje});

  final Convenio c;
  final ({String razaoSocial, String fantasia}) nomes;
  final DateTime hoje;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NomeConcedente(
          razaoSocial: nomes.razaoSocial,
          fantasia: nomes.fantasia,
          estilo: tema.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
            color: Cores.marinho,
          ),
          estiloFantasia: tema.bodyLarge?.copyWith(color: Cores.texto),
          acao: nomes.razaoSocial.isEmpty
              ? null
              : BotaoCopiar(
                  texto: nomes.razaoSocial,
                  dica: 'Copiar razão social',
                  aviso: 'Razão social copiada.',
                ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              c.numero.isEmpty ? 'Sem número' : c.numero,
              style: tema.headlineSmall,
            ),
            SeloVigencia(c.vigencia(hoje)),
          ],
        ),
        if (c.processoSei.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  'Processo SEI ${c.processoSei}',
                  style: tema.bodyLarge?.copyWith(
                    color: Cores.textoFraco,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              BotaoCopiar(
                texto: c.processoSei,
                dica: 'Copiar número do processo SEI',
                aviso: 'Número do processo SEI copiado.',
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Linha do tempo da vigência: início, hoje e fim.
class _Vigencia extends StatelessWidget {
  const _Vigencia({required this.c, required this.hoje});

  final Convenio c;
  final DateTime hoje;

  @override
  Widget build(BuildContext context) {
    final ini = c.inicioVigencia;
    final fim = c.fimVigencia;
    final vigencia = c.vigencia(hoje);
    final fracao = fracaoVigencia(c, hoje);
    final prazo = prazoConvenio(c, hoje);
    final destaque = switch (vigencia) {
      Vigencia.vigente when fim != null =>
        prazo?.texto ?? 'Faltam ${tempoRestante(hoje, fim)}',
      _ => prazo?.texto,
    };
    Widget marco(String rotulo, String valor, CrossAxisAlignment alinhamento) =>
        Column(
          crossAxisAlignment: alinhamento,
          children: [
            Text(
              rotulo,
              style: const TextStyle(fontSize: 13, color: Cores.textoFraco),
            ),
            Text(
              valor,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        );
    return Secao(
      titulo: 'Vigência',
      acao: destaque == null
          ? null
          : Text(
              destaque,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: prazo?.urgente ?? false
                    ? Cores.alertaTexto
                    : corVigencia(vigencia),
              ),
            ),
      children: [
        if (fracao != null) ...[
          LayoutBuilder(
            builder: (context, r) => SizedBox(
              height: 22,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: LinearProgressIndicator(
                      value: fracao,
                      minHeight: 10,
                      color: prazo?.urgente ?? false
                          ? Cores.alerta
                          : tomVigencia(vigencia),
                      backgroundColor: Cores.trilho,
                    ),
                  ),
                  if (fracao > 0 && fracao < 1)
                    Positioned(
                      left: r.maxWidth * fracao - 1,
                      top: 0,
                      bottom: 0,
                      child: Container(width: 2, color: Cores.marinho),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            marco(
              'Início',
              ini == null ? '—' : dataBr(ini),
              CrossAxisAlignment.start,
            ),
            if (fracao != null && fracao > 0 && fracao < 1)
              marco('Hoje', dataBr(hoje), CrossAxisAlignment.center),
            marco(
              'Fim',
              fim == null ? '—' : dataBr(fim),
              CrossAxisAlignment.end,
            ),
          ],
        ),
      ],
    );
  }
}

class _Dados extends StatelessWidget {
  const _Dados({required this.c});

  final Convenio c;

  @override
  Widget build(BuildContext context) => Secao(
    titulo: 'Dados do convênio',
    children: [
      _Linha('Situação', c.situacao.rotulo),
      _Linha(
        'Etapa atual',
        [
          c.etapaAtual?.rotulo ?? '',
          if (c.etapaAtual != null && c.etapaAtualData != null)
            '(${dataBr(c.etapaAtualData!)})',
        ].join(' '),
      ),
      _Linha(
        'Concluído em',
        c.finalizadoEm == null ? '' : dataBr(c.finalizadoEm!),
      ),
      _Linha('Solicitante', c.solicitante),
      _Linha(
        'Aberto no SEI em',
        c.dataAberturaSei == null ? '' : dataBr(c.dataAberturaSei!),
      ),
      _Linha('E-mail de quem abriu no SEI', c.emailUsuarioExterno),
      _Linha('Outros e-mails', c.emailsAdicionais.join(', ')),
      _Linha('Cursos de preferência', c.cursos.join('\n')),
      _Linha('Processo na instituição pública', c.processoInstituicaoPublica),
      _Linha('Convênio na instituição pública', c.numeroInstituicaoPublica),
      _Linha('Minuta', c.minuta.rotulo),
      _Linha('Origem', c.origem.rotulo),
      _Linha('Resolução CEPEX', c.resolucaoCep),
      _Linha('Objeto', c.objeto),
      _Linha('Observações', c.observacoesInternas),
    ],
  );
}

class _Etapas extends StatelessWidget {
  const _Etapas({required this.repo, required this.c, required this.tipo});

  final Repositorio repo;
  final Convenio c;

  /// Tipo da concedente: define o percurso das etapas (D33).
  final TipoConcedente? tipo;

  Future<void> _nova(BuildContext context, List<Etapa> etapas) async {
    // Sugere a etapa seguinte à última registrada, no percurso da concedente
    // (PD05, D33).
    final lista = TipoEtapa.para(this.tipo);
    var tipo =
        etapas.lastOrNull?.tipo.seguinteEm(lista) ??
        (etapas.isEmpty ? lista.first : lista.last);
    DateTime? data = soData(DateTime.now());
    final form = GlobalKey<FormState>();
    var obs = '';
    final etapa = await showDialog<Etapa>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Registrar etapa'),
          content: SizedBox(
            width: 460,
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<TipoEtapa>(
                    initialValue: tipo,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Etapa'),
                    items: [
                      for (final t in lista)
                        DropdownMenuItem(
                          value: t,
                          child: Text(
                            t.rotulo,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) => setState(() => tipo = v ?? tipo),
                  ),
                  const SizedBox(height: 12),
                  CampoData(
                    rotulo: 'Data',
                    valor: data,
                    obrigatorio: true,
                    aoMudar: (d) => setState(() => data = d),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (v) => obs = v,
                    decoration: const InputDecoration(labelText: 'Observação'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final dia = data;
                if (!form.currentState!.validate() || dia == null) return;
                Navigator.pop(
                  context,
                  Etapa(tipo: tipo, data: dia, observacao: obs.trim()),
                );
              },
              child: const Text('Registrar'),
            ),
          ],
        ),
      ),
    );
    if (etapa == null || !context.mounted) return;
    try {
      await repo.adicionarEtapa(c.id!, etapa);
    } on Exception {
      if (context.mounted) {
        avisar(context, 'Não foi possível registrar a etapa.');
      }
    }
  }

  /// PD15: última etapa, registrada por engano; pede confirmação antes de apagar.
  Future<void> _excluir(BuildContext context, Etapa etapa) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir etapa?'),
        content: Text(
          'A etapa "${etapa.tipo.rotulo}", de ${dataBr(etapa.data)}, sai do '
          'andamento do processo. A exclusão fica registrada no histórico.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await repo.excluirEtapa(c.id!, etapa);
      if (context.mounted) avisar(context, 'Etapa excluída.');
    } on ErroNegocio catch (e) {
      if (context.mounted) avisar(context, e.toString());
    } on Exception {
      if (context.mounted) {
        avisar(context, 'Não foi possível excluir a etapa.');
      }
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Etapa>>(
    stream: repo.etapas(c.id!),
    builder: (context, snap) {
      final etapas = etapasEmOrdem(c, snap.data ?? const []);
      return Secao(
        titulo: 'Andamento do processo',
        acao: FilledButton.tonalIcon(
          onPressed: () => _nova(context, etapas),
          icon: const Icon(Icons.add),
          label: const Text('Registrar etapa'),
        ),
        children: [
          if (etapas.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('Nenhuma etapa registrada.'),
            )
          else
            for (var i = 0; i < etapas.length; i++)
              _PassoEtapa(
                etapas[i],
                ultimo: i == etapas.length - 1,
                aoExcluir: i == etapas.length - 1
                    ? () => _excluir(context, etapas[i])
                    : null,
              ),
        ],
      );
    },
  );
}

/// Um passo da linha do tempo das etapas: marca, traço até o próximo e texto.
class _PassoEtapa extends StatelessWidget {
  const _PassoEtapa(this.e, {required this.ultimo, required this.aoExcluir});

  final Etapa e;
  final bool ultimo;

  /// Nulo nas etapas que não são a última (PD15).
  final VoidCallback? aoExcluir;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 28,
          child: Column(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: Cores.azul,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, size: 16, color: Colors.white),
              ),
              if (!ultimo)
                Expanded(
                  child: Container(width: 2, color: const Color(0xFFB9CDEB)),
                ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: 4, bottom: ultimo ? 0 : 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        e.tipo.rotulo,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      dataBr(e.data),
                      style: const TextStyle(
                        fontSize: 14,
                        color: Cores.textoFraco,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                if (e.observacao.isNotEmpty)
                  Text(
                    e.observacao,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Cores.textoFraco,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 4),
        Align(
          alignment: Alignment.topCenter,
          // Sem lixeira, o espaço fica reservado para alinhar as datas.
          child: SizedBox.square(
            dimension: 28,
            child: aoExcluir == null
                ? null
                : IconButton(
                    tooltip: 'Excluir etapa',
                    padding: EdgeInsets.zero,
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: Cores.perigo,
                    ),
                    onPressed: aoExcluir,
                  ),
          ),
        ),
      ],
    ),
  );
}

class _Historico extends StatelessWidget {
  const _Historico({required this.repo, required this.convenioId});

  final Repositorio repo;
  final String convenioId;

  String _descricao(RegistroHistorico r) => switch (r.acao) {
    'criado' => 'criou o convênio',
    'etapa' => 'registrou a etapa ${TipoEtapa.de(r.campos.firstOrNull).rotulo}',
    'etapa_excluida' =>
      'excluiu a etapa ${TipoEtapa.de(r.campos.firstOrNull).rotulo}',
    'importado' => 'importou do estagio.uff.br (Drupal)',
    'reimportado' =>
      'atualizou pela importação do Drupal: '
          '${r.campos.map(_rotuloCampo).join(', ')}',
    'importado_planilha' => 'importou das planilhas da Divisão',
    'avisos_resolvidos' =>
      'marcou como resolvidos os avisos da importação: '
          '${r.campos.join('; ')}',
    'avisos_documento_resolvidos' =>
      'corrigiu o CPF/CNPJ da concedente, e o sistema marcou como '
          'resolvidos os avisos: ${r.campos.join('; ')}',
    'reimportado_planilha' =>
      'atualizou pela importação das planilhas: '
          '${r.campos.map(_rotuloCampo).join(', ')}',
    _ => 'alterou: ${r.campos.map(_rotuloCampo).join(', ')}',
  };

  String _rotuloCampo(String campo) =>
      const {
        'numero': 'número',
        'processo_sei': 'processo SEI',
        'resolucao_cep': 'Resolução CEPEX',
        'resolucao_cep_url': 'link da Resolução CEPEX',
        'data_abertura_sei': 'data de abertura no SEI',
        'email_usuario_externo': 'e-mail de quem abriu no SEI',
        'emails_adicionais': 'outros e-mails',
        'cursos': 'cursos de preferência',
        'solicitante': 'solicitante',
        'processo_instituicao_publica': 'processo na instituição pública',
        'numero_instituicao_publica': 'convênio na instituição pública',
        'objeto': 'objeto',
        'minuta': 'minuta',
        'origem': 'origem',
        'inicio_vigencia': 'início da vigência',
        'fim_vigencia': 'fim da vigência',
        'situacao': 'situação',
        'observacoes_internas': 'observações internas',
        'finalizado_em': 'data de conclusão',
        'concedente_id': 'concedente',
        'avisos_importacao': 'avisos da importação',
      }[campo] ??
      campo;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<RegistroHistorico>>(
    stream: repo.historico(convenioId),
    builder: (context, snap) {
      final itens = snap.data ?? const <RegistroHistorico>[];
      return Secao(
        titulo: 'Histórico de alterações',
        children: [
          if (itens.isEmpty)
            const Text('Sem registros.')
          else
            for (final r in itens)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${r.por} ${_descricao(r)}'),
                    Text(
                      '${dataBr(r.em)} ${r.em.hour.toString().padLeft(2, '0')}:'
                      '${r.em.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Cores.textoFraco,
                      ),
                    ),
                  ],
                ),
              ),
        ],
      );
    },
  );
}

/// RF05: avisos que a Function mandou à Divisão (só leitura).
/// PD12: o que a importação das planilhas não conseguiu gravar como estava,
/// para a Divisão corrigir no formulário e depois marcar como resolvido.
/// O CPF/CNPJ fica no cadastro da concedente, não no do convênio: quando um
/// aviso é sobre o documento, a seção abre o formulário da concedente.
class _AvisosImportacao extends StatelessWidget {
  const _AvisosImportacao({
    required this.repo,
    required this.c,
    required this.concedente,
  });

  final Repositorio repo;
  final Convenio c;
  final Concedente? concedente;

  Future<void> _resolver(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Marcar avisos como resolvidos?'),
        content: const Text(
          'Os avisos saem deste convênio e do filtro "Com aviso da '
          'importação". Uma nova importação não os traz de volta.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Marcar como resolvidos'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await repo.resolverAvisos(c.id!);
    } on Exception {
      if (context.mounted) {
        avisar(context, 'Não foi possível marcar os avisos como resolvidos.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = concedente;
    final editarConcedente =
        k != null && c.avisosImportacao.any(avisoSobreDocumento);
    return Secao(
      titulo: 'Avisos da importação',
      nota: editarConcedente
          ? 'Corrija o CPF ou CNPJ pelo botão Editar concedente: ao salvar, '
                'os avisos sobre o documento saem sozinhos. Corrija o resto '
                'pelo botão Editar do convênio e depois marque os avisos como '
                'resolvidos.'
          : 'Corrija o convênio pelo botão Editar e depois marque os avisos '
                'como resolvidos.',
      acao: FilledButton.tonalIcon(
        onPressed: () => _resolver(context),
        icon: const Icon(Icons.check),
        label: const Text('Marcar como resolvidos'),
      ),
      children: [
        for (final aviso in c.avisosImportacao)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  size: 20,
                  color: Cores.alerta,
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(aviso)),
              ],
            ),
          ),
        if (editarConcedente)
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ConcedenteForm(repo: repo, concedente: k),
                ),
              ),
              icon: const Icon(Icons.business_outlined),
              label: const Text('Editar concedente'),
            ),
          ),
      ],
    );
  }
}

class _Alertas extends StatelessWidget {
  const _Alertas({required this.repo, required this.convenioId});

  final Repositorio repo;
  final String convenioId;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<AlertaEnviado>>(
    stream: repo.alertas(convenioId),
    builder: (context, snap) {
      final itens = snap.data ?? const <AlertaEnviado>[];
      return Secao(
        titulo: 'Alertas de vencimento enviados',
        children: [
          if (itens.isEmpty)
            const Row(
              children: [
                Icon(
                  Icons.notifications_none,
                  size: 20,
                  color: Cores.textoFraco,
                ),
                SizedBox(width: 10),
                Expanded(child: Text('Nenhum alerta enviado.')),
              ],
            )
          else
            for (final a in itens)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.notifications_outlined,
                      size: 20,
                      color: Cores.textoFraco,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Aviso de ${a.antecedenciaDias} dias '
                            '(vencimento em ${dataBr(a.fimVigencia)})',
                          ),
                          if (a.enviadoEm != null)
                            Text(
                              'Enviado em ${dataBr(a.enviadoEm!)}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Cores.textoFraco,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        ],
      );
    },
  );
}
