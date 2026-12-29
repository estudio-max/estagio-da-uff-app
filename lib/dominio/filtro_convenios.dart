/// PD17: os filtros da lista de convênios, que se combinam entre si.
///
/// Cada contagem ignora o próprio grupo e respeita os demais: o número ao lado
/// de uma opção é quantos convênios aparecem ao escolhê-la.
library;

import 'modelos.dart';

/// Um convênio com o que a lista precisa da concedente dele.
class ItemConvenio {
  ItemConvenio(this.convenio, Concedente? concedente, DateTime hoje)
    : tipo = concedente?.tipo,
      vigencia = convenio.vigencia(hoje),
      _texto = [
        concedente?.razaoSocial ?? '',
        concedente?.nomeFantasia ?? '',
        convenio.concedenteNome,
        convenio.numero,
        convenio.processoSei,
      ].join('\n').toLowerCase();

  final Convenio convenio;

  /// Nulo quando a concedente não pôde ser lida: só aparece sem filtro de tipo.
  final TipoConcedente? tipo;
  final Vigencia vigencia;
  final String _texto;
}

/// Faixa de dias até o vencimento, com as duas pontas incluídas. Sem [max],
/// vale de [min] em diante; [min] 0 é hoje.
class FaixaDias {
  const FaixaDias({this.min = 0, this.max});

  const FaixaDias.ate(int dias) : this(max: dias);

  /// Dos dois campos da tela; nulo quando não limitam nada.
  static FaixaDias? de(int? min, int? max) => (min ?? 0) == 0 && max == null
      ? null
      : FaixaDias(min: min ?? 0, max: max);

  final int min;
  final int? max;

  /// "De" maior que "até": nenhum convênio cabe, e a tela avisa.
  bool get invertida => max != null && min > max!;

  /// Só os vigentes vencem (RF05), como em [Convenio.venceEm].
  bool contem(Convenio c, DateTime hoje) {
    final fim = c.fimVigencia;
    if (fim == null || c.vigencia(hoje) != Vigencia.vigente) return false;
    // Em UTC, para o horário de verão não encurtar um dia.
    final dias = DateTime.utc(
      fim.year,
      fim.month,
      fim.day,
    ).difference(DateTime.utc(hoje.year, hoje.month, hoje.day)).inDays;
    return dias >= min && (max == null || dias <= max!);
  }

  @override
  bool operator ==(Object other) =>
      other is FaixaDias && other.min == min && other.max == max;

  @override
  int get hashCode => Object.hash(min, max);
}

class FiltroConvenios {
  const FiltroConvenios({
    this.busca = '',
    this.vigencia,
    this.venceEm,
    this.tipos = const {},
    this.comAvisos = false,
  });

  final String busca;
  final Vigencia? vigencia;

  /// RF05: só os vigentes que vencem nessa faixa de dias.
  final FaixaDias? venceEm;

  /// Vazio = todos os tipos; com mais de um, vale qualquer um deles.
  final Set<TipoConcedente> tipos;

  /// PD12: só os convênios com aviso da importação ainda não resolvido.
  final bool comAvisos;

  /// Se há algo a limpar.
  bool get ativo =>
      busca.trim().isNotEmpty ||
      vigencia != null ||
      venceEm != null ||
      tipos.isNotEmpty ||
      comAvisos;

  FiltroConvenios comBusca(String v) => _copia(busca: v);

  FiltroConvenios comTipos(Set<TipoConcedente> v) => _copia(tipos: v);

  /// Liga ou desliga um tipo, sem mexer nos outros.
  FiltroConvenios alternarTipo(TipoConcedente t) =>
      comTipos(tipos.contains(t) ? ({...tipos}..remove(t)) : {...tipos, t});

  FiltroConvenios soComAvisos(bool v) => _copia(comAvisos: v);

  FiltroConvenios comVigencia(Vigencia? v) => comPrazo(v, venceEm);

  FiltroConvenios comVenceEm(FaixaDias? v) => comPrazo(vigencia, v);

  /// Troca a situação e o prazo de uma vez (os quadros do resumo).
  FiltroConvenios comPrazo(Vigencia? vigencia, FaixaDias? venceEm) =>
      FiltroConvenios(
        busca: busca,
        vigencia: vigencia,
        venceEm: venceEm,
        tipos: tipos,
        comAvisos: comAvisos,
      );

  FiltroConvenios _copia({
    String? busca,
    Set<TipoConcedente>? tipos,
    bool? comAvisos,
  }) => FiltroConvenios(
    busca: busca ?? this.busca,
    vigencia: vigencia,
    venceEm: venceEm,
    tipos: tipos ?? this.tipos,
    comAvisos: comAvisos ?? this.comAvisos,
  );

  bool aceita(ItemConvenio i, DateTime hoje) {
    final termo = busca.trim().toLowerCase();
    return (vigencia == null || i.vigencia == vigencia) &&
        (venceEm == null || venceEm!.contem(i.convenio, hoje)) &&
        (tipos.isEmpty || tipos.contains(i.tipo)) &&
        (!comAvisos || i.convenio.avisosImportacao.isNotEmpty) &&
        (termo.isEmpty || i._texto.contains(termo));
  }

  /// Os convênios do filtro, já na ordem da lista: do início mais recente ao
  /// mais antigo; com "vence em", primeiro o que vence antes; nos vencidos,
  /// primeiro o que venceu por último.
  List<Convenio> aplicar(Iterable<ItemConvenio> itens, DateTime hoje) {
    final lista = [
      for (final i in itens)
        if (aceita(i, hoje)) i.convenio,
    ];
    final antigo = DateTime(1900);
    DateTime inicio(Convenio c) => c.inicioVigencia ?? antigo;
    DateTime fim(Convenio c) => c.fimVigencia ?? antigo;
    return lista..sort(
      venceEm != null
          ? (a, b) => fim(a).compareTo(fim(b))
          : vigencia == Vigencia.vencido
          ? (a, b) => fim(b).compareTo(fim(a))
          : (a, b) => inicio(b).compareTo(inicio(a)),
    );
  }

  ContagemFiltros contar(Iterable<ItemConvenio> itens, DateTime hoje) {
    final semVigencia = comVigencia(null);
    final semVenceEm = comVenceEm(null);
    final semPrazo = comPrazo(null, null);
    final semTipos = comTipos(const {});
    final semAvisos = soComAvisos(false);
    final c = ContagemFiltros._();
    for (final i in itens) {
      if (semVigencia.aceita(i, hoje)) {
        c.todasVigencias++;
        c.vigencias[i.vigencia] = c.vigencias[i.vigencia]! + 1;
      }
      if (semVenceEm.aceita(i, hoje)) {
        for (final dias in faixasVencimento) {
          if (i.convenio.venceEm(hoje, dias)) {
            c.venceEm[dias] = c.venceEm[dias]! + 1;
          }
        }
      }
      if (semPrazo.aceita(i, hoje)) {
        c.resumo[i.vigencia] = c.resumo[i.vigencia]! + 1;
        if (i.convenio.venceEm(hoje, faixasVencimento.first)) {
          c.resumoVencendo++;
        }
      }
      if (semTipos.aceita(i, hoje)) {
        c.todosTipos++;
        final t = i.tipo;
        if (t != null) c.tipos[t] = c.tipos[t]! + 1;
      }
      if (i.convenio.avisosImportacao.isNotEmpty) {
        c.haAvisos = true;
        if (semAvisos.aceita(i, hoje)) c.comAvisos++;
      }
    }
    return c;
  }
}

/// Quantos convênios cada opção de filtro traria.
class ContagemFiltros {
  ContagemFiltros._();

  int todasVigencias = 0;
  final vigencias = {for (final v in Vigencia.values) v: 0};
  final venceEm = {for (final d in faixasVencimento) d: 0};
  int todosTipos = 0;
  final tipos = {for (final t in TipoConcedente.values) t: 0};
  int comAvisos = 0;

  /// Se algum convênio tem aviso, mesmo fora dos filtros: o botão continua à
  /// vista enquanto houver o que revisar.
  bool haAvisos = false;

  /// Os quadros do alto trocam situação e prazo juntos: ignoram os dois.
  final resumo = {for (final v in Vigencia.values) v: 0};
  int resumoVencendo = 0;
}
