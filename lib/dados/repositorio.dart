import '../dominio/modelos.dart';

/// Erro de regra de negócio, com a mensagem por campo para o formulário.
class ErroNegocio implements Exception {
  const ErroNegocio(this.campos);

  final Map<String, String> campos;

  @override
  String toString() => campos.values.join(' ');
}

/// PD15: só a última etapa pode ser excluída.
const erroNaoEUltimaEtapa = ErroNegocio({
  'etapa': 'Só a última etapa pode ser excluída, e esta não é mais a última.',
});

abstract class Repositorio {
  Stream<List<Concedente>> concedentes();
  Stream<List<Convenio>> convenios();
  Stream<Convenio?> convenio(String id);
  Stream<List<Etapa>> etapas(String convenioId);
  Stream<List<RegistroHistorico>> historico(String convenioId);

  /// RF05: avisos de vencimento enviados, do mais recente ao mais antigo.
  Stream<List<AlertaEnviado>> alertas(String convenioId);

  /// RN03: documento único. Devolve o id.
  Future<String> salvarConcedente(Concedente concedente);

  /// Valida, grava e acrescenta ao histórico (RF08). Devolve o id.
  Future<String> salvarConvenio(Convenio convenio, {Convenio? anterior});

  Future<void> adicionarEtapa(String convenioId, Etapa etapa);

  /// PD15: apaga a última etapa, registrada por engano, e registra a exclusão
  /// no histórico (RF08). Se ela não for mais a última, lança [ErroNegocio].
  Future<void> excluirEtapa(String convenioId, Etapa etapa);

  /// PD12: marca como resolvidos os avisos da importação e registra no
  /// histórico (RF08).
  Future<void> resolverAvisos(String convenioId);

  /// PD06: preenche a cópia da etapa atual nos convênios que têm etapas mas
  /// ainda não têm a cópia (etapas registradas antes de 08/12/2026). Devolve
  /// quantos convênios foram preenchidos.
  Future<int> preencherEtapasAtuais();
}
