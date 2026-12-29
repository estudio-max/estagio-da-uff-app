/// Modelos e regras de negócio da 1a (RF01, RF02). Porta de `convenios/models.py`.
library;

import 'documentos.dart';

const vigenciaMaximaAnos = 5; // RN07 (premissa D15)

const ufs = [
  'AC', 'AL', 'AM', 'AP', 'BA', 'CE', 'DF', 'ES', 'GO', 'MA', 'MG', 'MS', //
  'MT', 'PA', 'PB', 'PE', 'PI', 'PR', 'RJ', 'RN', 'RO', 'RR', 'RS', 'SC',
  'SE', 'SP', 'TO',
];

/// RN05: os 7 tipos da Divisão (D29, lista final de 07/12/2026).
enum TipoConcedente {
  privada('privada', 'Instituição Privada'),
  publica('publica', 'Instituição Pública'),
  ensino('ensino', 'Instituição de Ensino'),
  profissionalLiberal('profissional_liberal', 'Profissional Liberal'),
  integradora('integradora', 'Integradora'),
  mei('mei', 'MEI'),
  outros('outros', 'Outros');

  const TipoConcedente(this.valor, this.rotulo);
  final String valor;
  final String rotulo;

  /// Os tipos antigos (RN05 até 05/12/2026), convertidos na leitura (D29,
  /// respondida em 07/12/2026). ONG/OSCIP e valor desconhecido viram Outros.
  static const legados = {
    'empresa_privada': privada,
    'microempresa': privada,
    'orgao_publico': publica,
    'ensino_privada': ensino,
    'ensino_publica': ensino,
    'agente_integracao': integradora,
    'ong_oscip': outros,
  };

  static TipoConcedente de(String? valor) =>
      values.where((t) => t.valor == valor).firstOrNull ??
      legados[valor] ??
      TipoConcedente.outros;
}

enum Situacao {
  emTramitacao('em_tramitacao', 'Em tramitação'),
  comPendencia('com_pendencia', 'Com pendência'),
  // O valor guardado continua `finalizado`; a Divisão chama de "Concluído" (D31).
  finalizado('finalizado', 'Concluído'),
  cancelado('cancelado', 'Cancelado');

  const Situacao(this.valor, this.rotulo);
  final String valor;
  final String rotulo;

  static Situacao de(String? valor) => values.firstWhere(
    (s) => s.valor == valor,
    orElse: () => Situacao.emTramitacao,
  );
}

/// RN02: derivada de situação + datas; nunca armazenada.
enum Vigencia {
  emTramitacao('Em tramitação'),
  comPendencia('Com pendência'),
  cancelado('Cancelado'),
  aIniciar('A iniciar'),
  vigente('Vigente'),
  vencido('Vencido');

  const Vigencia(this.rotulo);
  final String rotulo;
}

enum Minuta {
  padraoUff('padrao_uff', 'Padrão UFF'),
  externa('externa', 'Externa (proposta pela concedente)');

  const Minuta(this.valor, this.rotulo);
  final String valor;
  final String rotulo;

  static Minuta de(String? valor) =>
      values.firstWhere((m) => m.valor == valor, orElse: () => padraoUff);
}

enum Origem {
  concedente('concedente', 'Concedente procurou a UFF'),
  uff('uff', 'UFF procurou a concedente');

  const Origem(this.valor, this.rotulo);
  final String valor;
  final String rotulo;

  static Origem de(String? valor) =>
      values.firstWhere((o) => o.valor == valor, orElse: () => concedente);
}

/// RF02: andamento interno do processo. As etapas de cada percurso, na ordem
/// enviada pela Divisão em 07/12/2026 (PD05, D33), estão em [privado] e
/// [publico]; as [legada]s vêm da lista anterior e só aparecem em convênios
/// antigos.
enum TipoEtapa {
  documentacaoRecebida('documentacao_recebida', 'Documentação recebida'),
  documentacaoIncluida('documentacao_incluida', 'Documentação incluída'),
  analise('analise', 'Análise da documentação'),
  documentacaoPendencia('documentacao_pendencia', 'Documentação com pendência'),
  verificarCadastroExterno(
    'verificar_cadastro_externo',
    'Verificar cadastro do usuário externo',
  ),
  termoPreparado('termo_preparado', 'Termo de convênio preparado'),
  disponivelConcedente(
    'disponivel_assinatura_concedente',
    'Disponibilizado para assinatura da concedente',
  ),
  assinaturaConcedente('assinatura_concedente', 'Assinado pela concedente'),
  disponivelProReitora(
    'disponivel_assinatura_pro_reitora',
    'Disponibilizado para assinatura da Pró-reitora',
  ),
  despachoElaborado('despacho_elaborado', 'Despacho elaborado'),
  despachoChefia(
    'despacho_assinado_chefia',
    'Despacho assinado pela chefia da DES',
  ),
  despachoProReitora(
    'despacho_assinado_pro_reitora',
    'Despacho assinado pela Pró-reitora',
  ),
  enviadoCepex('enviado_cepex', 'Enviado para o CEPEX'),
  extratoElaborado('extrato_elaborado', 'Elaborado Extrato de Publicação'),
  extratoChefia(
    'extrato_assinado_chefia',
    'Extrato de Publicação assinado pela chefia da DES',
  ),
  extratoEnviadoBs(
    'extrato_enviado_bs',
    'Extrato de Publicação enviado para o Boletim de Serviço',
  ),
  // Mesmo valor da etapa antiga "Assinado pelo pró-reitor".
  assinaturaProReitor('assinatura_pro_reitor', 'Assinado pela Pró-reitora'),
  ratificacao('ratificacao', 'Ratificação', legada: true),
  extratoBs(
    'extrato_bs',
    'Extrato publicado no Boletim de Serviço',
    legada: true,
  ),
  outra('outra', 'Outra', legada: true);

  const TipoEtapa(this.valor, this.rotulo, {this.legada = false});
  final String valor;
  final String rotulo;
  final bool legada;

  /// Etapas comuns aos dois percursos, depois da entrada da documentação.
  static const _comuns = [
    analise,
    documentacaoPendencia,
    verificarCadastroExterno,
    termoPreparado,
    disponivelConcedente,
    assinaturaConcedente,
    disponivelProReitora,
    assinaturaProReitor,
    despachoElaborado,
    despachoChefia,
    despachoProReitora,
    enviadoCepex,
    extratoElaborado,
    extratoChefia,
    extratoEnviadoBs,
  ];

  /// Percurso dos convênios privados (a concedente peticiona no SEI).
  static const privado = [documentacaoRecebida, ..._comuns];

  /// Percurso dos convênios com instituição pública: o mesmo, mas começa com a
  /// documentação incluída pela Divisão.
  static const publico = [documentacaoIncluida, ..._comuns];

  /// As etapas do percurso da concedente (D33: Instituição Pública segue o
  /// percurso público; os demais tipos, o privado).
  static List<TipoEtapa> para(TipoConcedente? tipo) =>
      tipo == TipoConcedente.publica ? publico : privado;

  /// A etapa que normalmente vem depois desta na [lista] (para sugerir no
  /// registro).
  TipoEtapa? seguinteEm(List<TipoEtapa> lista) {
    final i = lista.indexOf(this);
    return i < 0 || i + 1 >= lista.length ? null : lista[i + 1];
  }

  static TipoEtapa de(String? valor) =>
      values.firstWhere((e) => e.valor == valor, orElse: () => outra);
}

/// Texto em minúsculas e sem acentos, para comparar buscas.
String paraBusca(String texto) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  const para = 'aaaaaeeeeiiiiooooouuuucn';
  final buf = StringBuffer();
  for (final ch in texto.trim().toLowerCase().split('')) {
    final i = de.indexOf(ch);
    buf.write(i < 0 ? ch : para[i]);
  }
  return buf.toString();
}

/// Formato simples de e-mail (algo@dominio.tld), suficiente para pegar erro
/// de digitação.
bool emailValido(String email) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim());

DateTime somarAnos(DateTime data, int anos) {
  final alvo = DateTime(data.year + anos, data.month, data.day);
  // 29/02 caindo em ano não bissexto vira 01/03.
  return alvo.month == data.month ? alvo : DateTime(data.year + anos, 3);
}

DateTime soData(DateTime d) => DateTime(d.year, d.month, d.day);

String dataIso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime? lerData(Object? iso) =>
    iso is String && iso.isNotEmpty ? DateTime.tryParse(iso) : null;

String dataBr(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/'
    '${d.year}';

/// Lê uma data digitada em dd/mm/aaaa; `null` se incompleta ou inexistente
/// (31/02, por exemplo, que o [DateTime] viraria para março).
DateTime? lerDataBr(String texto) {
  final m = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(texto.trim());
  if (m == null) return null;
  final [dia, mes, ano] = [for (var i = 1; i <= 3; i++) int.parse(m[i]!)];
  final data = DateTime(ano, mes, dia);
  return data.year == ano && data.month == mes && data.day == dia ? data : null;
}

class Concedente {
  const Concedente({
    required this.razaoSocial,
    required this.tipo,
    required this.uf,
    required this.cidade,
    this.id,
    this.documento,
    this.nomeFantasia = '',
    this.ramoAtividade = '',
    this.email = '',
  });

  factory Concedente.fromMap(String id, Map<String, dynamic> m) => Concedente(
    id: id,
    documento: m['documento'] as String?,
    razaoSocial: m['razao_social'] as String? ?? '',
    nomeFantasia: m['nome_fantasia'] as String? ?? '',
    tipo: TipoConcedente.de(m['tipo'] as String?),
    uf: m['uf'] as String? ?? '',
    cidade: m['cidade'] as String? ?? '',
    ramoAtividade: m['ramo_atividade'] as String? ?? '',
    email: m['email'] as String? ?? '',
  );

  final String? id;

  /// Normalizado (sem máscara). Vazio só em registro importado do Drupal (D20).
  final String? documento;
  final String razaoSocial;
  final String nomeFantasia;
  final TipoConcedente tipo;
  final String uf;
  final String cidade;
  final String ramoAtividade;
  final String email;

  /// Nome curto, copiado no convênio (`concedente_nome`) para o painel e os
  /// alertas. As telas mostram [razaoSocial] com [fantasiaDistinta] abaixo.
  String get nome => nomeFantasia.isNotEmpty ? nomeFantasia : razaoSocial;

  /// Nome fantasia a mostrar abaixo da razão social: vazio quando não há ou
  /// quando só repete a razão social (sem diferenciar caixa e espaços).
  String get fantasiaDistinta {
    final fantasia = nomeFantasia.trim();
    return fantasia.toLowerCase() == razaoSocial.trim().toLowerCase()
        ? ''
        : fantasia;
  }

  String get documentoFormatado => formatar(documento ?? '');

  /// Busca da concedente digitando (PD07): parte da razão social, do nome
  /// fantasia ou do CPF/CNPJ, sem diferenciar acentos e maiúsculas.
  bool corresponde(String termo) {
    final t = paraBusca(termo);
    if (t.isEmpty) return true;
    if (paraBusca(razaoSocial).contains(t) ||
        paraBusca(nomeFantasia).contains(t)) {
      return true;
    }
    final digitos = normalizar(termo);
    return digitos.length >= 3 && (documento ?? '').contains(digitos);
  }

  Map<String, dynamic> toMap() => {
    'documento': documento,
    'razao_social': razaoSocial,
    'nome_fantasia': nomeFantasia,
    'tipo': tipo.valor,
    'uf': uf,
    'cidade': cidade,
    'ramo_atividade': ramoAtividade,
    'email': email,
  };

  /// RN03/RN06: documento obrigatório, com dígito verificador. Devolve campo → erro.
  Map<String, String> validar() {
    final erros = <String, String>{};
    final erroDoc = validarDocumento(documento ?? '');
    if (erroDoc != null) erros['documento'] = erroDoc;
    if (razaoSocial.trim().isEmpty) erros['razao_social'] = 'Informe o nome.';
    if (!ufs.contains(uf)) erros['uf'] = 'Escolha a UF.';
    if (cidade.trim().isEmpty) erros['cidade'] = 'Informe a cidade.';
    return erros;
  }
}

class Convenio {
  const Convenio({
    required this.concedenteId,
    required this.concedenteNome,
    this.id,
    this.numero = '',
    this.processoSei = '',
    this.resolucaoCep = '',
    this.resolucaoCepUrl = '',
    this.objeto = '',
    this.minuta = Minuta.padraoUff,
    this.origem = Origem.concedente,
    this.inicioVigencia,
    this.fimVigencia,
    this.situacao = Situacao.emTramitacao,
    this.observacoesInternas = '',
    this.finalizadoEm,
    this.dataAberturaSei,
    this.emailUsuarioExterno = '',
    this.emailsAdicionais = const [],
    this.cursos = const [],
    this.solicitante = '',
    this.processoInstituicaoPublica = '',
    this.numeroInstituicaoPublica = '',
    this.etapaAtual,
    this.etapaAtualData,
    this.avisosImportacao = const [],
    this.avisosResolvidos = const [],
  });

  factory Convenio.fromMap(String id, Map<String, dynamic> m) => Convenio(
    id: id,
    concedenteId: m['concedente_id'] as String? ?? '',
    concedenteNome: m['concedente_nome'] as String? ?? '',
    numero: m['numero'] as String? ?? '',
    processoSei: m['processo_sei'] as String? ?? '',
    resolucaoCep: m['resolucao_cep'] as String? ?? '',
    resolucaoCepUrl: m['resolucao_cep_url'] as String? ?? '',
    objeto: m['objeto'] as String? ?? '',
    minuta: Minuta.de(m['minuta'] as String?),
    origem: Origem.de(m['origem'] as String?),
    inicioVigencia: lerData(m['inicio_vigencia']),
    fimVigencia: lerData(m['fim_vigencia']),
    situacao: Situacao.de(m['situacao'] as String?),
    observacoesInternas: m['observacoes_internas'] as String? ?? '',
    finalizadoEm: lerData(m['finalizado_em']),
    dataAberturaSei: lerData(m['data_abertura_sei']),
    emailUsuarioExterno: m['email_usuario_externo'] as String? ?? '',
    emailsAdicionais: _textos(m['emails_adicionais']),
    cursos: _textos(m['cursos']),
    solicitante: m['solicitante'] as String? ?? '',
    processoInstituicaoPublica:
        m['processo_instituicao_publica'] as String? ?? '',
    numeroInstituicaoPublica: m['numero_instituicao_publica'] as String? ?? '',
    etapaAtual: m['etapa_atual'] is String
        ? TipoEtapa.de(m['etapa_atual'] as String)
        : null,
    etapaAtualData: lerData(m['etapa_atual_data']),
    avisosImportacao: _textos(m['avisos_importacao']),
    avisosResolvidos: _textos(m['avisos_resolvidos']),
  );

  static List<String> _textos(Object? v) =>
      v is List ? [for (final e in v) '$e'] : const [];

  final String? id;
  final String concedenteId;

  /// Cópia do nome da concedente, para listas e filtros sem junção.
  final String concedenteNome;
  final String numero;
  final String processoSei;
  final String resolucaoCep;
  final String resolucaoCepUrl;
  final String objeto;
  final Minuta minuta;
  final Origem origem;
  final DateTime? inicioVigencia;
  final DateTime? fimVigencia;
  final Situacao situacao;
  final String observacoesInternas;

  /// Preenchido ao marcar como finalizado; base do tempo de tramitação (MS05).
  final DateTime? finalizadoEm;

  /// Data em que o usuário externo abriu o processo no SEI (PD01).
  final DateTime? dataAberturaSei;

  /// E-mail de quem abriu o processo no SEI (PD01).
  final String emailUsuarioExterno;

  /// Outros e-mails de contato da concedente (PD01).
  final List<String> emailsAdicionais;

  /// Cursos de preferência da concedente, da lista [cursosUff] (PD01, D32).
  final List<String> cursos;

  /// Quem pediu o convênio, texto livre e interno (PD03, D34).
  final String solicitante;

  /// Só em convênio com instituição pública (PD02, D30).
  final String processoInstituicaoPublica;
  final String numeroInstituicaoPublica;

  /// Cópia da etapa mais recente, para a lista mostrar onde o processo está
  /// sem ler as etapas de cada convênio (PD06). Gravada junto com a etapa.
  final TipoEtapa? etapaAtual;
  final DateTime? etapaAtualData;

  /// Avisos da importação das planilhas que a Divisão ainda não resolveu
  /// (PD12). Só a importação grava; o app só esvazia a lista.
  final List<String> avisosImportacao;

  /// Avisos que a Divisão marcou como resolvidos: uma reimportação não os
  /// traz de volta (PD12).
  final List<String> avisosResolvidos;

  Convenio copyWith({
    String? id,
    String? concedenteId,
    String? concedenteNome,
    String? numero,
    String? processoSei,
    String? resolucaoCep,
    String? resolucaoCepUrl,
    String? objeto,
    Minuta? minuta,
    Origem? origem,
    DateTime? inicioVigencia,
    DateTime? fimVigencia,
    Situacao? situacao,
    String? observacoesInternas,
    DateTime? finalizadoEm,
    bool limparFinalizadoEm = false,
    DateTime? dataAberturaSei,
    bool limparDataAberturaSei = false,
    String? emailUsuarioExterno,
    List<String>? emailsAdicionais,
    List<String>? cursos,
    String? solicitante,
    String? processoInstituicaoPublica,
    String? numeroInstituicaoPublica,
    TipoEtapa? etapaAtual,
    DateTime? etapaAtualData,
    bool limparEtapaAtual = false,
    List<String>? avisosImportacao,
    List<String>? avisosResolvidos,
  }) => Convenio(
    id: id ?? this.id,
    concedenteId: concedenteId ?? this.concedenteId,
    concedenteNome: concedenteNome ?? this.concedenteNome,
    numero: numero ?? this.numero,
    processoSei: processoSei ?? this.processoSei,
    resolucaoCep: resolucaoCep ?? this.resolucaoCep,
    resolucaoCepUrl: resolucaoCepUrl ?? this.resolucaoCepUrl,
    objeto: objeto ?? this.objeto,
    minuta: minuta ?? this.minuta,
    origem: origem ?? this.origem,
    inicioVigencia: inicioVigencia ?? this.inicioVigencia,
    fimVigencia: fimVigencia ?? this.fimVigencia,
    situacao: situacao ?? this.situacao,
    observacoesInternas: observacoesInternas ?? this.observacoesInternas,
    finalizadoEm: limparFinalizadoEm ? null : finalizadoEm ?? this.finalizadoEm,
    dataAberturaSei: limparDataAberturaSei
        ? null
        : dataAberturaSei ?? this.dataAberturaSei,
    emailUsuarioExterno: emailUsuarioExterno ?? this.emailUsuarioExterno,
    emailsAdicionais: emailsAdicionais ?? this.emailsAdicionais,
    cursos: cursos ?? this.cursos,
    solicitante: solicitante ?? this.solicitante,
    processoInstituicaoPublica:
        processoInstituicaoPublica ?? this.processoInstituicaoPublica,
    numeroInstituicaoPublica:
        numeroInstituicaoPublica ?? this.numeroInstituicaoPublica,
    etapaAtual: limparEtapaAtual ? null : etapaAtual ?? this.etapaAtual,
    etapaAtualData: limparEtapaAtual
        ? null
        : etapaAtualData ?? this.etapaAtualData,
    avisosImportacao: avisosImportacao ?? this.avisosImportacao,
    avisosResolvidos: avisosResolvidos ?? this.avisosResolvidos,
  );

  Map<String, dynamic> toMap() => {
    'concedente_id': concedenteId,
    'concedente_nome': concedenteNome,
    'numero': numero,
    'processo_sei': processoSei,
    'resolucao_cep': resolucaoCep,
    'resolucao_cep_url': resolucaoCepUrl,
    'objeto': objeto,
    'minuta': minuta.valor,
    'origem': origem.valor,
    'inicio_vigencia': inicioVigencia == null ? null : dataIso(inicioVigencia!),
    'fim_vigencia': fimVigencia == null ? null : dataIso(fimVigencia!),
    'situacao': situacao.valor,
    'observacoes_internas': observacoesInternas,
    'finalizado_em': finalizadoEm == null ? null : dataIso(finalizadoEm!),
    'data_abertura_sei': dataAberturaSei == null
        ? null
        : dataIso(dataAberturaSei!),
    'email_usuario_externo': emailUsuarioExterno,
    'emails_adicionais': emailsAdicionais,
    'cursos': cursos,
    'solicitante': solicitante,
    'processo_instituicao_publica': processoInstituicaoPublica,
    'numero_instituicao_publica': numeroInstituicaoPublica,
    'etapa_atual': etapaAtual?.valor,
    'etapa_atual_data': etapaAtualData == null
        ? null
        : dataIso(etapaAtualData!),
    'avisos_importacao': avisosImportacao,
    'avisos_resolvidos': avisosResolvidos,
  };

  /// PD12: marca como resolvidos os avisos pendentes da importação.
  Convenio comAvisosResolvidos() => copyWith(
    avisosImportacao: const [],
    avisosResolvidos: {...avisosResolvidos, ...avisosImportacao}.toList(),
  );

  /// Avisos pendentes sobre o CPF/CNPJ da concedente.
  List<String> get avisosDeDocumento =>
      avisosImportacao.where(avisoSobreDocumento).toList();

  /// PD12: ao salvar a concedente (sempre com CPF/CNPJ válido), os avisos
  /// sobre o documento dela deixam de valer; os outros avisos ficam.
  Convenio comAvisosDeDocumentoResolvidos() => copyWith(
    avisosImportacao: avisosImportacao
        .where((a) => !avisoSobreDocumento(a))
        .toList(),
    avisosResolvidos: {...avisosResolvidos, ...avisosDeDocumento}.toList(),
  );

  /// RN02: a vigência é sempre calculada, nunca editada.
  Vigencia vigencia(DateTime hoje) {
    switch (situacao) {
      case Situacao.emTramitacao:
        return Vigencia.emTramitacao;
      case Situacao.comPendencia:
        return Vigencia.comPendencia;
      case Situacao.cancelado:
        return Vigencia.cancelado;
      case Situacao.finalizado:
        final dia = soData(hoje);
        final ini = inicioVigencia;
        final fim = fimVigencia;
        if (ini != null && dia.isBefore(ini)) return Vigencia.aIniciar;
        if (fim != null && dia.isAfter(fim)) return Vigencia.vencido;
        return Vigencia.vigente;
    }
  }

  /// RF05 no painel: vigente e com fim nos próximos [dias] dias.
  bool venceEm(DateTime hoje, int dias) {
    final fim = fimVigencia;
    return vigencia(hoje) == Vigencia.vigente &&
        fim != null &&
        !fim.isAfter(soData(hoje).add(Duration(days: dias)));
  }

  /// Transição para finalizado registra a data; sair de finalizado a apaga.
  /// Convênio já finalizado (ex.: importado sem data, D19) não ganha "hoje".
  Convenio comSituacao(Situacao nova, DateTime hoje) {
    if (nova == Situacao.finalizado) {
      final jaFinalizado = situacao == Situacao.finalizado;
      return copyWith(
        situacao: nova,
        finalizadoEm: jaFinalizado ? finalizadoEm : soData(hoje),
      );
    }
    return copyWith(situacao: nova, limparFinalizadoEm: true);
  }

  /// Regras do banco (fim depois do início, finalizado completo) e RN07.
  Map<String, String> validar() {
    final erros = <String, String>{};
    final ini = inicioVigencia;
    final fim = fimVigencia;
    if (ini != null && fim != null) {
      if (!fim.isAfter(ini)) {
        erros['fim_vigencia'] = 'O fim da vigência deve ser depois do início.';
      } else if (!fim.isBefore(somarAnos(ini, vigenciaMaximaAnos))) {
        erros['fim_vigencia'] =
            'A vigência máxima é de $vigenciaMaximaAnos anos.';
      }
    }
    final email = emailUsuarioExterno.trim();
    if (email.isNotEmpty && !emailValido(email)) {
      erros['email_usuario_externo'] = 'E-mail inválido.';
    }
    final invalidos = [
      for (final e in emailsAdicionais)
        if (!emailValido(e)) e,
    ];
    if (invalidos.isNotEmpty) {
      erros['emails_adicionais'] = 'E-mail inválido: ${invalidos.join(', ')}.';
    }
    if (situacao == Situacao.finalizado) {
      if (numero.trim().isEmpty) {
        erros['numero'] = 'Concluído exige número e datas de vigência.';
      }
      if (ini == null) {
        erros['inicio_vigencia'] =
            'Concluído exige número e datas de vigência.';
      }
      if (fim == null) {
        erros['fim_vigencia'] ??= 'Concluído exige número e datas de vigência.';
      }
    }
    return erros;
  }
}

class Etapa {
  const Etapa({
    required this.tipo,
    required this.data,
    this.observacao = '',
    this.id,
  });

  factory Etapa.fromMap(Map<String, dynamic> m, {String? id}) => Etapa(
    id: id,
    tipo: TipoEtapa.de(m['etapa'] as String?),
    data: lerData(m['data']) ?? DateTime.now(),
    observacao: m['observacao'] as String? ?? '',
  );

  /// Nulo enquanto a etapa não foi gravada.
  final String? id;
  final TipoEtapa tipo;
  final DateTime data;
  final String observacao;

  Map<String, dynamic> toMap() => {
    'etapa': tipo.valor,
    'data': dataIso(data),
    'observacao': observacao,
  };
}

/// RF08: quem, quando e quais campos (D17, opção a: sem o valor anterior).
class RegistroHistorico {
  const RegistroHistorico({
    required this.por,
    required this.em,
    required this.acao,
    this.campos = const [],
  });

  final String por;
  final DateTime em;
  final String acao;
  final List<String> campos;
}

/// Cópias e campos gravados por outros caminhos, que não entram no histórico
/// do formulário.
const _copias = {
  'concedente_nome',
  'etapa_atual',
  'etapa_atual_data',
  'avisos_importacao',
  'avisos_resolvidos',
};

/// Campos que mudaram entre dois convênios (para o histórico).
List<String> camposAlterados(Convenio antes, Convenio depois) {
  final a = antes.toMap();
  final d = depois.toMap();
  String texto(Object? v) => v is List ? v.join('\u0000') : '$v';
  return [
    for (final k in d.keys)
      if (!_copias.contains(k) && texto(a[k]) != texto(d[k])) k,
  ];
}

/// Atualiza a cópia da etapa atual quando [nova] é a mais recente (PD06).
/// Na mesma data, vale a que foi registrada por último.
Convenio comEtapaRegistrada(Convenio c, Etapa nova) {
  final atual = c.etapaAtualData;
  if (atual != null && nova.data.isBefore(atual)) return c;
  return c.copyWith(etapaAtual: nova.tipo, etapaAtualData: soData(nova.data));
}

/// PD15: a cópia da etapa atual depois de excluir a última etapa: volta à mais
/// recente das [restantes], ou fica sem etapa se não sobrou nenhuma.
Convenio comEtapaExcluida(Convenio c, Iterable<Etapa> restantes) {
  final etapa = etapaMaisRecente(restantes);
  return etapa == null
      ? c.copyWith(limparEtapaAtual: true)
      : c.copyWith(etapaAtual: etapa.tipo, etapaAtualData: soData(etapa.data));
}

/// As etapas por data. Na mesma data, vale a ordem do percurso, com a etapa
/// atual do convênio por último: assim a última da linha do tempo é sempre a
/// etapa atual, e é a única que pode ser excluída (PD15).
List<Etapa> etapasEmOrdem(Convenio c, Iterable<Etapa> etapas) {
  bool atual(Etapa e) =>
      e.tipo == c.etapaAtual &&
      c.etapaAtualData != null &&
      soData(e.data) == soData(c.etapaAtualData!);
  return [...etapas]..sort((a, b) {
    final porData = soData(a.data).compareTo(soData(b.data));
    if (porData != 0) return porData;
    if (atual(a) != atual(b)) return atual(a) ? 1 : -1;
    final porPercurso = _ordemEtapa(a.tipo).compareTo(_ordemEtapa(b.tipo));
    return porPercurso != 0 ? porPercurso : (a.id ?? '').compareTo(b.id ?? '');
  });
}

/// Posição da etapa no percurso.
int _ordemEtapa(TipoEtapa t) {
  final i = TipoEtapa.privado.indexOf(t);
  return i >= 0 ? i : TipoEtapa.publico.indexOf(t);
}

/// A etapa em que o processo está: a de data mais recente; na mesma data, a
/// que vem depois no percurso (PD06). Usada para preencher a cópia da etapa
/// atual nos convênios que têm etapas mas ainda não têm a cópia.
Etapa? etapaMaisRecente(Iterable<Etapa> etapas) {
  Etapa? atual;
  for (final e in etapas) {
    final r = atual == null ? 1 : soData(e.data).compareTo(soData(atual.data));
    if (r > 0 || (r == 0 && _ordemEtapa(e.tipo) >= _ordemEtapa(atual!.tipo))) {
      atual = e;
    }
  }
  return atual;
}

/// RF05: faixas do filtro "vence em" (as mesmas antecedências da D3).
const faixasVencimento = [30, 90, 180, 365];

/// Aviso de vencimento já enviado à Divisão (gravado só pela Function).
class AlertaEnviado {
  const AlertaEnviado({
    required this.antecedenciaDias,
    required this.fimVigencia,
    this.enviadoEm,
  });

  final int antecedenciaDias;
  final DateTime fimVigencia;
  final DateTime? enviadoEm;
}

/// Aviso da importação sobre o CPF/CNPJ da concedente: "CNPJ/CPF inválido…"
/// e "sem CNPJ…" (functions/src/importacaoPlanilhas.ts e importacao.ts).
bool avisoSobreDocumento(String aviso) =>
    aviso.startsWith('CNPJ/CPF inválido') || aviso.startsWith('sem CNPJ');
