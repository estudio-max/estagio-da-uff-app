// PD08: exportação da lista de convênios para planilha (pedido da Divisão de
// 05/12/2026; sem referência no Django).
import 'dart:convert';

import 'package:estagios_uff/dominio/exportacao.dart';
import 'package:estagios_uff/dominio/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final hoje = DateTime(2026, 12, 5);
  const empresa = Concedente(
    id: 'c1',
    documento: '11222333000181',
    razaoSocial: 'Empresa Fictícia; Filial "Centro"',
    nomeFantasia: 'Fictícia',
    tipo: TipoConcedente.privada,
    uf: 'RJ',
    cidade: 'Niterói',
    ramoAtividade: 'Software',
  );
  final convenio = Convenio(
    concedenteId: 'c1',
    concedenteNome: 'Fictícia',
    numero: 'PR-001/2026',
    processoSei: '23069.000001/2026-00',
    situacao: Situacao.finalizado,
    inicioVigencia: DateTime(2026),
    fimVigencia: DateTime(2030),
    cursos: const ['Direito (Bacharelado) — Niterói', 'Medicina'],
    etapaAtual: TipoEtapa.extratoEnviadoBs,
  );

  List<List<String>> linhas(String csv) => [
    for (final l in csv.trim().split('\r\n')) l.split(';'),
  ];

  test('cabeçalho na ordem da planilha esqueleto, mais situação e etapa', () {
    final csv = conveniosCsv(const [], const {}, hoje);
    expect(linhas(csv).single.take(10), [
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
    ]);
    expect(linhas(csv).single.last, 'Etapa atual');
  });

  test('uma linha por convênio, com os dados da concedente e as datas', () {
    final csv = conveniosCsv([convenio], {'c1': empresa}, hoje);
    expect(csv, contains('PR-001/2026'));
    expect(csv, contains('11.222.333/0001-81'));
    expect(
      csv,
      contains('01/01/2026;01/01/2030;Instituição Privada;Niterói;RJ'),
    );
    expect(csv, contains('Direito (Bacharelado) — Niterói; Medicina'));
    expect(csv, contains('Concluído;Vigente;Extrato de Publicação'));
  });

  test('texto com ponto e vírgula ou aspas vai entre aspas', () {
    final csv = conveniosCsv([convenio], {'c1': empresa}, hoje);
    expect(csv, contains('"Empresa Fictícia; Filial ""Centro"""'));
  });

  test('arquivo em UTF-8 com BOM, para o Excel ler os acentos', () {
    final bytes = bytesCsv('Situação\r\n');
    expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
    expect(utf8.decode(bytes.skip(3).toList()), 'Situação\r\n');
    expect(nomeArquivoExportacao(hoje), 'convenios-2026-12-05.csv');
  });
}
