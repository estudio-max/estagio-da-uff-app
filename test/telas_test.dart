import 'dart:convert';

import 'package:estagios_uff/auth/login_page.dart';
import 'package:estagios_uff/dados/repositorio.dart';
import 'package:estagios_uff/dominio/modelos.dart';
import 'package:estagios_uff/telas/comum.dart';
import 'package:estagios_uff/telas/concedentes.dart';
import 'package:estagios_uff/telas/convenio_detalhe.dart';
import 'package:estagios_uff/telas/convenios.dart';
import 'package:estagios_uff/telas/convenio_form.dart';
import 'package:estagios_uff/telas/tema.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repositorio_em_memoria.dart';

final hoje = DateTime(2026, 10, 6);

const empresa = Concedente(
  id: 'c1',
  documento: '11222333000181',
  razaoSocial: 'Empresa Fictícia Ltda',
  nomeFantasia: 'Fictícia',
  tipo: TipoConcedente.privada,
  uf: 'RJ',
  cidade: 'Niterói',
);

Convenio convenio(String id, String numero, DateTime ini, DateTime fim) =>
    Convenio(
      id: id,
      concedenteId: 'c1',
      concedenteNome: 'Fictícia',
      numero: numero,
      situacao: Situacao.finalizado,
      inicioVigencia: ini,
      fimVigencia: fim,
    );

Future<void> abrir(WidgetTester tester, Widget tela) async {
  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: tela));
  await tester.pumpAndSettle();
}

/// Abre a tela por uma rota (como no app), para o `pop` ao salvar funcionar.
Future<void> abrirEmRota(WidgetTester tester, Widget tela) async {
  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => tela)),
            child: const Text('abrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
}

/// PD07: escolhe a concedente digitando no campo de busca.
Future<void> escolherConcedente(WidgetTester tester, String termo) async {
  await tester.enterText(find.widgetWithText(TextField, 'Concedente'), termo);
  await tester.pumpAndSettle();
  await tester.tap(find.textContaining(' · ').last);
  await tester.pumpAndSettle();
}

const prefeitura = Concedente(
  id: 'c2',
  documento: '33044555000102',
  razaoSocial: 'Prefeitura Municipal Fictícia',
  tipo: TipoConcedente.publica,
  uf: 'RJ',
  cidade: 'Gama',
);

void main() {
  group('lista de convênios', () {
    final repo = RepositorioEmMemoria(
      concedentes: [empresa],
      convenios: [
        convenio('1', 'PR-001/2026', DateTime(2026), DateTime(2030)),
        convenio('2', 'PR-002/2021', DateTime(2021), DateTime(2025)),
        convenio('3', 'PR-003/2027', DateTime(2027), DateTime(2031, 12)),
      ],
    );

    testWidgets('mostra a vigência derivada (RN02)', (tester) async {
      await abrir(
        tester,
        Scaffold(
          body: ConveniosPage(repo: repo, agora: () => hoje),
        ),
      );
      expect(find.text('Vigente'), findsWidgets);
      expect(find.text('Vencido'), findsWidgets);
      expect(find.text('A iniciar'), findsWidgets);
    });

    testWidgets('o filtro de vigência e a busca por número funcionam', (
      tester,
    ) async {
      await abrir(
        tester,
        Scaffold(
          body: ConveniosPage(repo: repo, agora: () => hoje),
        ),
      );
      final vencido = find.widgetWithText(ChoiceChip, 'Vencido');
      await tester.ensureVisible(vencido);
      await tester.tap(vencido);
      await tester.pumpAndSettle();
      expect(find.text('PR-002/2021 · até 01/01/2025'), findsOneWidget);
      expect(find.textContaining('PR-001'), findsNothing);

      final todos = find.widgetWithText(ChoiceChip, 'Todos');
      await tester.ensureVisible(todos);
      await tester.tap(todos);
      await tester.enterText(find.byType(TextField).first, 'PR-003');
      await tester.pumpAndSettle();
      expect(find.textContaining('PR-003/2027'), findsOneWidget);
      expect(find.textContaining('PR-001'), findsNothing);
    });
  });

  group('páginas de 50, como a página pública', () {
    Future<void> rolarAte(WidgetTester tester, Finder alvo) =>
        tester.scrollUntilVisible(
          alvo,
          400,
          scrollable: find.byType(Scrollable).first,
        );

    testWidgets('a lista de convênios mostra 50 por página', (tester) async {
      // Do mais novo (PR-119) ao mais antigo (PR-000), pelo início.
      final repo = RepositorioEmMemoria(
        concedentes: [empresa],
        convenios: [
          for (var i = 0; i < 120; i++)
            convenio(
              '$i',
              'PR-${i.toString().padLeft(3, '0')}',
              DateTime(2020).add(Duration(days: i)),
              DateTime(2030),
            ),
        ],
      );
      List<int>? exportado;
      await abrir(
        tester,
        Scaffold(
          body: ConveniosPage(
            repo: repo,
            agora: () => hoje,
            salvarArquivo: (_, b) async => exportado = b,
          ),
        ),
      );
      expect(find.textContaining('PR-119 ·'), findsOneWidget);
      await rolarAte(tester, find.text('Página 1 de 3'));
      expect(find.text('120 convênios'), findsOneWidget);
      expect(find.textContaining('PR-070 ·'), findsOneWidget);
      expect(find.textContaining('PR-069 ·'), findsNothing);
      expect(find.text('← Anterior'), findsNothing);

      await tester.ensureVisible(find.text('Próxima →'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Próxima →'));
      await tester.pumpAndSettle();
      expect(find.textContaining('PR-069 ·'), findsOneWidget);
      await rolarAte(tester, find.text('Página 2 de 3'));
      expect(find.text('← Anterior'), findsOneWidget);

      final busca = find.byType(TextField).first;
      await tester.scrollUntilVisible(
        find.text('Exportar planilha'),
        -400,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Exportar planilha'));
      await tester.pumpAndSettle();
      // Na página 2, a planilha leva a lista toda, não só a página.
      await tester.tap(find.text('Exportar planilha'));
      await tester.pumpAndSettle();
      final csv = utf8.decode(exportado!, allowMalformed: true);
      expect(csv, contains('PR-000'));
      expect(csv, contains('PR-119'));

      // A busca volta à primeira página.
      await tester.enterText(busca, 'PR-0');
      await tester.pumpAndSettle();
      expect(find.textContaining('PR-099 ·'), findsOneWidget);
      await rolarAte(tester, find.text('Página 1 de 2'));
      expect(find.text('100 convênios'), findsOneWidget);
    });

    testWidgets('a lista de concedentes mostra 50 por página', (tester) async {
      final repo = RepositorioEmMemoria(
        concedentes: [
          for (var i = 0; i < 60; i++)
            Concedente(
              id: 'k$i',
              documento: '',
              razaoSocial: 'Concedente ${i.toString().padLeft(2, '0')}',
              nomeFantasia: '',
              tipo: TipoConcedente.privada,
              uf: 'RJ',
              cidade: 'Niterói',
            ),
        ],
      );
      await abrir(tester, Scaffold(body: ConcedentesPage(repo: repo)));
      await tester.scrollUntilVisible(
        find.text('Página 1 de 2'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Concedente 49'), findsOneWidget);
      expect(find.text('Concedente 50'), findsNothing);

      await tester.ensureVisible(find.text('Próxima →'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Próxima →'));
      await tester.pumpAndSettle();
      expect(find.text('Concedente 50'), findsOneWidget);
      expect(find.text('Concedente 59'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Página 2 de 2'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
    });
  });

  group('razão social e nome fantasia', () {
    final semFantasia = Concedente(
      id: 'c2',
      documento: '11444777000161',
      razaoSocial: 'Outra Fictícia S.A.',
      tipo: TipoConcedente.privada,
      uf: 'RJ',
      cidade: 'Niterói',
    );
    RepositorioEmMemoria repoComDuas() => RepositorioEmMemoria(
      concedentes: [empresa, semFantasia],
      convenios: [
        convenio('1', 'PR-001/2026', DateTime(2026), DateTime(2030)),
        convenio(
          '2',
          'PR-002/2026',
          DateTime(2026),
          DateTime(2030),
        ).copyWith(concedenteId: 'c2', concedenteNome: 'Outra Fictícia S.A.'),
      ],
    );

    /// O nome fantasia aparece logo abaixo da razão social, no mesmo bloco.
    void expectFantasiaAbaixo(
      WidgetTester tester,
      String razao,
      String fantasia,
    ) {
      final r = find.text(razao);
      final f = find.text(fantasia);
      expect(r, findsOneWidget);
      expect(f, findsOneWidget);
      expect(
        find.ancestor(of: f, matching: find.byType(NomeConcedente)),
        findsOneWidget,
      );
      expect(tester.getTopLeft(f).dy, greaterThan(tester.getTopLeft(r).dy));
    }

    testWidgets('a lista de convênios mostra as duas e busca pelas duas', (
      tester,
    ) async {
      await abrir(
        tester,
        Scaffold(
          body: ConveniosPage(repo: repoComDuas(), agora: () => hoje),
        ),
      );
      expectFantasiaAbaixo(tester, 'Empresa Fictícia Ltda', 'Fictícia');
      // Sem nome fantasia, só a razão social.
      expect(find.text('Outra Fictícia S.A.'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'ltda');
      await tester.pumpAndSettle();
      expect(find.textContaining('PR-001/2026'), findsOneWidget);
      expect(find.textContaining('PR-002/2026'), findsNothing);
    });

    testWidgets('sem a concedente, a lista usa o nome copiado no convênio', (
      tester,
    ) async {
      await abrir(
        tester,
        Scaffold(
          body: ConveniosPage(
            repo: RepositorioEmMemoria(
              convenios: [
                convenio('1', 'PR-001/2026', DateTime(2026), DateTime(2030)),
              ],
            ),
            agora: () => hoje,
          ),
        ),
      );
      expect(find.text('Fictícia'), findsOneWidget);
    });

    testWidgets('a lista de concedentes mostra as duas', (tester) async {
      await abrir(tester, Scaffold(body: ConcedentesPage(repo: repoComDuas())));
      expectFantasiaAbaixo(tester, 'Empresa Fictícia Ltda', 'Fictícia');
      expect(find.text('Outra Fictícia S.A.'), findsOneWidget);
    });

    testWidgets('o detalhe do convênio mostra as duas', (tester) async {
      await abrir(
        tester,
        ConvenioDetalhe(repo: repoComDuas(), id: '1', agora: () => hoje),
      );
      expectFantasiaAbaixo(tester, 'Empresa Fictícia Ltda', 'Fictícia');
    });
  });

  group('concedentes', () {
    testWidgets('CNPJ inválido mostra o erro e não salva (RN03)', (
      tester,
    ) async {
      final repo = RepositorioEmMemoria();
      await abrir(tester, ConcedenteForm(repo: repo));
      await tester.enterText(
        find.widgetWithText(TextField, 'CPF ou CNPJ'),
        '11.222.333/0001-80',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Razão social / nome'),
        'X',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Cidade'),
        'Niterói',
      );
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(find.text('CPF ou CNPJ inválido.'), findsOneWidget);
      expect(await repo.concedentes().first, isEmpty);
    });

    Future<void> preencherEsalvar(WidgetTester tester) async {
      await tester.enterText(
        find.widgetWithText(TextField, 'CPF ou CNPJ'),
        '11.222.333/0001-81',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Razão social / nome'),
        'Empresa Fictícia Ltda',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Cidade'),
        'Niterói',
      );
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
    }

    testWidgets('cadastra com máscara e grava o documento normalizado', (
      tester,
    ) async {
      final repo = RepositorioEmMemoria();
      await abrirEmRota(tester, ConcedenteForm(repo: repo));
      await preencherEsalvar(tester);
      expect(find.text('Concedente salva.'), findsOneWidget);
      expect(
        (await repo.concedentes().first).single.documento,
        '11222333000181',
      );
    });

    testWidgets('barra o documento duplicado (RN03)', (tester) async {
      final repo = RepositorioEmMemoria(concedentes: [empresa]);
      await abrirEmRota(tester, ConcedenteForm(repo: repo));
      await preencherEsalvar(tester);
      expect(
        find.text('Já existe concedente com este CPF/CNPJ.'),
        findsOneWidget,
      );
      expect(await repo.concedentes().first, hasLength(1));
    });
  });

  group('cadastro de convênio', () {
    testWidgets('finalizado sem número e datas mostra o erro', (tester) async {
      final repo = RepositorioEmMemoria(concedentes: [empresa]);
      await abrirEmRota(tester, ConvenioForm(repo: repo));
      await escolherConcedente(tester, 'fict');
      await tester.tap(
        find.widgetWithText(DropdownButtonFormField<Situacao>, 'Situação'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Concluído').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(
        find.text('Concluído exige número e datas de vigência.'),
        findsWidgets,
      );
      expect(await repo.convenios().first, isEmpty);
    });

    testWidgets('em tramitação salva e entra no histórico (RF08)', (
      tester,
    ) async {
      final repo = RepositorioEmMemoria(concedentes: [empresa]);
      await abrirEmRota(tester, ConvenioForm(repo: repo));
      await escolherConcedente(tester, 'fict');
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      final salvo = (await repo.convenios().first).single;
      expect(salvo.situacao, Situacao.emTramitacao);
      expect(salvo.concedenteNome, 'Fictícia');
      final historico = await repo.historico(salvo.id!).first;
      expect(historico.single.acao, 'criado');
    });
  });

  testWidgets('histórico mostra a importação do Drupal (RF07, RF08)', (
    tester,
  ) async {
    final repo =
        RepositorioEmMemoria(
            concedentes: [empresa],
            convenios: [
              convenio('drupal-1', 'PR-1/2026', DateTime(2026), DateTime(2030)),
            ],
          )
          ..registrarHistorico(
            'drupal-1',
            RegistroHistorico(por: 'ana', em: hoje, acao: 'importado'),
          )
          ..registrarHistorico(
            'drupal-1',
            RegistroHistorico(
              por: 'ana',
              em: hoje,
              acao: 'reimportado',
              campos: const ['fim_vigencia'],
            ),
          );
    await abrir(
      tester,
      ConvenioDetalhe(repo: repo, id: 'drupal-1', agora: () => hoje),
    );
    await tester.scrollUntilVisible(
      find.textContaining('importou do estagio.uff.br'),
      200,
    );
    expect(find.textContaining('importou do estagio.uff.br'), findsOneWidget);
    expect(
      find.textContaining('pela importação do Drupal: fim da vigência'),
      findsOneWidget,
    );
  });

  testWidgets('botão copia só o número do processo SEI', (tester) async {
    String? copiado;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copiado = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final repo = RepositorioEmMemoria(
      concedentes: [empresa],
      convenios: [
        const Convenio(
          id: 's-1',
          concedenteId: 'c1',
          concedenteNome: 'Fictícia',
          numero: 'PU-04/2026',
          processoSei: '23069.158627/2026-15',
        ),
      ],
    );
    await abrir(
      tester,
      ConvenioDetalhe(repo: repo, id: 's-1', agora: () => hoje),
    );
    await tester.tap(find.byTooltip('Copiar número do processo SEI'));
    await tester.pumpAndSettle();
    expect(copiado, '23069.158627/2026-15');
    expect(find.text('Número do processo SEI copiado.'), findsOneWidget);

    // PD16: a razão social, sem o nome fantasia.
    await tester.tap(find.byTooltip('Copiar razão social'));
    await tester.pumpAndSettle();
    expect(copiado, 'Empresa Fictícia Ltda');
    expect(find.text('Razão social copiada.'), findsOneWidget);
  });

  testWidgets('PD15: exclui etapa com confirmação e registra no histórico', (
    tester,
  ) async {
    final repo = RepositorioEmMemoria(
      concedentes: [empresa],
      convenios: [convenio('x', 'PR-001/2026', DateTime(2026), DateTime(2030))],
    );
    await repo.adicionarEtapa(
      'x',
      Etapa(tipo: TipoEtapa.despachoChefia, data: DateTime(2026, 9, 28)),
    );
    await repo.adicionarEtapa(
      'x',
      Etapa(tipo: TipoEtapa.despachoProReitora, data: DateTime(2026, 9, 29)),
    );
    await abrir(
      tester,
      ConvenioDetalhe(repo: repo, id: 'x', agora: () => hoje),
    );
    final lixeira = find.byTooltip('Excluir etapa');
    // Só a última etapa tem a lixeira, em vermelho.
    expect(lixeira, findsOneWidget);
    expect(
      tester.widget<Icon>(find.byIcon(Icons.delete_outline)).color,
      Cores.perigo,
    );

    await tester.ensureVisible(lixeira);
    await tester.tap(lixeira);
    await tester.pumpAndSettle();
    expect(find.textContaining('de 29/09/2026, sai do'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Despacho assinado pela Pró-reitora'), findsOneWidget);

    await tester.tap(lixeira);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();
    expect(find.text('Despacho assinado pela Pró-reitora'), findsNothing);
    // A lixeira passa para a etapa anterior, que agora é a última.
    expect(lixeira, findsOneWidget);
    final c = await repo.convenio('x').first;
    expect(c!.etapaAtual, TipoEtapa.despachoChefia);
    expect(c.etapaAtualData, DateTime(2026, 9, 28));
    final texto = find.textContaining(
      'excluiu a etapa Despacho assinado pela Pró-reitora',
    );
    await tester.scrollUntilVisible(texto, 200);
    expect(texto, findsOneWidget);
  });

  test('PD15: excluir etapa que não é a última é recusado', () async {
    final repo = RepositorioEmMemoria(
      concedentes: [empresa],
      convenios: [convenio('x', 'PR-001/2026', DateTime(2026), DateTime(2030))],
    );
    for (final (tipo, dia) in [
      (TipoEtapa.analise, 1),
      (TipoEtapa.termoPreparado, 2),
    ]) {
      await repo.adicionarEtapa(
        'x',
        Etapa(tipo: tipo, data: DateTime(2026, 9, dia)),
      );
    }
    final etapas = await repo.etapas('x').first;
    await expectLater(
      repo.excluirEtapa('x', etapas.first),
      throwsA(isA<ErroNegocio>()),
    );
    expect(await repo.etapas('x').first, hasLength(2));
  });

  testWidgets('histórico mostra a importação das planilhas (RF07, D28)', (
    tester,
  ) async {
    final repo =
        RepositorioEmMemoria(
            concedentes: [empresa],
            convenios: [
              convenio('p-1', 'PR-1/2026', DateTime(2026), DateTime(2030)),
            ],
          )
          ..registrarHistorico(
            'p-1',
            RegistroHistorico(por: 'ana', em: hoje, acao: 'importado_planilha'),
          )
          ..registrarHistorico(
            'p-1',
            RegistroHistorico(
              por: 'ana',
              em: hoje,
              acao: 'reimportado_planilha',
              campos: const ['situacao'],
            ),
          );
    await abrir(
      tester,
      ConvenioDetalhe(repo: repo, id: 'p-1', agora: () => hoje),
    );
    await tester.scrollUntilVisible(
      find.textContaining('importou das planilhas da Divisão'),
      200,
    );
    expect(
      find.textContaining('importou das planilhas da Divisão'),
      findsOneWidget,
    );
    expect(
      find.textContaining('pela importação das planilhas: situação'),
      findsOneWidget,
    );
    expect(find.textContaining('Drupal'), findsNothing);
  });

  testWidgets('login com falha mostra erro', (tester) async {
    await abrir(
      tester,
      LoginPage(onEntrar: (_, _) async => throw Exception('x')),
    );
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('E-mail ou senha inválidos.'), findsOneWidget);
  });

  // Porta de test_painel_filtra_por_vencimento_e_mostra_alertas (Django).
  testWidgets('RF05: filtra por vencimento e mostra os alertas enviados', (
    tester,
  ) async {
    final fimPerto = hoje.add(const Duration(days: 20));
    final repo =
        RepositorioEmMemoria(
          concedentes: [empresa],
          convenios: [
            convenio(
              'perto',
              'PR-PERTO/2026',
              hoje.subtract(const Duration(days: 700)),
              fimPerto,
            ),
            convenio(
              'longe',
              'PR-LONGE/2026',
              hoje.subtract(const Duration(days: 10)),
              hoje.add(const Duration(days: 700)),
            ),
          ],
        )..registrarAlerta(
          'perto',
          AlertaEnviado(
            antecedenciaDias: 30,
            fimVigencia: fimPerto,
            enviadoEm: hoje,
          ),
        );
    await abrir(
      tester,
      Scaffold(
        body: ConveniosPage(repo: repo, agora: () => hoje),
      ),
    );
    expect(find.textContaining('PR-LONGE/2026'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('vencimento-até')), '30');
    await tester.pumpAndSettle();
    expect(find.textContaining('PR-PERTO/2026'), findsOneWidget);
    expect(find.textContaining('PR-LONGE/2026'), findsNothing);

    await tester.tap(find.textContaining('PR-PERTO/2026'));
    await tester.pumpAndSettle();
    expect(find.text('Alertas de vencimento enviados'), findsOneWidget);
    expect(
      find.text('Aviso de 30 dias (vencimento em 26/10/2026)'),
      findsOneWidget,
    );
    expect(find.text('Enviado em 06/10/2026'), findsOneWidget);
  });

  group('PD17: filtro por tipo de instituição', () {
    Convenio da(Concedente k, String numero, int fimEmDias) => convenio(
      numero,
      numero,
      DateTime(2022),
      hoje.add(Duration(days: fimEmDias)),
    ).copyWith(concedenteId: k.id, concedenteNome: k.razaoSocial);

    testWidgets('combina com vencidos e com os que vencem em 30 dias; a '
        'planilha acompanha', (tester) async {
      List<int>? exportado;
      await abrir(
        tester,
        Scaffold(
          body: ConveniosPage(
            repo: RepositorioEmMemoria(
              concedentes: [empresa, prefeitura],
              convenios: [
                da(empresa, 'PR-PERTO', 10),
                da(prefeitura, 'PU-PERTO', 20),
                da(empresa, 'PR-VENCIDO', -5),
                da(prefeitura, 'PU-VENCIDO', -10),
                da(prefeitura, 'PU-LONGE', 700),
              ],
            ),
            agora: () => hoje,
            salvarArquivo: (_, b) async => exportado = b,
          ),
        ),
      );
      expect(find.text('Limpar filtros'), findsNothing);

      await tester.enterText(
        find.byKey(const ValueKey('vencimento-até')),
        '30',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, 'Instituição Pública'));
      await tester.pumpAndSettle();
      expect(find.textContaining('PU-PERTO'), findsOneWidget);
      expect(find.textContaining('PR-PERTO'), findsNothing);
      expect(find.text('Mostrando 1 de 5'), findsOneWidget);

      // Trocar para os vencidos tira o prazo e mantém o tipo.
      await tester.tap(find.widgetWithText(ChoiceChip, 'Vencido'));
      await tester.pumpAndSettle();
      expect(find.textContaining('PU-VENCIDO'), findsOneWidget);
      expect(find.textContaining('PR-VENCIDO'), findsNothing);
      await tester.tap(find.text('Exportar planilha'));
      await tester.pumpAndSettle();
      final csv = utf8.decode(exportado!, allowMalformed: true);
      expect(csv, contains('PU-VENCIDO'));
      expect(csv, isNot(contains('PR-VENCIDO')));

      // Mais de um tipo ao mesmo tempo.
      await tester.tap(find.widgetWithText(FilterChip, 'Instituição Privada'));
      await tester.pumpAndSettle();
      expect(find.text('Mostrando 2 de 5'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'nada disso');
      await tester.pumpAndSettle();
      expect(find.text('Nenhum convênio.'), findsOneWidget);
      await tester.tap(find.text('Limpar filtros'));
      await tester.pumpAndSettle();
      expect(find.text('nada disso'), findsNothing);
      expect(find.text('Limpar filtros'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('5 convênios'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
    });
  });

  testWidgets('PD17: a faixa de dias digitada filtra, e os campos voltam ao '
      'padrão: 0 e o prazo mais distante', (tester) async {
    await abrir(
      tester,
      Scaffold(
        body: ConveniosPage(
          repo: RepositorioEmMemoria(
            concedentes: [empresa],
            convenios: [
              for (final d in [10, 45, 60, 200])
                convenio(
                  'v$d',
                  'PR-D$d',
                  DateTime(2022),
                  hoje.add(Duration(days: d)),
                ),
            ],
          ),
          agora: () => hoje,
        ),
      ),
    );
    final de = find.byKey(const ValueKey('vencimento-de'));
    final ate = find.byKey(const ValueKey('vencimento-até'));
    String texto(Finder f) => tester.widget<TextField>(f).controller!.text;

    expect((texto(de), texto(ate)), ('0', '200'));
    expect(find.text('Limpar filtros'), findsNothing);

    await tester.enterText(de, '45');
    await tester.enterText(ate, '60');
    await tester.pumpAndSettle();
    expect(find.text('Mostrando 2 de 4'), findsOneWidget);
    expect(find.textContaining('PR-D45'), findsOneWidget);
    expect(find.textContaining('PR-D60'), findsOneWidget);

    // Campo vazio vale o padrão, que volta a aparecer ao sair dele.
    await tester.enterText(ate, '');
    await tester.pumpAndSettle();
    expect(find.text('Mostrando 3 de 4'), findsOneWidget);
    expect(texto(ate), '');
    await tester.showKeyboard(de);
    await tester.pumpAndSettle();
    expect(texto(ate), '200');

    await tester.enterText(ate, '30');
    await tester.pumpAndSettle();
    expect(find.textContaining('precisa ser menor ou igual'), findsOneWidget);

    // Os dois padrões digitados à mão são o mesmo que não filtrar.
    await tester.enterText(de, '0');
    await tester.enterText(ate, '9999');
    await tester.pumpAndSettle();
    expect(find.text('Limpar filtros'), findsNothing);

    await tester.enterText(ate, '90');
    await tester.pumpAndSettle();
    expect(find.text('Mostrando 3 de 4'), findsOneWidget);
    expect(find.textContaining('precisa ser menor ou igual'), findsNothing);

    await tester.tap(find.text('Limpar filtros'));
    await tester.pumpAndSettle();
    expect((texto(de), texto(ate)), ('0', '200'));
    expect(find.text('4 convênios'), findsOneWidget);
  });

  testWidgets('PD17: as concedentes filtram por tipo, convênio e local', (
    tester,
  ) async {
    List<int>? exportado;
    final outra = Concedente(
      id: 'c3',
      razaoSocial: 'Câmara Fictícia',
      tipo: TipoConcedente.publica,
      uf: 'SP',
      cidade: 'Santos',
    );
    await abrir(
      tester,
      Scaffold(
        body: ConcedentesPage(
          repo: RepositorioEmMemoria(
            concedentes: [empresa, prefeitura, outra],
            convenios: [
              convenio('1', 'PR-1', DateTime(2020), DateTime(2025)),
              convenio(
                '2',
                'PU-2',
                DateTime(2020),
                DateTime(2025),
              ).copyWith(concedenteId: 'c2'),
            ],
          ),
          agora: () => hoje,
          salvarArquivo: (_, b) async => exportado = b,
        ),
      ),
    );
    await tester.tap(find.widgetWithText(FilterChip, 'Instituição Pública'));
    await tester.pumpAndSettle();
    expect(find.text('Mostrando 2 de 3'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Vencido'));
    await tester.pumpAndSettle();
    expect(find.text('Prefeitura Municipal Fictícia'), findsOneWidget);
    expect(find.text('Câmara Fictícia'), findsNothing);
    await tester.tap(find.text('Exportar planilha'));
    await tester.pumpAndSettle();
    final csv = utf8.decode(exportado!, allowMalformed: true);
    expect(csv, contains('Prefeitura Municipal Fictícia'));
    expect(csv, isNot(contains('Câmara Fictícia')));

    await tester.tap(find.widgetWithText(ChoiceChip, 'Sem convênio'));
    await tester.pumpAndSettle();
    expect(find.text('Câmara Fictícia'), findsOneWidget);
    await tester.tap(find.text('Limpar filtros'));
    await tester.pumpAndSettle();
    expect(find.text('3 concedentes'), findsOneWidget);

    await tester.tap(find.byType(DropdownMenu<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('SP · 1').last);
    await tester.pumpAndSettle();
    expect(find.text('Mostrando 1 de 3'), findsOneWidget);
    expect(find.text('Câmara Fictícia'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'SP · 1'), findsOneWidget);
    await tester.tap(find.text('Limpar filtros'));
    await tester.pumpAndSettle();
    expect(find.text('Limpar filtros'), findsNothing);
    // A cidade se acha digitando, sem acento.
    final cidade = find.descendant(
      of: find.byType(DropdownMenu<String>).last,
      matching: find.byType(TextField),
    );
    await tester.tap(cidade);
    await tester.pumpAndSettle();
    await tester.enterText(cidade, 'niteroi');
    await tester.pumpAndSettle();
    expect(find.text('Santos · 1').hitTestable(), findsNothing);
    await tester.tap(find.text('Niterói · 1').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Empresa Fictícia Ltda'), findsOneWidget);
    expect(find.text('Mostrando 1 de 3'), findsOneWidget);
    await tester.tap(find.text('Limpar filtros'));
    await tester.pumpAndSettle();
    // O campo da UF também volta a ficar vazio.
    expect(find.widgetWithText(TextField, 'SP · 1'), findsNothing);
  });

  group('PD12: avisos da importação', () {
    const aviso = 'data ilegível: 10/21/2025; ficou sem datas';
    RepositorioEmMemoria repoComAviso() => RepositorioEmMemoria(
      concedentes: [empresa],
      convenios: [
        convenio('1', 'PR-001/2026', DateTime(2026), DateTime(2030)),
        const Convenio(
          id: '2',
          concedenteId: 'c1',
          concedenteNome: 'Fictícia',
          numero: 'PR-002/2025',
          avisosImportacao: [aviso],
        ),
      ],
    );

    testWidgets('o filtro mostra só os convênios com aviso; o detalhe mostra '
        'os avisos e o botão os resolve', (tester) async {
      final repo = repoComAviso();
      await abrir(
        tester,
        Scaffold(
          body: ConveniosPage(repo: repo, agora: () => hoje),
        ),
      );
      expect(find.textContaining('PR-001/2026'), findsOneWidget);
      final filtro = find.widgetWithText(FilterChip, 'Com aviso da importação');
      expect(find.text(' · 1'), findsWidgets);
      // Continua à vista quando os outros filtros não trazem nenhum aviso.
      await tester.tap(find.widgetWithText(ChoiceChip, 'Vencido'));
      await tester.pumpAndSettle();
      expect(filtro, findsOneWidget);
      await tester.tap(find.text('Limpar filtros'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(filtro);
      await tester.tap(filtro);
      await tester.pumpAndSettle();
      expect(find.textContaining('PR-001/2026'), findsNothing);
      expect(find.textContaining('PR-002/2025'), findsOneWidget);

      await tester.tap(find.textContaining('PR-002/2025'));
      await tester.pumpAndSettle();
      expect(find.text('Avisos da importação'), findsOneWidget);
      expect(find.text(aviso), findsOneWidget);

      await tester.tap(find.text('Marcar como resolvidos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Marcar como resolvidos').last);
      await tester.pumpAndSettle();
      expect(find.text('Avisos da importação'), findsNothing);
      final c = (await repo.convenios().first).firstWhere((c) => c.id == '2');
      expect(c.avisosImportacao, isEmpty);
      expect(c.avisosResolvidos, [aviso]);
      expect(
        find.textContaining('marcou como resolvidos os avisos da importação'),
        findsOneWidget,
      );
    });

    testWidgets('aviso sobre o CNPJ abre o formulário da concedente, onde o '
        'documento é corrigido', (tester) async {
      const semDocumento = Concedente(
        id: 'c9',
        razaoSocial: 'Profissional Fictício',
        tipo: TipoConcedente.profissionalLiberal,
        uf: 'RJ',
        cidade: 'Niterói',
      );
      final repo = RepositorioEmMemoria(
        concedentes: [semDocumento],
        convenios: [
          const Convenio(
            id: '3',
            concedenteId: 'c9',
            concedenteNome: 'Profissional Fictício',
            numero: 'PR-003/2025',
            avisosImportacao: [
              'sem CNPJ: concedente sem documento, agrupada pelo nome',
            ],
          ),
        ],
      );
      await abrirEmRota(
        tester,
        ConvenioDetalhe(repo: repo, id: '3', agora: () => hoje),
      );
      expect(find.textContaining('botão Editar concedente'), findsOneWidget);
      final botao = find.widgetWithText(OutlinedButton, 'Editar concedente');
      await tester.ensureVisible(botao);
      await tester.tap(botao);
      await tester.pumpAndSettle();
      expect(find.text('Editar concedente'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'CPF ou CNPJ'),
        '52998224725',
      );
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      final salva = (await repo.concedentes().first).single;
      expect(salva.documento, '52998224725');
      // De volta ao convênio, o aviso de documento saiu sozinho e ficou no
      // histórico.
      expect(find.text('Avisos da importação'), findsNothing);
      expect(
        find.textContaining('corrigiu o CPF/CNPJ da concedente'),
        findsOneWidget,
      );
    });

    test('salvar a concedente resolve só os avisos de CPF/CNPJ, em todos os '
        'convênios dela', () async {
      const data = 'data ilegível: 10/21/2025; ficou sem datas';
      const cnpj =
          'CNPJ/CPF inválido (29648478000105); concedente ficou sem documento';
      const semDocumento = Concedente(
        id: 'c9',
        razaoSocial: 'Empresa Sem Documento',
        tipo: TipoConcedente.privada,
        uf: 'RJ',
        cidade: 'Niterói',
      );
      final repo = RepositorioEmMemoria(
        concedentes: [empresa, semDocumento],
        convenios: const [
          Convenio(
            id: 'a',
            concedenteId: 'c9',
            concedenteNome: 'Empresa Sem Documento',
            avisosImportacao: [data, cnpj],
          ),
          Convenio(
            id: 'b',
            concedenteId: 'c9',
            concedenteNome: 'Empresa Sem Documento',
            avisosImportacao: [cnpj],
          ),
          // Outra concedente: o aviso dela não muda.
          Convenio(
            id: 'c',
            concedenteId: 'c1',
            concedenteNome: 'Fictícia',
            avisosImportacao: [cnpj],
          ),
        ],
      );
      await repo.salvarConcedente(
        const Concedente(
          id: 'c9',
          documento: '11444777000161',
          razaoSocial: 'Empresa Sem Documento',
          tipo: TipoConcedente.privada,
          uf: 'RJ',
          cidade: 'Niterói',
        ),
      );
      final porId = {for (final c in await repo.convenios().first) c.id: c};
      expect(porId['a']!.avisosImportacao, [data]);
      expect(porId['a']!.avisosResolvidos, [cnpj]);
      expect(porId['b']!.avisosImportacao, isEmpty);
      expect(porId['c']!.avisosImportacao, [cnpj]);
      final historico = await repo.historico('a').first;
      expect(historico.first.acao, 'avisos_documento_resolvidos');
      expect(historico.first.campos, [cnpj]);
      expect(await repo.historico('c').first, isEmpty);
    });

    testWidgets('aviso que não é sobre o documento não mostra o botão da '
        'concedente', (tester) async {
      await abrirEmRota(
        tester,
        ConvenioDetalhe(repo: repoComAviso(), id: '2', agora: () => hoje),
      );
      expect(find.text('Avisos da importação'), findsOneWidget);
      expect(find.text('Editar concedente'), findsNothing);
    });

    test('avisoSobreDocumento reconhece só os avisos de CPF/CNPJ', () {
      expect(
        avisoSobreDocumento(
          'CNPJ/CPF inválido (29648478000105); concedente ficou sem documento',
        ),
        isTrue,
      );
      expect(
        avisoSobreDocumento('sem CNPJ: concedente criada sem documento'),
        isTrue,
      );
      expect(
        avisoSobreDocumento(
          'sem código, processo ou CNPJ: atualiza a negociação de "X"',
        ),
        isFalse,
      );
      expect(avisoSobreDocumento(aviso), isFalse);
    });

    testWidgets('sem aviso pendente, o filtro não aparece', (tester) async {
      final repo = RepositorioEmMemoria(
        concedentes: [empresa],
        convenios: [
          convenio('1', 'PR-001/2026', DateTime(2026), DateTime(2030)),
        ],
      );
      await abrir(
        tester,
        Scaffold(
          body: ConveniosPage(repo: repo, agora: () => hoje),
        ),
      );
      expect(find.text('Com aviso da importação'), findsNothing);
    });

    testWidgets('salvar o formulário não apaga os avisos', (tester) async {
      final repo = repoComAviso();
      final c = (await repo.convenios().first).firstWhere((c) => c.id == '2');
      await abrirEmRota(tester, ConvenioForm(repo: repo, convenio: c));
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      final salvo = (await repo.convenios().first).firstWhere(
        (c) => c.id == '2',
      );
      expect(salvo.avisosImportacao, [aviso]);
    });
  });

  // Pedidos da Divisão de 05/12/2026 (REQUIREMENTS §4.4).
  group('pedidos da Divisão', () {
    testWidgets('PD07: a concedente é escolhida digitando parte do nome', (
      tester,
    ) async {
      final repo = RepositorioEmMemoria(concedentes: [empresa, prefeitura]);
      await abrirEmRota(tester, ConvenioForm(repo: repo));
      await tester.enterText(
        find.widgetWithText(TextField, 'Concedente'),
        'prefeit',
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Prefeitura Municipal Fictícia'),
        findsWidgets,
      );
      expect(find.textContaining('Empresa Fictícia Ltda'), findsNothing);
      await tester.tap(find.textContaining('Prefeitura Municipal').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      final salvo = (await repo.convenios().first).single;
      expect(salvo.concedenteId, 'c2');
    });

    testWidgets('PD07: ao editar, o campo já mostra a concedente', (
      tester,
    ) async {
      final existente = convenio(
        '1',
        'PR-001/2026',
        DateTime(2026),
        DateTime(2030),
      );
      final repo = RepositorioEmMemoria(
        concedentes: [empresa, prefeitura],
        convenios: [existente],
      );
      await abrirEmRota(tester, ConvenioForm(repo: repo, convenio: existente));
      final campo = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Concedente'),
      );
      expect(campo.controller!.text, startsWith('Empresa Fictícia Ltda'));
    });

    testWidgets(
      'PD02: campos da instituição pública só para concedente pública',
      (tester) async {
        final repo = RepositorioEmMemoria(concedentes: [empresa, prefeitura]);
        await abrirEmRota(tester, ConvenioForm(repo: repo));
        const rotulo = 'Nº do convênio na instituição pública';
        await escolherConcedente(tester, 'empresa');
        expect(find.widgetWithText(TextField, rotulo), findsNothing);

        await tester.enterText(
          find.widgetWithText(TextField, 'Concedente'),
          'prefeitura',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('Prefeitura Municipal').last);
        await tester.pumpAndSettle();
        expect(find.widgetWithText(TextField, rotulo), findsOneWidget);
        await tester.enterText(
          find.widgetWithText(TextField, rotulo),
          '045/2026',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Solicitante'),
          'Coordenação de Direito',
        );
        await tester.ensureVisible(find.text('Salvar'));
        await tester.tap(find.text('Salvar'));
        await tester.pumpAndSettle();
        final salvo = (await repo.convenios().first).single;
        expect(salvo.numeroInstituicaoPublica, '045/2026');
        expect(salvo.solicitante, 'Coordenação de Direito');
      },
    );

    testWidgets('PD01: e-mail inválido do usuário externo mostra o erro', (
      tester,
    ) async {
      final repo = RepositorioEmMemoria(concedentes: [empresa]);
      await abrirEmRota(tester, ConvenioForm(repo: repo));
      await escolherConcedente(tester, 'fict');
      await tester.enterText(
        find.widgetWithText(
          TextField,
          'E-mail do usuário que abriu o processo no SEI',
        ),
        'rh@',
      );
      await tester.ensureVisible(find.text('Salvar'));
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(find.text('E-mail inválido.'), findsOneWidget);
      expect(await repo.convenios().first, isEmpty);
    });

    testWidgets('PD01: cursos escolhidos na lista da UFF, com busca', (
      tester,
    ) async {
      final repo = RepositorioEmMemoria(concedentes: [empresa]);
      await abrirEmRota(tester, ConvenioForm(repo: repo));
      await escolherConcedente(tester, 'fict');
      await tester.ensureVisible(find.text('Escolher cursos'));
      await tester.tap(find.text('Escolher cursos'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Buscar curso ou cidade'),
        'direito',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Direito (Bacharelado) — Niterói'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Escolher (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Direito (Bacharelado) — Niterói'), findsOneWidget);
      await tester.ensureVisible(find.text('Salvar'));
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      final salvo = (await repo.convenios().first).single;
      expect(salvo.cursos, ['Direito (Bacharelado) — Niterói']);
    });

    testWidgets(
      'PD04/PD06: com pendência tem filtro e a lista mostra a etapa',
      (tester) async {
        final repo = RepositorioEmMemoria(
          concedentes: [empresa],
          convenios: [
            const Convenio(
              id: 'p',
              concedenteId: 'c1',
              concedenteNome: 'Fictícia',
              situacao: Situacao.comPendencia,
            ),
            convenio('1', 'PR-001/2026', DateTime(2026), DateTime(2030)),
          ],
        );
        await repo.adicionarEtapa(
          'p',
          Etapa(
            tipo: TipoEtapa.documentacaoPendencia,
            data: DateTime(2026, 10),
          ),
        );
        await abrir(
          tester,
          Scaffold(
            body: ConveniosPage(repo: repo, agora: () => hoje),
          ),
        );
        expect(
          find.textContaining('Documentação com pendência'),
          findsOneWidget,
        );
        final chip = find.widgetWithText(ChoiceChip, 'Com pendência');
        await tester.ensureVisible(chip);
        await tester.tap(chip);
        await tester.pumpAndSettle();
        expect(find.textContaining('PR-001/2026'), findsNothing);
        expect(find.textContaining('sem número'), findsOneWidget);
      },
    );

    testWidgets(
      'PD06: a etapa aparece em todos os convênios, até nos vigentes',
      (tester) async {
        final repo = RepositorioEmMemoria(
          concedentes: [empresa],
          convenios: [
            convenio('1', 'PR-001/2026', DateTime(2026), DateTime(2030)),
            convenio('2', 'PR-002/2026', DateTime(2026), DateTime(2030)),
            convenio('3', 'PR-003/2026', DateTime(2026), DateTime(2030)),
          ],
        );
        await repo.adicionarEtapa(
          '1',
          Etapa(tipo: TipoEtapa.extratoEnviadoBs, data: DateTime(2026, 2, 3)),
        );
        // Etapa registrada antes de existir a cópia da etapa atual: a lista
        // preenche a cópia ao abrir.
        repo.registrarEtapaAntiga(
          '2',
          Etapa(tipo: TipoEtapa.analise, data: DateTime(2026, 1, 5)),
        );
        repo.registrarEtapaAntiga(
          '2',
          Etapa(tipo: TipoEtapa.termoPreparado, data: DateTime(2026, 1, 9)),
        );
        await abrir(
          tester,
          Scaffold(
            body: ConveniosPage(repo: repo, agora: () => hoje),
          ),
        );
        expect(
          find.textContaining(
            'Extrato de Publicação enviado para o Boletim de Serviço',
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining('Termo de convênio preparado'),
          findsOneWidget,
        );
        expect(find.textContaining('Análise da documentação'), findsNothing);
        expect(find.text('desde 09/01/2026'), findsOneWidget);
        expect(find.text('Nenhuma etapa registrada'), findsOneWidget);
        final preenchido = (await repo.convenios().first).firstWhere(
          (c) => c.id == '2',
        );
        expect(preenchido.etapaAtual, TipoEtapa.termoPreparado);
      },
    );

    testWidgets('PD08: exporta o que está na lista para planilha', (
      tester,
    ) async {
      final repo = RepositorioEmMemoria(
        concedentes: [empresa],
        convenios: [
          convenio('1', 'PR-001/2026', DateTime(2026), DateTime(2030)),
          convenio('2', 'PR-002/2021', DateTime(2021), DateTime(2025)),
        ],
      );
      String? nome;
      List<int>? bytes;
      await abrir(
        tester,
        Scaffold(
          body: ConveniosPage(
            repo: repo,
            agora: () => hoje,
            salvarArquivo: (n, b) async {
              nome = n;
              bytes = b;
            },
          ),
        ),
      );
      final vigente = find.widgetWithText(ChoiceChip, 'Vigente');
      await tester.ensureVisible(vigente);
      await tester.tap(vigente);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Exportar planilha'));
      await tester.pumpAndSettle();
      expect(nome, 'convenios-2026-10-06.csv');
      final csv = String.fromCharCodes(bytes!);
      expect(csv, contains('PR-001/2026'));
      expect(csv, isNot(contains('PR-002/2021')));
      expect(find.text('1 convênio exportado.'), findsOneWidget);
    });

    testWidgets('sem onde salvar, o botão de exportar não aparece', (
      tester,
    ) async {
      final repo = RepositorioEmMemoria(concedentes: [empresa]);
      await abrir(
        tester,
        Scaffold(
          body: ConveniosPage(repo: repo, agora: () => hoje),
        ),
      );
      expect(find.text('Exportar planilha'), findsNothing);
    });

    testWidgets('PD10: exporta as concedentes da busca para planilha', (
      tester,
    ) async {
      final repo = RepositorioEmMemoria(concedentes: [empresa, prefeitura]);
      String? nome;
      List<int>? bytes;
      await abrir(
        tester,
        Scaffold(
          body: ConcedentesPage(
            repo: repo,
            agora: () => hoje,
            salvarArquivo: (n, b) async {
              nome = n;
              bytes = b;
            },
          ),
        ),
      );
      await tester.enterText(find.byType(TextField).first, 'prefeitura');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Exportar planilha'));
      await tester.pumpAndSettle();
      expect(nome, 'concedentes-2026-10-06.csv');
      final csv = utf8.decode(bytes!.skip(3).toList());
      expect(csv, contains('Prefeitura Municipal Fictícia'));
      expect(csv, contains('Instituição Pública'));
      expect(csv, isNot(contains('Empresa Fictícia Ltda')));
      expect(find.text('1 concedente exportada.'), findsOneWidget);
    });

    testWidgets('PD10: sem onde salvar, as concedentes não têm exportar', (
      tester,
    ) async {
      await abrir(
        tester,
        Scaffold(
          body: ConcedentesPage(
            repo: RepositorioEmMemoria(concedentes: [empresa]),
          ),
        ),
      );
      expect(find.text('Exportar planilha'), findsNothing);
    });

    testWidgets('D29: o tipo oferece MEI e Outros, sem OSCIP/ONG', (
      tester,
    ) async {
      await abrir(tester, ConcedenteForm(repo: RepositorioEmMemoria()));
      await tester.tap(
        find.widgetWithText(DropdownButtonFormField<TipoConcedente>, 'Tipo'),
      );
      await tester.pumpAndSettle();
      expect(find.text('MEI').last, findsOneWidget);
      expect(find.text('Outros').last, findsOneWidget);
      expect(find.textContaining('OSCIP'), findsNothing);
    });

    Future<void> abrirRegistroDeEtapa(
      WidgetTester tester,
      Concedente concedente,
    ) async {
      final repo = RepositorioEmMemoria(
        concedentes: [concedente],
        convenios: [
          Convenio(
            id: 'e',
            concedenteId: concedente.id!,
            concedenteNome: concedente.razaoSocial,
            situacao: Situacao.emTramitacao,
          ),
        ],
      );
      await abrir(
        tester,
        ConvenioDetalhe(repo: repo, id: 'e', agora: () => hoje),
      );
      final botao = find.text('Registrar etapa');
      await tester.scrollUntilVisible(botao, 200);
      await tester.tap(botao);
      await tester.pumpAndSettle();
    }

    testWidgets(
      'D33: com Instituição Pública, a etapa sugerida é Documentação incluída',
      (tester) async {
        await abrirRegistroDeEtapa(tester, prefeitura);
        expect(find.text('Documentação incluída'), findsOneWidget);
        expect(find.text('Documentação recebida'), findsNothing);
      },
    );

    testWidgets(
      'D33: nos demais tipos, começa em Documentação recebida e tem a '
      'assinatura da Pró-reitora',
      (tester) async {
        await abrirRegistroDeEtapa(tester, empresa);
        expect(find.text('Documentação recebida'), findsOneWidget);
        await tester.tap(
          find.widgetWithText(DropdownButtonFormField<TipoEtapa>, 'Etapa'),
        );
        await tester.pumpAndSettle();
        expect(find.text('Assinado pela Pró-reitora'), findsWidgets);
        expect(find.text('Documentação incluída'), findsNothing);
      },
    );
  });
}
