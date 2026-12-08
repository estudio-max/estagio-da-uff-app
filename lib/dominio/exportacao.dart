/// PD08: exporta os convênios para planilha (CSV que o Excel abre direto).
/// As colunas seguem a planilha "esqueleto" da Divisão (05/12/2026), mais a
/// situação, a vigência e a etapa atual.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'modelos.dart';

const colunasExportacao = [
  'Solicitante',
  'E-mail do usuário externo',
  'Nº do processo na instituição pública',
  'Nº do processo SEI',
  'Data de abertura no SEI',
  'Nº do convênio na instituição pública',
  'Nº do convênio',
  'Razão Social',
  'Nome Fantasia',
  'CPF/CNPJ',
  'Data de início',
  'Data de término',
  'Tipo',
  'Cidade',
  'UF',
  'Ramo de atividade',
  'Objeto',
  'Nº Resolução CEPEX',
  'Cursos',
  'E-mails adicionais',
  'Situação',
  'Vigência',
  'Etapa atual',
];

/// O CSV com uma linha por convênio, na ordem recebida. Usa `;` porque o
/// Excel em português espera esse separador.
String conveniosCsv(
  List<Convenio> convenios,
  Map<String, Concedente> concedentes,
  DateTime hoje,
) {
  String data(DateTime? d) => d == null ? '' : dataBr(d);
  final linhas = [
    colunasExportacao,
    for (final c in convenios)
      () {
        final k = concedentes[c.concedenteId];
        return [
          c.solicitante,
          c.emailUsuarioExterno,
          c.processoInstituicaoPublica,
          c.processoSei,
          data(c.dataAberturaSei),
          c.numeroInstituicaoPublica,
          c.numero,
          k?.razaoSocial ?? c.concedenteNome,
          k?.nomeFantasia ?? '',
          k?.documentoFormatado ?? '',
          data(c.inicioVigencia),
          data(c.fimVigencia),
          k?.tipo.rotulo ?? '',
          k?.cidade ?? '',
          k?.uf ?? '',
          k?.ramoAtividade ?? '',
          c.objeto,
          c.resolucaoCep,
          c.cursos.join('; '),
          c.emailsAdicionais.join('; '),
          c.situacao.rotulo,
          c.vigencia(hoje).rotulo,
          c.etapaAtual?.rotulo ?? '',
        ];
      }(),
  ];
  return '${linhas.map((l) => l.map(_celula).join(';')).join('\r\n')}\r\n';
}

String _celula(String v) =>
    RegExp(r'[;"\r\n]').hasMatch(v) ? '"${v.replaceAll('"', '""')}"' : v;

/// UTF-8 com BOM, para o Excel reconhecer os acentos.
Uint8List bytesCsv(String csv) =>
    Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(csv)]);

/// Nome do arquivo exportado, com a data do dia.
String nomeArquivoExportacao(DateTime hoje) => 'convenios-${dataIso(hoje)}.csv';

/// Grava um arquivo escolhido pelo usuário (na web, baixa).
typedef SalvarArquivo = Future<void> Function(String nome, Uint8List bytes);
