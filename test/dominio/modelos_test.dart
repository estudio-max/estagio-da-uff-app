// Casos portados de tests/test_convenios.py (versão Django).
import 'package:estagios_uff/dominio/documentos.dart';
import 'package:estagios_uff/dominio/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

final hoje = DateTime(2026, 10, 6);

Convenio novoConvenio({
  String numero = 'PR-001/2026',
  Situacao situacao = Situacao.finalizado,
  DateTime? inicio,
  DateTime? fim,
  bool semInicio = false,
  bool semFim = false,
}) => Convenio(
  concedenteId: 'c1',
  concedenteNome: 'Empresa Fictícia Ltda',
  numero: numero,
  situacao: situacao,
  inicioVigencia: semInicio ? null : inicio ?? DateTime(2026),
  fimVigencia: semFim ? null : fim ?? DateTime(2030, 12, 31),
);

void main() {
  group('RN02: vigência derivada', () {
    final casos = <String, (Convenio, Vigencia)>{
      'em tramitação': (
        novoConvenio(situacao: Situacao.emTramitacao),
        Vigencia.emTramitacao,
      ),
      'cancelado': (
        novoConvenio(situacao: Situacao.cancelado),
        Vigencia.cancelado,
      ),
      'início amanhã': (
        novoConvenio(inicio: DateTime(2026, 10, 7)),
        Vigencia.aIniciar,
      ),
      'início hoje': (novoConvenio(inicio: hoje), Vigencia.vigente),
      'fim hoje': (novoConvenio(fim: hoje), Vigencia.vigente),
      'fim ontem': (novoConvenio(fim: DateTime(2026, 10, 5)), Vigencia.vencido),
    };
    casos.forEach((nome, caso) {
      test(nome, () => expect(caso.$1.vigencia(hoje), caso.$2));
    });

    test('a hora do dia não muda a vigência', () {
      final c = novoConvenio(fim: hoje);
      expect(c.vigencia(DateTime(2026, 10, 6, 23, 59)), Vigencia.vigente);
    });
  });

  group('RN07: vigência máxima de 5 anos', () {
    test('somarAnos trata 29 de fevereiro', () {
      expect(somarAnos(DateTime(2028, 2, 29), 5), DateTime(2033, 3));
      expect(somarAnos(DateTime(2026, 9, 8), 5), DateTime(2031, 9, 8));
    });

    test('cinco anos menos um dia é aceito (PR-212/2026)', () {
      final c = novoConvenio(
        inicio: DateTime(2026, 9, 8),
        fim: DateTime(2031, 9, 7),
      );
      expect(c.validar(), isEmpty);
    });

    test('cinco anos completos é rejeitado', () {
      final c = novoConvenio(
        inicio: DateTime(2026, 9, 8),
        fim: DateTime(2031, 9, 8),
      );
      expect(c.validar()['fim_vigencia'], contains('vigência máxima é de 5'));
    });
  });

  group('regras que no Django ficam no banco', () {
    test('fim antes do início é barrado', () {
      final c = novoConvenio(inicio: DateTime(2026, 5), fim: DateTime(2026, 4));
      expect(c.validar().keys, contains('fim_vigencia'));
    });

    for (final (campo, convenio) in [
      ('numero', novoConvenio(numero: '')),
      ('inicio_vigencia', novoConvenio(semInicio: true)),
      ('fim_vigencia', novoConvenio(semFim: true)),
    ]) {
      test('finalizado exige $campo', () {
        expect(convenio.validar().keys, contains(campo));
      });
    }

    test('em tramitação pode ficar sem número e datas', () {
      final c = Convenio(concedenteId: 'c1', concedenteNome: 'X');
      expect(c.validar(), isEmpty);
    });
  });

  group('finalizado_em', () {
    test('a transição para finalizado registra a data', () {
      final c = novoConvenio(situacao: Situacao.emTramitacao)
          .comSituacao(Situacao.finalizado, hoje);
      expect(c.finalizadoEm, hoje);
    });

    test('convênio já finalizado sem data não ganha hoje ao ser editado', () {
      final c = novoConvenio().comSituacao(Situacao.finalizado, hoje);
      expect(c.finalizadoEm, isNull);
    });

    test('sair de finalizado apaga a data', () {
      final c = novoConvenio()
          .copyWith(finalizadoEm: hoje)
          .comSituacao(Situacao.cancelado, hoje);
      expect(c.finalizadoEm, isNull);
    });
  });

  group('Concedente (RN03/RN06)', () {
    Concedente concedente(String documento, TipoConcedente tipo) => Concedente(
      documento: normalizar(documento),
      razaoSocial: 'Empresa Fictícia Ltda',
      tipo: tipo,
      uf: 'RJ',
      cidade: 'Niterói',
    );

    test('documento com máscara é normalizado e validado', () {
      final c = concedente('11.222.333/0001-81', TipoConcedente.privada);
      expect(c.documento, '11222333000181');
      expect(c.validar(), isEmpty);
    });

    test('profissional liberal entra com CPF', () {
      final c = concedente(
        '529.982.247-25',
        TipoConcedente.profissionalLiberal,
      );
      expect(c.validar(), isEmpty);
      expect(c.documentoFormatado, '529.982.247-25');
    });

    test('documento obrigatório e válido no cadastro', () {
      expect(
        concedente('', TipoConcedente.privada).validar().keys,
        contains('documento'),
      );
      expect(
        concedente('11222333000180', TipoConcedente.privada).validar().keys,
        contains('documento'),
      );
    });

    test('nome de exibição prefere o nome fantasia', () {
      final c = Concedente(
        razaoSocial: 'Empresa Fictícia Ltda',
        nomeFantasia: 'Fictícia',
        tipo: TipoConcedente.privada,
        uf: 'RJ',
        cidade: 'Niterói',
      );
      expect(c.nome, 'Fictícia');
    });

    test('nome fantasia abaixo da razão social só quando acrescenta algo', () {
      Concedente com(String razao, String fantasia) => Concedente(
        razaoSocial: razao,
        nomeFantasia: fantasia,
        tipo: TipoConcedente.privada,
        uf: 'RJ',
        cidade: 'Niterói',
      );
      expect(
        com('Empresa Fictícia Ltda', 'Fictícia').fantasiaDistinta,
        'Fictícia',
      );
      expect(com('Empresa Fictícia Ltda', '').fantasiaDistinta, '');
      // A importação das planilhas usa o nome fantasia como razão social
      // quando esta falta: as duas linhas seriam iguais.
      expect(com('Fictícia', ' FICTÍCIA ').fantasiaDistinta, '');
    });
  });

  test('camposAlterados lista só o que mudou', () {
    final antes = novoConvenio();
    final depois = antes.copyWith(numero: 'PR-002/2026', objeto: 'Estágio');
    expect(camposAlterados(antes, depois), ['numero', 'objeto']);
  });

  group('RF05: filtro "vence em"', () {
    test('vigente que vence dentro da faixa entra; fora dela, não', () {
      final perto = novoConvenio(fim: hoje.add(const Duration(days: 20)));
      final longe = novoConvenio(fim: hoje.add(const Duration(days: 700)));
      expect(perto.venceEm(hoje, 30), isTrue);
      expect(longe.venceEm(hoje, 30), isFalse);
      expect(longe.venceEm(hoje, 365), isFalse);
    });

    test(
      'o limite da faixa entra; vencido, tramitando e a iniciar ficam fora',
      () {
        expect(
          novoConvenio(fim: hoje.add(const Duration(days: 30)))
              .venceEm(hoje, 30),
          isTrue,
        );
        expect(
          novoConvenio(
            inicio: DateTime(2020),
            fim: hoje.subtract(const Duration(days: 1)),
          ).venceEm(hoje, 30),
          isFalse,
        );
        expect(
          novoConvenio(
            situacao: Situacao.emTramitacao,
            fim: hoje.add(const Duration(days: 10)),
          ).venceEm(hoje, 30),
          isFalse,
        );
        expect(
          novoConvenio(
            inicio: hoje.add(const Duration(days: 1)),
            fim: hoje.add(const Duration(days: 10)),
          ).venceEm(hoje, 30),
          isFalse,
        );
      },
    );
  });

  // Pedidos da Divisão de 05/12/2026 (REQUIREMENTS §4.4). Não há referência
  // no Django: os casos são deste projeto.
  group('D29: seis tipos de instituição', () {
    test('a lista tem os 6 tipos pedidos, nesta ordem', () {
      expect(TipoConcedente.values.map((t) => t.rotulo), [
        'Instituição Privada',
        'Instituição Pública',
        'Instituição de Ensino',
        'OSCIP/ONG',
        'Profissional Liberal',
        'Integradora',
      ]);
    });

    test('os 9 tipos antigos são convertidos na leitura', () {
      const esperado = {
        'empresa_privada': TipoConcedente.privada,
        'microempresa': TipoConcedente.privada,
        'outros': TipoConcedente.privada,
        'orgao_publico': TipoConcedente.publica,
        'ensino_privada': TipoConcedente.ensino,
        'ensino_publica': TipoConcedente.ensino,
        'ong_oscip': TipoConcedente.ongOscip,
        'profissional_liberal': TipoConcedente.profissionalLiberal,
        'agente_integracao': TipoConcedente.integradora,
      };
      esperado.forEach((antigo, novo) {
        expect(TipoConcedente.de(antigo), novo, reason: antigo);
      });
      expect(TipoConcedente.de('inventado'), TipoConcedente.privada);
      expect(TipoConcedente.de(null), TipoConcedente.privada);
    });

    test('concedente lida com tipo antigo é regravada com o novo', () {
      final c = Concedente.fromMap('c1', {
        'documento': '11222333000181',
        'razao_social': 'Prefeitura Fictícia',
        'tipo': 'orgao_publico',
        'uf': 'RJ',
        'cidade': 'Niterói',
      });
      expect(c.toMap()['tipo'], 'publica');
    });
  });

  group('D31: situações', () {
    test('finalizado aparece como Concluído e guarda o mesmo valor', () {
      expect(Situacao.finalizado.rotulo, 'Concluído');
      expect(Situacao.finalizado.valor, 'finalizado');
      expect(Situacao.values.map((s) => s.rotulo), [
        'Em tramitação',
        'Com pendência',
        'Concluído',
        'Cancelado',
      ]);
    });

    test('com pendência tem vigência própria e não vence nem exige número', () {
      final c = novoConvenio(
        situacao: Situacao.comPendencia,
        numero: '',
        fim: hoje.add(const Duration(days: 10)),
      );
      expect(c.vigencia(hoje), Vigencia.comPendencia);
      expect(c.venceEm(hoje, 30), isFalse);
      expect(c.validar(), isEmpty);
      expect(
        Convenio.fromMap('x', {'situacao': 'com_pendencia'}).situacao,
        Situacao.comPendencia,
      );
    });
  });

  group('PD05/PD06: etapas', () {
    test('as 15 etapas pedidas, na ordem do processo', () {
      expect(TipoEtapa.atuais, hasLength(15));
      expect(TipoEtapa.atuais.first.rotulo, 'Documentação recebida');
      expect(
        TipoEtapa.atuais.last.rotulo,
        'Extrato de Publicação enviado para o Boletim de Serviço',
      );
      expect(TipoEtapa.atuais.any((e) => e.legada), isFalse);
    });

    test('etapa antiga continua legível, mas não é oferecida', () {
      expect(TipoEtapa.de('ratificacao'), TipoEtapa.ratificacao);
      expect(TipoEtapa.ratificacao.legada, isTrue);
      expect(TipoEtapa.atuais, isNot(contains(TipoEtapa.ratificacao)));
    });

    test('a etapa seguinte é sugerida; a última não tem seguinte', () {
      expect(TipoEtapa.documentacaoRecebida.seguinte, TipoEtapa.analise);
      expect(TipoEtapa.extratoEnviadoBs.seguinte, isNull);
      expect(TipoEtapa.ratificacao.seguinte, isNull);
    });

    test('a etapa atual é a de data mais recente', () {
      var c = novoConvenio(situacao: Situacao.emTramitacao);
      c = comEtapaRegistrada(
        c,
        Etapa(tipo: TipoEtapa.analise, data: DateTime(2026, 9, 10)),
      );
      expect(c.etapaAtual, TipoEtapa.analise);
      // Etapa registrada depois, mas com data anterior: não muda a atual.
      c = comEtapaRegistrada(
        c,
        Etapa(tipo: TipoEtapa.documentacaoRecebida, data: DateTime(2026, 9)),
      );
      expect(c.etapaAtual, TipoEtapa.analise);
      // Mesma data: vale a registrada por último.
      c = comEtapaRegistrada(
        c,
        Etapa(
          tipo: TipoEtapa.documentacaoPendencia,
          data: DateTime(2026, 9, 10),
        ),
      );
      expect(c.etapaAtual, TipoEtapa.documentacaoPendencia);
      expect(c.etapaAtualData, DateTime(2026, 9, 10));
      expect(c.toMap()['etapa_atual'], 'documentacao_pendencia');
    });

    test('a cópia da etapa atual não entra no histórico', () {
      final antes = novoConvenio();
      final depois = comEtapaRegistrada(
        antes,
        Etapa(tipo: TipoEtapa.analise, data: DateTime(2026, 9)),
      );
      expect(camposAlterados(antes, depois), isEmpty);
    });
  });

  group('PD01-PD03: campos novos do convênio', () {
    final completo = novoConvenio().copyWith(
      dataAberturaSei: DateTime(2026, 8, 3),
      emailUsuarioExterno: 'rh@ficticia.exemplo.test',
      emailsAdicionais: ['estagio@ficticia.exemplo.test'],
      cursos: ['Direito (Bacharelado) — Niterói'],
      solicitante: 'Coordenação de Direito',
      processoInstituicaoPublica: 'E-12/001/2026',
      numeroInstituicaoPublica: '045/2026',
    );

    test('gravados e lidos de volta', () {
      final lido = Convenio.fromMap('v1', completo.toMap());
      expect(lido.dataAberturaSei, DateTime(2026, 8, 3));
      expect(lido.emailUsuarioExterno, 'rh@ficticia.exemplo.test');
      expect(lido.emailsAdicionais, ['estagio@ficticia.exemplo.test']);
      expect(lido.cursos, ['Direito (Bacharelado) — Niterói']);
      expect(lido.solicitante, 'Coordenação de Direito');
      expect(lido.processoInstituicaoPublica, 'E-12/001/2026');
      expect(lido.numeroInstituicaoPublica, '045/2026');
    });

    test('convênio antigo, sem os campos, é lido com valores vazios', () {
      final lido = Convenio.fromMap(
        'v1',
        novoConvenio().toMap()
          ..remove('cursos')
          ..remove('emails_adicionais'),
      );
      expect(lido.cursos, isEmpty);
      expect(lido.emailsAdicionais, isEmpty);
      expect(camposAlterados(lido, lido.copyWith()), isEmpty);
    });

    test('e-mails com formato inválido são recusados', () {
      expect(
        completo.copyWith(emailUsuarioExterno: 'rh@').validar().keys,
        contains('email_usuario_externo'),
      );
      expect(
        completo
            .copyWith(emailsAdicionais: ['ok@a.br', 'sem-arroba'])
            .validar()['emails_adicionais'],
        contains('sem-arroba'),
      );
      expect(completo.validar(), isEmpty);
    });

    test('mudar a lista de cursos entra no histórico', () {
      expect(
        camposAlterados(completo, completo.copyWith(cursos: ['Medicina'])),
        ['cursos'],
      );
      expect(
        camposAlterados(
          completo,
          completo.copyWith(cursos: [...completo.cursos]),
        ),
        isEmpty,
      );
    });
  });

  test(
    'PD07: concedente é achada por parte do nome, sem acento, ou do CNPJ',
    () {
      const c = Concedente(
        razaoSocial: 'Associação Ômega de Ensino',
        nomeFantasia: 'Ômega',
        documento: '11222333000181',
        tipo: TipoConcedente.ensino,
        uf: 'RJ',
        cidade: 'Niterói',
      );
      expect(c.corresponde('assoc'), isTrue);
      expect(c.corresponde('OMEGA'), isTrue);
      expect(c.corresponde('ensino'), isTrue);
      expect(c.corresponde('11.222'), isTrue);
      expect(c.corresponde('Alfa'), isFalse);
      expect(c.corresponde(''), isTrue);
    },
  );
}
