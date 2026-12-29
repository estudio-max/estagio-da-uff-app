import 'dart:async';

import 'package:estagios_uff/dados/repositorio.dart';
import 'package:estagios_uff/dominio/modelos.dart';

/// Repositório em memória para os testes de tela (sem Firebase).
class RepositorioEmMemoria implements Repositorio {
  RepositorioEmMemoria({
    List<Concedente> concedentes = const [],
    List<Convenio> convenios = const [],
  }) : _concedentes = [...concedentes],
       _convenios = [...convenios];

  final List<Concedente> _concedentes;
  final List<Convenio> _convenios;
  final Map<String, List<Etapa>> _etapas = {};
  final Map<String, List<RegistroHistorico>> _historico = {};
  final Map<String, List<AlertaEnviado>> _alertas = {};
  final _mudou = StreamController<void>.broadcast();
  var _seq = 0;

  /// Etapa gravada antes de existir a cópia da etapa atual (PD06): não
  /// atualiza o convênio.
  void registrarEtapaAntiga(String convenioId, Etapa etapa) =>
      (_etapas[convenioId] ??= []).add(etapa);

  /// Registro gravado fora do app (ex.: pela importação do Drupal).
  void registrarHistorico(String convenioId, RegistroHistorico r) =>
      (_historico[convenioId] ??= []).insert(0, r);

  /// Aviso gravado pela Function de alertas (RF05).
  void registrarAlerta(String convenioId, AlertaEnviado a) =>
      (_alertas[convenioId] ??= []).insert(0, a);

  Stream<T> _observa<T>(T Function() ler) async* {
    yield ler();
    await for (final _ in _mudou.stream) {
      yield ler();
    }
  }

  @override
  Stream<List<Concedente>> concedentes() => _observa(() => [..._concedentes]);

  @override
  Stream<List<Convenio>> convenios() => _observa(() => [..._convenios]);

  @override
  Stream<Convenio?> convenio(String id) =>
      _observa(() => _convenios.where((c) => c.id == id).firstOrNull);

  @override
  Stream<List<Etapa>> etapas(String id) => _observa(() => [...?_etapas[id]]);

  @override
  Stream<List<RegistroHistorico>> historico(String id) =>
      _observa(() => [...?_historico[id]]);

  @override
  Stream<List<AlertaEnviado>> alertas(String id) =>
      _observa(() => [...?_alertas[id]]);

  @override
  Future<String> salvarConcedente(Concedente c) async {
    final erros = c.validar();
    if (erros.isNotEmpty) throw ErroNegocio(erros);
    if (_concedentes.any((o) => o.documento == c.documento && o.id != c.id)) {
      throw const ErroNegocio({
        'documento': 'Já existe concedente com este CPF/CNPJ.',
      });
    }
    final id = c.id ?? 'c${++_seq}';
    _concedentes
      ..removeWhere((o) => o.id == id)
      ..add(
        Concedente(
          id: id,
          documento: c.documento,
          razaoSocial: c.razaoSocial,
          nomeFantasia: c.nomeFantasia,
          tipo: c.tipo,
          uf: c.uf,
          cidade: c.cidade,
          ramoAtividade: c.ramoAtividade,
          email: c.email,
        ),
      );
    for (var i = 0; i < _convenios.length; i++) {
      final conv = _convenios[i];
      final resolvidos = conv.avisosDeDocumento;
      if (conv.concedenteId != id || resolvidos.isEmpty) continue;
      _convenios[i] = conv.comAvisosDeDocumentoResolvidos();
      (_historico[conv.id!] ??= []).insert(
        0,
        RegistroHistorico(
          por: 'divisao@exemplo.test',
          em: DateTime.now(),
          acao: 'avisos_documento_resolvidos',
          campos: resolvidos,
        ),
      );
    }
    _mudou.add(null);
    return id;
  }

  @override
  Future<String> salvarConvenio(Convenio c, {Convenio? anterior}) async {
    final erros = c.validar();
    if (erros.isNotEmpty) throw ErroNegocio(erros);
    if (c.numero.isNotEmpty &&
        _convenios.any((o) => o.numero == c.numero && o.id != c.id)) {
      throw const ErroNegocio({
        'numero': 'Já existe convênio com este número.',
      });
    }
    final id = c.id ?? 'v${++_seq}';
    final campos = anterior == null ? <String>[] : camposAlterados(anterior, c);
    _convenios
      ..removeWhere((o) => o.id == id)
      ..add(c.copyWith(id: id));
    (_historico[id] ??= []).insert(
      0,
      RegistroHistorico(
        por: 'divisao@exemplo.test',
        em: DateTime.now(),
        acao: anterior == null ? 'criado' : 'alterado',
        campos: campos,
      ),
    );
    _mudou.add(null);
    return id;
  }

  @override
  Future<void> adicionarEtapa(String convenioId, Etapa etapa) async {
    (_etapas[convenioId] ??= []).add(
      Etapa(
        id: 'e${++_seq}',
        tipo: etapa.tipo,
        data: etapa.data,
        observacao: etapa.observacao,
      ),
    );
    final i = _convenios.indexWhere((c) => c.id == convenioId);
    if (i >= 0) _convenios[i] = comEtapaRegistrada(_convenios[i], etapa);
    _mudou.add(null);
  }

  @override
  Future<void> excluirEtapa(String convenioId, Etapa etapa) async {
    final i = _convenios.indexWhere((c) => c.id == convenioId);
    final ordem = etapasEmOrdem(_convenios[i], _etapas[convenioId] ?? const []);
    if (ordem.lastOrNull?.id != etapa.id) throw erroNaoEUltimaEtapa;
    final restantes = ordem.sublist(0, ordem.length - 1);
    _etapas[convenioId] = restantes;
    _convenios[i] = comEtapaExcluida(_convenios[i], restantes);
    (_historico[convenioId] ??= []).insert(
      0,
      RegistroHistorico(
        por: 'divisao@exemplo.test',
        em: DateTime.now(),
        acao: 'etapa_excluida',
        campos: [etapa.tipo.valor],
      ),
    );
    _mudou.add(null);
  }

  @override
  Future<void> resolverAvisos(String convenioId) async {
    final i = _convenios.indexWhere((c) => c.id == convenioId);
    if (i < 0 || _convenios[i].avisosImportacao.isEmpty) return;
    final antes = _convenios[i];
    _convenios[i] = antes.comAvisosResolvidos();
    (_historico[convenioId] ??= []).insert(
      0,
      RegistroHistorico(
        por: 'divisao@exemplo.test',
        em: DateTime.now(),
        acao: 'avisos_resolvidos',
        campos: antes.avisosImportacao,
      ),
    );
    _mudou.add(null);
  }

  @override
  Future<int> preencherEtapasAtuais() async {
    var preenchidos = 0;
    for (var i = 0; i < _convenios.length; i++) {
      final c = _convenios[i];
      final etapa = etapaMaisRecente(_etapas[c.id] ?? const []);
      if (c.etapaAtual != null || etapa == null) continue;
      _convenios[i] = c.copyWith(
        etapaAtual: etapa.tipo,
        etapaAtualData: soData(etapa.data),
      );
      preenchidos++;
    }
    if (preenchidos > 0) _mudou.add(null);
    return preenchidos;
  }
}
