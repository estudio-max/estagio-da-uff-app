import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../dominio/modelos.dart';
import 'tema.dart';

/// Conteúdo centralizado e com largura máxima, para tela larga e celular.
class Centralizado extends StatelessWidget {
  const Centralizado({
    required this.child,
    this.larguraMaxima = 760,
    super.key,
  });

  final Widget child;
  final double larguraMaxima;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: larguraMaxima),
      child: child,
    ),
  );
}

/// Largura a partir da qual o app usa o menu lateral e layouts de duas colunas.
const larguraLarga = 900.0;

/// Razão social e nome fantasia da concedente do convênio [c], lidos da
/// concedente [k]. Sem a concedente (ainda não carregada ou sem acesso), cai
/// no nome copiado no convênio.
({String razaoSocial, String fantasia}) nomesDaConcedente(
  Convenio c,
  Concedente? k,
) => k == null
    ? (razaoSocial: c.concedenteNome, fantasia: '')
    : (razaoSocial: k.razaoSocial, fantasia: k.fantasiaDistinta);

/// A concedente pela razão social, com o nome fantasia logo abaixo quando
/// houver, como na página pública.
class NomeConcedente extends StatelessWidget {
  const NomeConcedente({
    required this.razaoSocial,
    this.fantasia = '',
    this.estilo,
    this.estiloFantasia,
    this.acao,
    super.key,
  });

  final String razaoSocial;
  final String fantasia;
  final TextStyle? estilo;
  final TextStyle? estiloFantasia;

  /// Botão ao lado da razão social (ex.: copiar).
  final Widget? acao;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              razaoSocial,
              style:
                  estilo ??
                  const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Cores.marinho,
                  ),
            ),
          ),
          ?acao,
        ],
      ),
      if (fantasia.isNotEmpty)
        Text(
          fantasia,
          style:
              estiloFantasia ??
              const TextStyle(fontSize: 14, color: Cores.texto),
        ),
    ],
  );
}

/// Cor do texto do selo de cada vigência (contraste de 4,5:1 sobre o fundo).
Color corVigencia(Vigencia v) => switch (v) {
  Vigencia.vigente => const Color(0xFF18693F),
  Vigencia.aIniciar => const Color(0xFF1D4F9F),
  Vigencia.vencido => const Color(0xFFB42318),
  Vigencia.emTramitacao => const Color(0xFF8A5300),
  Vigencia.comPendencia => const Color(0xFF7A2E8E),
  Vigencia.cancelado => const Color(0xFF4B5563),
};

/// Fundo claro do selo de cada vigência.
Color fundoVigencia(Vigencia v) => switch (v) {
  Vigencia.vigente => const Color(0xFFE3F4EA),
  Vigencia.aIniciar => const Color(0xFFE5EEFB),
  Vigencia.vencido => const Color(0xFFFDECEA),
  Vigencia.emTramitacao => const Color(0xFFFFF3DC),
  Vigencia.comPendencia => const Color(0xFFF5E8F8),
  Vigencia.cancelado => const Color(0xFFEEF0F3),
};

/// Cor de gráficos (barras e pontos) de cada vigência.
Color tomVigencia(Vigencia v) => switch (v) {
  Vigencia.vigente => const Color(0xFF2E9A5E),
  Vigencia.aIniciar => Cores.azul,
  Vigencia.vencido => const Color(0xFFD9534A),
  Vigencia.emTramitacao => const Color(0xFFC98A1B),
  Vigencia.comPendencia => const Color(0xFF9C4DB5),
  Vigencia.cancelado => const Color(0xFF9AA3B2),
};

class SeloVigencia extends StatelessWidget {
  const SeloVigencia(this.vigencia, {super.key});

  final Vigencia vigencia;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: fundoVigencia(vigencia),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Text(
      vigencia.rotulo,
      style: TextStyle(
        color: corVigencia(vigencia),
        fontWeight: FontWeight.w600,
        fontSize: 13,
      ),
    ),
  );
}

/// Frase curta sobre o prazo do convênio, para a lista. `urgente` marca o fim
/// em até 30 dias (a primeira faixa de [faixasVencimento]).
typedef Prazo = ({String texto, bool urgente});

String _emDias(int n) => n == 1 ? '1 dia' : '$n dias';

Prazo? prazoConvenio(Convenio c, DateTime hoje) {
  final dia = soData(hoje);
  final ini = c.inicioVigencia;
  final fim = c.fimVigencia;
  switch (c.vigencia(hoje)) {
    case Vigencia.vigente when fim != null:
      final faltam = fim.difference(dia).inDays;
      if (faltam > 90) return null;
      final texto = faltam == 0 ? 'Vence hoje' : 'Vence em ${_emDias(faltam)}';
      return (texto: texto, urgente: c.venceEm(hoje, faixasVencimento.first));
    case Vigencia.aIniciar when ini != null:
      return (
        texto: 'Começa em ${_emDias(ini.difference(dia).inDays)}',
        urgente: false,
      );
    case Vigencia.vencido when fim != null:
      return (
        texto: 'Venceu há ${_emDias(dia.difference(fim).inDays)}',
        urgente: false,
      );
    default:
      return null;
  }
}

/// Tempo até [fim], em anos e meses de calendário (ou dias, se menos de um mês).
String tempoRestante(DateTime hoje, DateTime fim) {
  final dia = soData(hoje);
  var meses = (fim.year - dia.year) * 12 + fim.month - dia.month;
  if (fim.day < dia.day) meses--;
  if (meses < 1) return _emDias(fim.difference(dia).inDays);
  final anos = meses ~/ 12;
  final resto = meses % 12;
  String plural(int n, String um, String varios) =>
      '$n ${n == 1 ? um : varios}';
  return [
    if (anos > 0) plural(anos, 'ano', 'anos'),
    if (resto > 0) plural(resto, 'mês', 'meses'),
  ].join(' e ');
}

/// Fração da vigência já decorrida (0 a 1); nulo sem as duas datas.
double? fracaoVigencia(Convenio c, DateTime hoje) {
  final ini = c.inicioVigencia;
  final fim = c.fimVigencia;
  if (ini == null || fim == null || !fim.isAfter(ini)) return null;
  final total = fim.difference(ini).inDays;
  final passou = soData(hoje).difference(ini).inDays;
  return (passou / total).clamp(0, 1).toDouble();
}

/// Título da seção, com subtítulo e ações à direita (que descem no celular).
class CabecalhoPagina extends StatelessWidget {
  const CabecalhoPagina({
    required this.titulo,
    this.subtitulo,
    this.acoes = const [],
    super.key,
  });

  final String titulo;
  final String? subtitulo;
  final List<Widget> acoes;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    return Wrap(
      spacing: 16,
      runSpacing: 12,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(titulo, style: tema.headlineMedium),
            if (subtitulo case final s?) ...[
              const SizedBox(height: 4),
              Text(s, style: tema.bodyLarge?.copyWith(color: Cores.textoFraco)),
            ],
          ],
        ),
        if (acoes.isNotEmpty) Wrap(spacing: 12, runSpacing: 8, children: acoes),
      ],
    );
  }
}

/// O ícone da corredora (EstágiosÍcone) num quadro branco, com o nome do app.
class MarcaEstagios extends StatelessWidget {
  const MarcaEstagios({this.compacta = false, super.key});

  /// Só o ícone, sem o nome.
  final bool compacta;

  @override
  Widget build(BuildContext context) {
    final icone = Container(
      width: 44,
      height: 44,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Image.asset(
        'assets/identidade/icone.png',
        semanticLabel: compacta ? 'Estágios UFF' : null,
      ),
    );
    if (compacta) return icone;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icone,
        const SizedBox(width: 12),
        const Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Estágios UFF',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: fonteTitulos,
                  fontWeight: FontWeight.w700,
                  fontSize: 19,
                  color: Colors.white,
                ),
              ),
              Text(
                'Divisão de Estágio',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: Cores.menuTextoFraco),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Seção em cartão, com título e conteúdo.
class Secao extends StatelessWidget {
  const Secao({
    required this.titulo,
    required this.children,
    this.nota,
    this.acao,
    super.key,
  });

  final String titulo;
  final List<Widget> children;
  final String? nota;
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(titulo, style: tema.titleMedium)),
                ?acao,
              ],
            ),
            if (nota case final n?) ...[
              const SizedBox(height: 4),
              Text(n, style: tema.bodySmall?.copyWith(color: Cores.textoFraco)),
            ],
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Primeira e última data aceitas nos campos de data, digitadas ou escolhidas
/// no calendário.
final _primeiraData = DateTime(1990);
final _ultimaData = DateTime(2100, 12, 31);

/// Põe as barras de dd/mm/aaaa enquanto a pessoa digita só os números. Também
/// aceita dia e mês com um algarismo, se a pessoa digitar a barra ("1/2/2031").
class FormatadorData extends TextInputFormatter {
  static final _naoDigito = RegExp(r'\D');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var texto = newValue.text;
    var cursor = newValue.selection.isValid
        ? newValue.selection.end
        : texto.length;
    // Só ao inserir: apagar um algarismo do dia não pode virar "0" + o outro.
    if (texto.length > oldValue.text.length) {
      for (final parte in [
        RegExp(r'^()(\d)[/.-]'),
        RegExp(r'^(\d\d[/.-])(\d)[/.-]'),
      ]) {
        final m = parte.firstMatch(texto);
        if (m == null) continue;
        final inicio = m[1]!.length;
        texto = texto.replaceRange(inicio, inicio, '0');
        if (cursor > inicio) cursor++;
      }
    }
    var digitos = texto.replaceAll(_naoDigito, '');
    if (digitos.length > 8) digitos = digitos.substring(0, 8);
    final antes = texto
        .substring(0, cursor)
        .replaceAll(_naoDigito, '')
        .length
        .clamp(0, digitos.length);
    return TextEditingValue(
      text: _comBarras(digitos),
      selection: TextSelection.collapsed(
        offset: _comBarras(digitos.substring(0, antes)).length,
      ),
    );
  }

  static String _comBarras(String d) => [
    d.substring(0, d.length.clamp(0, 2)),
    if (d.length > 2) d.substring(2, d.length.clamp(2, 4)),
    if (d.length > 4) d.substring(4),
  ].join('/');
}

/// Campo de data em dd/mm/aaaa: a pessoa digita ou escolhe no calendário, pelo
/// ícone. Fica dentro de um [Form], que barra o salvamento da data inválida.
///
/// [aoMudar] recebe `null` enquanto a data está vazia, incompleta ou inválida.
/// [valor] só preenche o campo quando ele é criado.
class CampoData extends StatefulWidget {
  const CampoData({
    required this.rotulo,
    required this.valor,
    required this.aoMudar,
    this.erro,
    this.obrigatorio = false,
    super.key,
  });

  final String rotulo;
  final DateTime? valor;
  final ValueChanged<DateTime?> aoMudar;
  final String? erro;
  final bool obrigatorio;

  @override
  State<CampoData> createState() => _CampoDataState();
}

class _CampoDataState extends State<CampoData>
    with AutomaticKeepAliveClientMixin {
  late final _texto = TextEditingController(
    text: widget.valor == null ? '' : dataBr(widget.valor!),
  );

  /// Mantém o texto incompleto quando a lista rola e o campo sai da tela.
  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  static bool _noIntervalo(DateTime d) =>
      !d.isBefore(_primeiraData) && !d.isAfter(_ultimaData);

  void _digitou(String texto) {
    final data = lerDataBr(texto);
    widget.aoMudar(data != null && _noIntervalo(data) ? data : null);
  }

  String? _validar(String? texto) {
    if (texto == null || texto.isEmpty) {
      return widget.obrigatorio ? 'Informe a data.' : null;
    }
    // Data já gravada fora do intervalo não impede de salvar o resto.
    final valor = widget.valor;
    if (valor != null && texto == dataBr(valor)) return null;
    final data = lerDataBr(texto);
    if (data == null) return 'Data inválida. Use dd/mm/aaaa.';
    if (!_noIntervalo(data)) {
      return 'Use uma data entre ${_primeiraData.year} e ${_ultimaData.year}.';
    }
    return null;
  }

  Future<void> _abrirCalendario() async {
    final atual = widget.valor;
    final escolhida = await showDatePicker(
      context: context,
      initialDate: atual != null && _noIntervalo(atual)
          ? atual
          : DateTime.now(),
      firstDate: _primeiraData,
      lastDate: _ultimaData,
      locale: const Locale('pt', 'BR'),
    );
    if (escolhida == null || !mounted) return;
    _texto.text = dataBr(escolhida);
    widget.aoMudar(soData(escolhida));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return TextFormField(
      controller: _texto,
      keyboardType: TextInputType.number,
      inputFormatters: [FormatadorData()],
      autovalidateMode: AutovalidateMode.onUnfocus,
      validator: _validar,
      onChanged: _digitou,
      decoration: InputDecoration(
        labelText: widget.rotulo,
        hintText: 'dd/mm/aaaa',
        errorText: widget.erro,
        errorMaxLines: 3,
        suffixIcon: IconButton(
          tooltip: 'Abrir calendário',
          icon: const Icon(Icons.calendar_today, size: 18),
          onPressed: _abrirCalendario,
        ),
      ),
    );
  }
}

void avisar(BuildContext context, String mensagem) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(mensagem), behavior: SnackBarBehavior.floating),
    );
}

/// Ícone que copia [texto] e mostra [aviso].
class BotaoCopiar extends StatelessWidget {
  const BotaoCopiar({
    required this.texto,
    required this.dica,
    required this.aviso,
    super.key,
  });

  final String texto;
  final String dica;
  final String aviso;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: dica,
    icon: const Icon(Icons.copy, size: 18),
    visualDensity: VisualDensity.compact,
    onPressed: () async {
      await Clipboard.setData(ClipboardData(text: texto));
      if (context.mounted) avisar(context, aviso);
    },
  );
}

/// Itens por página nas listas do app, como na página pública (`POR_PAGINA`).
const porPagina = 50;

/// A página [pagina] (a partir de 1) de [lista], em páginas de [tamanho].
/// Página fora do intervalo (a lista encolheu com a busca) vira a última.
({List<T> itens, int pagina, int paginas}) paginar<T>(
  List<T> lista,
  int pagina, {
  int tamanho = porPagina,
}) {
  final paginas = lista.isEmpty ? 1 : (lista.length + tamanho - 1) ~/ tamanho;
  final atual = pagina.clamp(1, paginas);
  final inicio = (atual - 1) * tamanho;
  return (
    itens: lista.sublist(inicio, (inicio + tamanho).clamp(0, lista.length)),
    pagina: atual,
    paginas: paginas,
  );
}

/// "← Anterior", "Página X de Y" e "Próxima →", como na página pública.
/// Com uma página só, não aparece.
class Paginacao extends StatelessWidget {
  const Paginacao({
    required this.pagina,
    required this.paginas,
    required this.aoMudar,
    super.key,
  });

  final int pagina;
  final int paginas;
  final ValueChanged<int> aoMudar;

  @override
  Widget build(BuildContext context) {
    if (paginas <= 1) return const SizedBox.shrink();
    return Semantics(
      container: true,
      label: 'Páginas',
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          if (pagina > 1)
            OutlinedButton(
              onPressed: () => aoMudar(pagina - 1),
              child: const Text('← Anterior'),
            ),
          Text(
            'Página $pagina de $paginas',
            style: const TextStyle(color: Cores.textoFraco),
          ),
          if (pagina < paginas)
            OutlinedButton(
              onPressed: () => aoMudar(pagina + 1),
              child: const Text('Próxima →'),
            ),
        ],
      ),
    );
  }
}
