import 'package:estagios_uff/dominio/modelos.dart';
import 'package:estagios_uff/telas/comum.dart';
import 'package:estagios_uff/telas/convenio_detalhe.dart';
import 'package:estagios_uff/telas/convenio_form.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'repositorio_em_memoria.dart';

const empresa = Concedente(
  id: 'c1',
  documento: '11222333000181',
  razaoSocial: 'Empresa Fictícia Ltda',
  tipo: TipoConcedente.privada,
  uf: 'RJ',
  cidade: 'Niterói',
);

final emTramitacao = Convenio(
  id: '1',
  concedenteId: 'c1',
  concedenteNome: 'Empresa Fictícia Ltda',
  numero: 'PR-001/2026',
  inicioVigencia: DateTime(2026, 12, 28),
  fimVigencia: DateTime(2030, 12, 27),
);

/// Abre a tela por uma rota, para o `pop` ao salvar funcionar.
Future<void> abrir(WidgetTester tester, Widget tela) async {
  tester.view.physicalSize = const Size(900, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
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

Finder campo(String rotulo) => find.widgetWithText(TextFormField, rotulo);

void main() {
  group('lerDataBr', () {
    test('lê dd/mm/aaaa', () {
      expect(lerDataBr('27/12/2031'), DateTime(2031, 12, 27));
      expect(lerDataBr('29/02/2028'), DateTime(2028, 2, 29));
    });

    test('recusa data incompleta ou que não existe', () {
      for (final t in ['', '27/12', '27/12/31', '31/02/2031', '01/13/2031']) {
        expect(lerDataBr(t), isNull, reason: t);
      }
    });
  });

  group('FormatadorData', () {
    /// Digita [texto] caractere a caractere, sempre no fim.
    String digitar(String texto) {
      var v = TextEditingValue.empty;
      for (final c in texto.split('')) {
        final t = v.text + c;
        v = FormatadorData().formatEditUpdate(
          v,
          TextEditingValue(
            text: t,
            selection: TextSelection.collapsed(offset: t.length),
          ),
        );
        expect(v.selection.end, v.text.length);
      }
      return v.text;
    }

    test('põe as barras enquanto a pessoa digita', () {
      expect(digitar('27122031'), '27/12/2031');
      expect(digitar('27/12/2031'), '27/12/2031');
      expect(digitar('1/2/2031'), '01/02/2031');
      expect(digitar('2712203199'), '27/12/2031');
    });

    test('corrige um algarismo no meio sem perder o cursor', () {
      final f = FormatadorData();
      const antes = TextEditingValue(
        text: '27/12/2031',
        selection: TextSelection.collapsed(offset: 2),
      );
      final apagado = f.formatEditUpdate(
        antes,
        const TextEditingValue(
          text: '2/12/2031',
          selection: TextSelection.collapsed(offset: 1),
        ),
      );
      expect(apagado.selection.end, 1);
      final t = apagado.text.replaceRange(1, 1, '8');
      final corrigido = f.formatEditUpdate(
        apagado,
        TextEditingValue(
          text: t,
          selection: const TextSelection.collapsed(offset: 2),
        ),
      );
      expect(corrigido.text, '28/12/2031');
      expect(corrigido.selection.end, 2);
    });
  });

  group('PD14: datas digitadas no convênio', () {
    late RepositorioEmMemoria repo;
    setUp(
      () => repo = RepositorioEmMemoria(
        concedentes: [empresa],
        convenios: [emTramitacao],
      ),
    );

    Future<Convenio> salvo() async => (await repo.convenios().first).single;

    testWidgets('digita o fim da vigência e salva', (tester) async {
      await abrir(tester, ConvenioForm(repo: repo, convenio: emTramitacao));
      await tester.enterText(campo('Fim da vigência'), '27122031');
      expect(find.text('27/12/2031'), findsOneWidget);
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect((await salvo()).fimVigencia, DateTime(2031, 12, 27));
    });

    testWidgets('data incompleta, inexistente ou absurda não salva', (
      tester,
    ) async {
      await abrir(tester, ConvenioForm(repo: repo, convenio: emTramitacao));
      for (final (texto, erro) in [
        ('2712', 'Data inválida. Use dd/mm/aaaa.'),
        ('31022031', 'Data inválida. Use dd/mm/aaaa.'),
        ('27120031', 'Use uma data entre 1990 e 2100.'),
      ]) {
        await tester.enterText(campo('Fim da vigência'), texto);
        await tester.tap(find.text('Salvar'));
        await tester.pumpAndSettle();
        expect(find.text(erro), findsOneWidget, reason: texto);
        expect((await salvo()).fimVigencia, emTramitacao.fimVigencia);
      }
    });

    testWidgets('apagar o texto limpa a data', (tester) async {
      await abrir(tester, ConvenioForm(repo: repo, convenio: emTramitacao));
      await tester.enterText(campo('Fim da vigência'), '');
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect((await salvo()).fimVigencia, isNull);
    });

    testWidgets('o calendário continua disponível e permite pular o ano', (
      tester,
    ) async {
      await abrir(tester, ConvenioForm(repo: repo, convenio: emTramitacao));
      await tester.tap(
        find.descendant(
          of: campo('Fim da vigência'),
          matching: find.byTooltip('Abrir calendário'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('dezembro de 2030'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2031'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('27/12/2031'), findsOneWidget);
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect((await salvo()).fimVigencia, DateTime(2031, 12, 27));
    });

    testWidgets('cabe em tela de celular, com o texto incompleto mantido '
        'depois de rolar', (tester) async {
      await abrir(tester, ConvenioForm(repo: repo, convenio: emTramitacao));
      tester.view.physicalSize = const Size(375, 667);
      await tester.pumpAndSettle();
      final lista = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        campo('Fim da vigência'),
        200,
        scrollable: lista,
      );
      await tester.enterText(campo('Fim da vigência'), '2712');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.drag(lista, const Offset(0, 3000));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Salvar'),
        200,
        scrollable: lista,
      );
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(find.text('Corrija a data marcada em vermelho.'), findsOneWidget);
      expect((await salvo()).fimVigencia, emTramitacao.fimVigencia);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a data da etapa é digitada e obrigatória', (tester) async {
      await abrir(
        tester,
        ConvenioDetalhe(repo: repo, id: '1', agora: () => DateTime(2027, 1, 6)),
      );
      await tester.tap(find.text('Registrar etapa'));
      await tester.pumpAndSettle();
      await tester.enterText(campo('Data'), '');
      await tester.tap(find.text('Registrar'));
      await tester.pumpAndSettle();
      expect(find.text('Informe a data.'), findsOneWidget);
      expect(await repo.etapas('1').first, isEmpty);
      await tester.enterText(campo('Data'), '05012027');
      await tester.tap(find.text('Registrar'));
      await tester.pumpAndSettle();
      expect((await repo.etapas('1').first).single.data, DateTime(2027, 1, 5));
    });
  });
}
