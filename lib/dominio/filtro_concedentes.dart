/// PD17: os filtros da lista de concedentes, nos moldes de
/// `filtro_convenios.dart`: combinam-se entre si, e cada contagem ignora o
/// próprio grupo e respeita os demais.
library;

import 'documentos.dart';
import 'modelos.dart';

/// Uma concedente com a situação dos convênios dela.
class ItemConcedente {
  ItemConcedente(this.concedente, Iterable<Convenio> convenios, DateTime hoje)
    : vigencias = {for (final c in convenios) c.vigencia(hoje)},
      cidade = paraBusca(concedente.cidade),
      _nomes = '${concedente.razaoSocial}\n${concedente.nomeFantasia}'
          .toLowerCase(),
      _documento = (concedente.documento ?? '').toLowerCase();

  final Concedente concedente;

  /// Vazio quando a concedente não tem convênio.
  final Set<Vigencia> vigencias;

  /// Sem acento nem caixa, para "Niteroi" e "Niterói" contarem juntas.
  final String cidade;
  final String _nomes;
  final String _documento;
}

class FiltroConcedentes {
  const FiltroConcedentes({
    this.busca = '',
    this.tipos = const {},
    this.vigencia,
    this.semConvenio = false,
    this.uf,
    this.cidade,
  });

  final String busca;

  /// Vazio = todos os tipos; com mais de um, vale qualquer um deles.
  final Set<TipoConcedente> tipos;

  /// Só as que têm ao menos um convênio nesta situação.
  final Vigencia? vigencia;

  /// Só as que não têm convênio nenhum; exclui [vigencia].
  final bool semConvenio;
  final String? uf;

  /// Como em [ItemConcedente.cidade].
  final String? cidade;

  bool get ativo =>
      busca.trim().isNotEmpty ||
      tipos.isNotEmpty ||
      vigencia != null ||
      semConvenio ||
      uf != null ||
      cidade != null;

  FiltroConcedentes comBusca(String v) => _copia(busca: v);

  FiltroConcedentes comTipos(Set<TipoConcedente> v) => _copia(tipos: v);

  FiltroConcedentes comVigencia(Vigencia? v) =>
      _copia(convenio: (vigencia: v, sem: false));

  FiltroConcedentes soSemConvenio() =>
      _copia(convenio: (vigencia: null, sem: true));

  /// Trocar a UF tira a cidade, que pode não ser dela.
  FiltroConcedentes comUf(String? v) => _copia(local: (uf: v, cidade: null));

  FiltroConcedentes comCidade(String? v) => _copia(local: (uf: uf, cidade: v));

  FiltroConcedentes _copia({
    String? busca,
    Set<TipoConcedente>? tipos,
    ({Vigencia? vigencia, bool sem})? convenio,
    ({String? uf, String? cidade})? local,
  }) => FiltroConcedentes(
    busca: busca ?? this.busca,
    tipos: tipos ?? this.tipos,
    vigencia: convenio == null ? vigencia : convenio.vigencia,
    semConvenio: convenio?.sem ?? semConvenio,
    uf: local == null ? uf : local.uf,
    cidade: local == null ? cidade : local.cidade,
  );

  bool aceita(ItemConcedente i) {
    final termo = busca.trim().toLowerCase();
    final doc = normalizar(busca).toLowerCase();
    return (tipos.isEmpty || tipos.contains(i.concedente.tipo)) &&
        (vigencia == null || i.vigencias.contains(vigencia)) &&
        (!semConvenio || i.vigencias.isEmpty) &&
        (uf == null || i.concedente.uf == uf) &&
        (cidade == null || i.cidade == cidade) &&
        (termo.isEmpty ||
            i._nomes.contains(termo) ||
            (doc.isNotEmpty && i._documento.contains(doc)));
  }

  /// As concedentes do filtro, na ordem recebida.
  List<Concedente> aplicar(Iterable<ItemConcedente> itens) => [
    for (final i in itens)
      if (aceita(i)) i.concedente,
  ];

  ContagemConcedentes contar(Iterable<ItemConcedente> itens) {
    final semTipos = comTipos(const {});
    final semVigencia = comVigencia(null);
    final semLocal = comUf(null);
    final semCidade = comCidade(null);
    final c = ContagemConcedentes._();
    void soma<K>(Map<K, int> m, K k) => m[k] = (m[k] ?? 0) + 1;
    for (final i in itens) {
      if (semTipos.aceita(i)) {
        c.todosTipos++;
        soma(c.tipos, i.concedente.tipo);
      }
      if (semVigencia.aceita(i)) {
        c.todasVigencias++;
        if (i.vigencias.isEmpty) c.semConvenio++;
        for (final v in i.vigencias) {
          soma(c.vigencias, v);
        }
      }
      if (i.concedente.uf.isNotEmpty && semLocal.aceita(i)) {
        soma(c.ufs, i.concedente.uf);
      }
      if (i.cidade.isNotEmpty && semCidade.aceita(i)) {
        soma(c.cidades, i.cidade);
      }
    }
    return c;
  }
}

/// Quantas concedentes cada opção de filtro traria.
class ContagemConcedentes {
  ContagemConcedentes._();

  int todosTipos = 0;
  final tipos = {for (final t in TipoConcedente.values) t: 0};

  /// A mesma concedente conta em cada situação que os convênios dela têm.
  int todasVigencias = 0;
  final vigencias = {for (final v in Vigencia.values) v: 0};
  int semConvenio = 0;

  /// Só as UFs e cidades com alguma concedente.
  final ufs = <String, int>{};
  final cidades = <String, int>{};
}
