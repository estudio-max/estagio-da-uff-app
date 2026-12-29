import 'package:estagios_uff/dominio/filtro_concedentes.dart';
import 'package:estagios_uff/dominio/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

final hoje = DateTime(2026, 10, 6);

ItemConcedente item(
  String nome,
  TipoConcedente tipo, {
  String uf = 'RJ',
  String cidade = 'Niterói',
  String documento = '',
  List<int> fins = const [],
}) => ItemConcedente(
  Concedente(
    id: nome,
    razaoSocial: nome,
    tipo: tipo,
    uf: uf,
    cidade: cidade,
    documento: documento,
  ),
  [
    for (final d in fins)
      Convenio(
        concedenteId: nome,
        concedenteNome: nome,
        numero: '$nome$d',
        situacao: Situacao.finalizado,
        inicioVigencia: DateTime(2020),
        fimVigencia: hoje.add(Duration(days: d)),
      ),
  ],
  hoje,
);

void main() {
  const publica = TipoConcedente.publica;
  const privada = TipoConcedente.privada;
  final itens = [
    item('Alfa', privada, documento: '11222333000181', fins: [100]),
    item('Beta', publica, cidade: 'niteroi', fins: [-10]),
    // Renovada: um convênio vencido e um vigente.
    item('Gama', publica, cidade: 'Macaé', fins: [-10, 500]),
    item('Delta', publica, uf: 'SP', cidade: 'Santos'),
  ];
  List<String> nomes(FiltroConcedentes f) => [
    for (final c in f.aplicar(itens)) c.razaoSocial,
  ];

  test('tipo, convênio e local se combinam', () {
    const f = FiltroConcedentes(tipos: {publica});
    expect(nomes(f), ['Beta', 'Gama', 'Delta']);
    expect(nomes(f.comVigencia(Vigencia.vencido)), ['Beta', 'Gama']);
    expect(nomes(f.comVigencia(Vigencia.vigente)), ['Gama']);
    expect(nomes(f.soSemConvenio()), ['Delta']);
    expect(nomes(f.comUf('RJ').comCidade('macae')), ['Gama']);
  });

  test('"Sem convênio" e uma situação se substituem', () {
    final f = const FiltroConcedentes(vigencia: Vigencia.vigente)
        .soSemConvenio();
    expect((f.vigencia, f.semConvenio), (null, true));
    expect(f.comVigencia(Vigencia.vencido).semConvenio, isFalse);
  });

  test('a cidade ignora acento e caixa; trocar a UF tira a cidade', () {
    const f = FiltroConcedentes(cidade: 'niteroi');
    expect(nomes(f), ['Alfa', 'Beta']);
    expect(f.comUf('SP').cidade, isNull);
  });

  test('a busca acha pelo nome e pelo CNPJ com pontuação', () {
    expect(nomes(const FiltroConcedentes(busca: 'gam')), ['Gama']);
    expect(nomes(const FiltroConcedentes(busca: '11.222.333')), ['Alfa']);
  });

  test('cada número é o total que a opção traz, com os outros filtros', () {
    for (final f in [
      const FiltroConcedentes(),
      const FiltroConcedentes(tipos: {publica}, uf: 'RJ'),
      const FiltroConcedentes(vigencia: Vigencia.vencido, cidade: 'niteroi'),
      const FiltroConcedentes(semConvenio: true, busca: 'a'),
    ]) {
      final n = f.contar(itens);
      int total(FiltroConcedentes g) => g.aplicar(itens).length;
      expect(n.todosTipos, total(f.comTipos(const {})));
      expect(n.todasVigencias, total(f.comVigencia(null)));
      expect(n.semConvenio, total(f.soSemConvenio()));
      for (final t in TipoConcedente.values) {
        expect(n.tipos[t], total(f.comTipos({t})));
      }
      for (final v in Vigencia.values) {
        expect(n.vigencias[v], total(f.comVigencia(v)));
      }
      for (final uf in ['RJ', 'SP']) {
        expect(n.ufs[uf] ?? 0, total(f.comUf(uf)));
      }
      for (final c in ['niteroi', 'macae', 'santos']) {
        expect(n.cidades[c] ?? 0, total(f.comCidade(c)));
      }
    }
  });
}
