import 'package:estagios_uff/telas/comum.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('paginar', () {
    final cento = List.generate(120, (i) => i);

    test('páginas de 50, como a página pública', () {
      final p = paginar(cento, 1);
      expect(p.paginas, 3);
      expect(p.pagina, 1);
      expect(p.itens, List.generate(50, (i) => i));
    });

    test('a última página tem o resto', () {
      final p = paginar(cento, 3);
      expect(p.itens, List.generate(20, (i) => 100 + i));
    });

    test('página além da última (a busca encolheu a lista) vira a última', () {
      final p = paginar(cento.take(30).toList(), 3);
      expect(p.pagina, 1);
      expect(p.paginas, 1);
      expect(p.itens.length, 30);
    });

    test('lista vazia tem uma página, vazia', () {
      final p = paginar(<int>[], 1);
      expect(p.paginas, 1);
      expect(p.itens, isEmpty);
    });

    test('exatamente 50 itens cabem numa página', () {
      expect(paginar(cento.take(50).toList(), 1).paginas, 1);
    });
  });
}
