import 'package:estagios_uff/dominio/filtro_convenios.dart';
import 'package:estagios_uff/dominio/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

final hoje = DateTime(2026, 10, 6);

Concedente concedente(TipoConcedente tipo) => Concedente(
  id: tipo.valor,
  razaoSocial: 'Fictícia ${tipo.rotulo}',
  tipo: tipo,
  uf: 'RJ',
  cidade: 'Niterói',
);

ItemConvenio item(
  String numero,
  TipoConcedente? tipo, {
  int? fimEmDias,
  int inicioHaDias = 1000,
  List<String> avisos = const [],
}) => ItemConvenio(
  Convenio(
    id: numero,
    concedenteId: tipo?.valor ?? 'x',
    concedenteNome: 'Fictícia',
    numero: numero,
    situacao: fimEmDias == null ? Situacao.emTramitacao : Situacao.finalizado,
    inicioVigencia: fimEmDias == null
        ? null
        : hoje.subtract(Duration(days: inicioHaDias)),
    fimVigencia: fimEmDias == null ? null : hoje.add(Duration(days: fimEmDias)),
    avisosImportacao: avisos,
  ),
  tipo == null ? null : concedente(tipo),
  hoje,
);

void main() {
  const publica = TipoConcedente.publica;
  const privada = TipoConcedente.privada;
  const ensino = TipoConcedente.ensino;

  final itens = [
    item('PU-20', publica, fimEmDias: 20, inicioHaDias: 100),
    item('PU-5', publica, fimEmDias: 5, inicioHaDias: 900),
    item('PR-10', privada, fimEmDias: 10, avisos: ['data ilegível']),
    item('PU-V40', publica, fimEmDias: -40, inicioHaDias: 100),
    item('PU-V3', publica, fimEmDias: -3, inicioHaDias: 900),
    item('PR-V1', privada, fimEmDias: -1),
    item('EN-60', ensino, fimEmDias: 60),
    item('PU-T', publica),
    item('SEM', null, fimEmDias: 15),
  ];

  List<String> numeros(FiltroConvenios f) => [
    for (final c in f.aplicar(itens, hoje)) c.numero,
  ];

  test('públicos que vencem em 30 dias: primeiro o que vence antes', () {
    const f = FiltroConvenios(venceEm: FaixaDias.ate(30), tipos: {publica});
    expect(numeros(f), ['PU-5', 'PU-20']);
  });

  test('públicos vencidos: primeiro o que venceu por último', () {
    const f = FiltroConvenios(vigencia: Vigencia.vencido, tipos: {publica});
    expect(numeros(f), ['PU-V3', 'PU-V40']);
  });

  test('a faixa inclui as duas pontas e só pega vigentes', () {
    List<String> faixa(int? min, int? max) =>
        numeros(FiltroConvenios(venceEm: FaixaDias.de(min, max)));
    expect(faixa(10, 20), ['PR-10', 'SEM', 'PU-20']);
    expect(faixa(16, null), ['PU-20', 'EN-60']);
    expect(faixa(null, 5), ['PU-5']);
    expect(faixa(21, 59), isEmpty);
    expect(FaixaDias.de(null, null), isNull);
    expect(FaixaDias.de(0, null), isNull);
    expect(FaixaDias.de(0, 30), const FaixaDias.ate(30));
    expect(const FaixaDias(min: 60, max: 30).invertida, isTrue);
    expect(faixa(60, 30), isEmpty);
  });

  test('a faixa "até N" concorda com o Convenio.venceEm', () {
    for (var fim = -2; fim <= 400; fim++) {
      final c = item('c', publica, fimEmDias: fim).convenio;
      for (final d in faixasVencimento) {
        expect(FaixaDias.ate(d).contem(c, hoje), c.venceEm(hoje, d));
      }
    }
  });

  test('dois tipos somam; sem tipo, entram todos, até o sem concedente', () {
    expect(numeros(const FiltroConvenios(tipos: {ensino, privada})), [
      'PR-10',
      'PR-V1',
      'EN-60',
    ]);
    expect(numeros(const FiltroConvenios()), hasLength(itens.length));
    for (final t in TipoConcedente.values) {
      expect(numeros(FiltroConvenios(tipos: {t})), isNot(contains('SEM')));
    }
  });

  test('situação e prazo que não combinam se substituem', () {
    const prazo = FiltroConvenios(venceEm: FaixaDias.ate(30), tipos: {publica});
    final vencidos = prazo.comVigencia(Vigencia.vencido);
    expect(vencidos.venceEm, isNull);
    expect(vencidos.tipos, {publica});
    expect(numeros(vencidos), ['PU-V3', 'PU-V40']);
    expect(vencidos.comVenceEm(const FaixaDias.ate(30)).vigencia, isNull);
    // Vigente combina com o prazo; tirar um não mexe no outro.
    final vigentes = prazo.comVigencia(Vigencia.vigente);
    expect(vigentes.venceEm, prazo.venceEm);
    expect(vigentes.comVenceEm(null).vigencia, Vigencia.vigente);
    expect(vencidos.comVenceEm(null).vigencia, Vigencia.vencido);
  });

  test('cada número é o total que a opção traz, com os outros filtros', () {
    for (final f in [
      const FiltroConvenios(),
      const FiltroConvenios(tipos: {publica}),
      const FiltroConvenios(
        tipos: {publica, ensino},
        venceEm: FaixaDias.ate(30),
      ),
      const FiltroConvenios(vigencia: Vigencia.vencido, busca: 'pu-'),
      const FiltroConvenios(comAvisos: true, venceEm: FaixaDias.ate(90)),
    ]) {
      final n = f.contar(itens, hoje);
      int total(FiltroConvenios g) => g.aplicar(itens, hoje).length;
      expect(n.todasVigencias, total(f.comVigencia(null)));
      expect(n.todosTipos, total(f.comTipos(const {})));
      expect(n.comAvisos, total(f.soComAvisos(true)));
      for (final v in Vigencia.values) {
        expect(n.vigencias[v], total(f.comVigencia(v)));
      }
      for (final d in faixasVencimento) {
        expect(n.venceEm[d], total(f.comVenceEm(FaixaDias.ate(d))));
      }
      for (final t in TipoConcedente.values) {
        expect(n.tipos[t], total(f.comTipos({t})));
      }
    }
  });

  test('ativo só quando há o que limpar', () {
    expect(const FiltroConvenios(busca: '  ').ativo, isFalse);
    expect(const FiltroConvenios(tipos: {publica}).ativo, isTrue);
    expect(const FiltroConvenios(comAvisos: true).ativo, isTrue);
  });
}
