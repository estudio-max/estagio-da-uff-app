import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../dominio/modelos.dart';
import 'repositorio.dart';

class FirestoreRepositorio implements Repositorio {
  FirestoreRepositorio(this._db, this._auth);

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _concedentes =>
      _db.collection('concedentes');
  CollectionReference<Map<String, dynamic>> get _convenios =>
      _db.collection('convenios');

  @override
  Stream<List<Concedente>> concedentes() => _concedentes
      .orderBy('razao_social')
      .snapshots()
      .map((s) => [for (final d in s.docs) Concedente.fromMap(d.id, d.data())]);

  @override
  Stream<List<Convenio>> convenios() => _convenios.snapshots().map(
    (s) => [for (final d in s.docs) Convenio.fromMap(d.id, d.data())],
  );

  @override
  Stream<Convenio?> convenio(String id) => _convenios
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? Convenio.fromMap(d.id, d.data()!) : null);

  @override
  Stream<List<Etapa>> etapas(String convenioId) => _convenios
      .doc(convenioId)
      .collection('etapas')
      .orderBy('data')
      .snapshots()
      .map((s) => [for (final d in s.docs) Etapa.fromMap(d.data(), id: d.id)]);

  @override
  Stream<List<RegistroHistorico>> historico(String convenioId) => _convenios
      .doc(convenioId)
      .collection('historico')
      .orderBy('em', descending: true)
      .snapshots()
      .map(
        (s) => [
          for (final d in s.docs)
            RegistroHistorico(
              por: d['por_nome'] as String? ?? d['por'] as String? ?? '',
              // Timestamp do servidor ainda é nulo no eco local da própria escrita.
              em: (d['em'] as Timestamp?)?.toDate() ?? DateTime.now(),
              acao: d['acao'] as String? ?? '',
              campos: List<String>.from(d['campos'] as List? ?? const []),
            ),
        ],
      );

  @override
  Stream<List<AlertaEnviado>> alertas(String convenioId) => _convenios
      .doc(convenioId)
      .collection('alertas')
      .snapshots()
      .map(
        (s) => [
          for (final d in s.docs)
            if (lerData(d['fim_vigencia']) case final fim?)
              AlertaEnviado(
                antecedenciaDias: (d['antecedencia_dias'] as num).toInt(),
                fimVigencia: fim,
                enviadoEm: (d['enviado_em'] as Timestamp?)?.toDate(),
              ),
        ]..sort(_maisRecentePrimeiro),
      );

  static int _maisRecentePrimeiro(AlertaEnviado a, AlertaEnviado b) =>
      (b.enviadoEm ?? DateTime(1900)).compareTo(a.enviadoEm ?? DateTime(1900));

  @override
  Future<String> salvarConcedente(Concedente concedente) async {
    final erros = concedente.validar();
    if (erros.isNotEmpty) throw ErroNegocio(erros);

    // ponytail: checagem fora de transação; corrida entre duas pessoas é improvável
    // com a Divisão de Estágio. Garantia total: documento como id (ver ARCHITECTURE §3).
    final igual = await _concedentes
        .where('documento', isEqualTo: concedente.documento)
        .limit(1)
        .get();
    if (igual.docs.any((d) => d.id != concedente.id)) {
      throw const ErroNegocio({
        'documento': 'Já existe concedente com este CPF/CNPJ.',
      });
    }

    final ref = concedente.id == null
        ? _concedentes.doc()
        : _concedentes.doc(concedente.id);
    final batch = _db.batch()..set(ref, concedente.toMap());
    if (concedente.id != null) {
      // Cópia do nome nos convênios (a Function de sincronia entra depois).
      final afetados = await _convenios
          .where('concedente_id', isEqualTo: concedente.id)
          .get();
      for (final d in afetados.docs) {
        final c = Convenio.fromMap(d.id, d.data());
        final resolvidos = c.avisosDeDocumento;
        if (resolvidos.isEmpty) {
          batch.update(d.reference, {'concedente_nome': concedente.nome});
          continue;
        }
        // PD12: a concedente só salva com CPF/CNPJ válido; os avisos sobre o
        // documento dela deixam de valer em todos os convênios.
        final novo = c.comAvisosDeDocumentoResolvidos();
        batch
          ..update(d.reference, {
            'concedente_nome': concedente.nome,
            'avisos_importacao': novo.avisosImportacao,
            'avisos_resolvidos': novo.avisosResolvidos,
          })
          ..set(d.reference.collection('historico').doc(), {
            'por': _auth.currentUser!.uid,
            'por_nome': _auth.currentUser!.email,
            'em': FieldValue.serverTimestamp(),
            'acao': 'avisos_documento_resolvidos',
            'campos': resolvidos,
          });
      }
    }
    await batch.commit();
    return ref.id;
  }

  @override
  Future<String> salvarConvenio(Convenio convenio, {Convenio? anterior}) async {
    final erros = convenio.validar();
    if (erros.isNotEmpty) throw ErroNegocio(erros);

    if (convenio.numero.isNotEmpty) {
      final igual = await _convenios
          .where('numero', isEqualTo: convenio.numero)
          .limit(1)
          .get();
      if (igual.docs.any((d) => d.id != convenio.id)) {
        throw const ErroNegocio({
          'numero': 'Já existe convênio com este número.',
        });
      }
    }

    final ref = convenio.id == null
        ? _convenios.doc()
        : _convenios.doc(convenio.id);
    final campos = anterior == null
        ? <String>[]
        : camposAlterados(anterior, convenio);
    if (anterior != null && campos.isEmpty) return ref.id;

    await (_db.batch()
          ..set(ref, convenio.toMap())
          ..set(ref.collection('historico').doc(), {
            'por': _auth.currentUser!.uid,
            'por_nome': _auth.currentUser!.email,
            'em': FieldValue.serverTimestamp(),
            'acao': anterior == null ? 'criado' : 'alterado',
            'campos': campos,
          }))
        .commit();
    return ref.id;
  }

  @override
  Future<void> adicionarEtapa(String convenioId, Etapa etapa) async {
    final ref = _convenios.doc(convenioId);
    final doc = await ref.get();
    final atual = Convenio.fromMap(ref.id, doc.data() ?? const {});
    final novo = comEtapaRegistrada(atual, etapa);
    await (_db.batch()
          ..set(ref.collection('etapas').doc(), etapa.toMap())
          // Cópia da etapa atual para a lista (PD06); só muda se for a mais recente.
          ..update(ref, {
            'etapa_atual': novo.etapaAtual?.valor,
            'etapa_atual_data': novo.etapaAtualData == null
                ? null
                : dataIso(novo.etapaAtualData!),
          })
          ..set(ref.collection('historico').doc(), {
            'por': _auth.currentUser!.uid,
            'por_nome': _auth.currentUser!.email,
            'em': FieldValue.serverTimestamp(),
            'acao': 'etapa',
            'campos': [etapa.tipo.valor],
          }))
        .commit();
  }

  @override
  Future<void> excluirEtapa(String convenioId, Etapa etapa) async {
    final ref = _convenios.doc(convenioId);
    final doc = await ref.get();
    final atual = Convenio.fromMap(ref.id, doc.data() ?? const {});
    final snap = await ref.collection('etapas').get();
    final etapas = etapasEmOrdem(atual, [
      for (final d in snap.docs) Etapa.fromMap(d.data(), id: d.id),
    ]);
    // Outra pessoa pode ter registrado ou excluído uma etapa nesse meio-tempo.
    if (etapas.lastOrNull?.id != etapa.id) throw erroNaoEUltimaEtapa;
    final novo = comEtapaExcluida(atual, etapas.take(etapas.length - 1));
    await (_db.batch()
          ..delete(ref.collection('etapas').doc(etapa.id))
          ..update(ref, {
            'etapa_atual': novo.etapaAtual?.valor,
            'etapa_atual_data': novo.etapaAtualData == null
                ? null
                : dataIso(novo.etapaAtualData!),
          })
          ..set(ref.collection('historico').doc(), {
            'por': _auth.currentUser!.uid,
            'por_nome': _auth.currentUser!.email,
            'em': FieldValue.serverTimestamp(),
            'acao': 'etapa_excluida',
            'campos': [etapa.tipo.valor],
          }))
        .commit();
  }

  @override
  Future<void> resolverAvisos(String convenioId) async {
    final ref = _convenios.doc(convenioId);
    final doc = await ref.get();
    final atual = Convenio.fromMap(ref.id, doc.data() ?? const {});
    if (atual.avisosImportacao.isEmpty) return;
    final novo = atual.comAvisosResolvidos();
    await (_db.batch()
          ..update(ref, {
            'avisos_importacao': novo.avisosImportacao,
            'avisos_resolvidos': novo.avisosResolvidos,
          })
          ..set(ref.collection('historico').doc(), {
            'por': _auth.currentUser!.uid,
            'por_nome': _auth.currentUser!.email,
            'em': FieldValue.serverTimestamp(),
            'acao': 'avisos_resolvidos',
            'campos': atual.avisosImportacao,
          }))
        .commit();
  }

  @override
  Future<int> preencherEtapasAtuais() async {
    final convenios = await _convenios.get();
    final semCopia = {
      for (final d in convenios.docs)
        if (d.data()['etapa_atual'] == null) d.id,
    };
    if (semCopia.isEmpty) return 0;
    // Uma leitura só, com as etapas de todos os convênios.
    final etapas = await _db.collectionGroup('etapas').get();
    final porConvenio = <String, List<Etapa>>{};
    for (final d in etapas.docs) {
      final convenio = d.reference.parent.parent;
      if (convenio == null || convenio.parent.id != 'convenios') continue;
      if (!semCopia.contains(convenio.id)) continue;
      (porConvenio[convenio.id] ??= []).add(Etapa.fromMap(d.data()));
    }
    var preenchidos = 0;
    for (final MapEntry(key: id, value: lista) in porConvenio.entries) {
      final etapa = etapaMaisRecente(lista)!;
      try {
        await _convenios.doc(id).update({
          'etapa_atual': etapa.tipo.valor,
          'etapa_atual_data': dataIso(soData(etapa.data)),
        });
        preenchidos++;
      } on FirebaseException {
        // Convênio que não passa nas regras (dado antigo incompleto) fica
        // como está; o detalhe dele continua mostrando as etapas.
      }
    }
    return preenchidos;
  }
}
