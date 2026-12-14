/**
 * RF07: leitura das planilhas internas da Divisão (convênios privados e públicos).
 *
 * Só converte as células em registros; as regras ficam em `importacaoPlanilhas.ts`.
 * Formatos conhecidos (D8, analisados em 19 e 20/11/2026):
 * - **Privados AAAA**: cabeçalho na linha 1; colunas Código, Razão social, Nome Fantasia,
 *   Início, Término, Número do Processo, Cidade, UF, TIPO, Ramo de Atividade, Objeto, CNPJ,
 *   ETAPA, E-mail empresa e "Tipo" (novo ou renovação).
 * - **Convênios AAAA** (públicos de 2024 em diante): cabeçalho na linha 2, com STATUS em relato.
 * - **Convênios 2023** (públicos): bloco de título nas linhas 1 a 7 e cabeçalho na linha 9.
 * - **Processos arquivados**: Nº do processo e justificativa do arquivamento.
 * - **Esqueleto** (planilha única da Divisão, recebida em 14/12/2026): uma aba com qualquer
 *   nome, reconhecida pela coluna "Nº do convênio"; as colunas são as da planilha "esqueleto"
 *   de 05/12/2026 (PD01, PD03), as mesmas da exportação do app (PD08). Curso e E-mail
 *   adicional se repetem (até 3 colunas de cada). O ano de cada linha vem do nº do convênio.
 * O cabeçalho é achado pela primeira linha que tem a coluna CNPJ (ou CPF/CNPJ); o nome das
 * colunas é comparado sem acento nem caixa. Linhas ocultas por filtro também entram.
 */
import ExcelJS from 'exceljs';

export type Modelo = 'privado' | 'publico' | 'esqueleto';

/** Uma linha de convênio, com o texto das células já limpo. Datas em ISO ou `null`. */
export interface LinhaPlanilha {
  modelo: Modelo;
  aba: string;
  ano: number;
  linha: number;
  codigo: string;
  razaoSocial: string;
  nomeFantasia: string;
  documento: string;
  inicio: string | null;
  fim: string | null;
  /** Texto de data que não pôde ser lido. */
  dataIlegivel: string | null;
  processo: string;
  cidade: string;
  uf: string;
  tipo: string;
  ramo: string;
  objeto: string;
  /** ETAPA (privados) ou STATUS (públicos), como está na planilha. */
  andamento: string;
  email: string;
  resolucao: string;
  instrumento: string;
  observacoes: string;
  // Só no formato esqueleto (PD01, PD03):
  solicitante: string;
  emailUsuarioExterno: string;
  dataAberturaSei: string | null;
  /** Texto da data de abertura no SEI que não pôde ser lido. */
  aberturaIlegivel: string | null;
  processoInstituicaoPublica: string;
  numeroInstituicaoPublica: string;
  /** Texto livre da planilha, não os cursos da lista da UFF. */
  cursos: string[];
  /** Texto de cada célula; pode ter vários e-mails, que a importação separa. */
  emailsAdicionais: string[];
}

export interface LeituraPlanilhas {
  linhas: LinhaPlanilha[];
  /** Processo SEI normalizado → justificativa do arquivamento. */
  arquivados: Map<string, string>;
  /** Abas que não são de convênio de 2022 em diante (ficam fora, por decisão do cliente). */
  abasIgnoradas: string[];
}

/** Decisão do cliente em 19/11/2026: só os convênios das abas de 2022 em diante. */
export const ANO_MINIMO = 2022;

/** Sem acento, em maiúsculas, espaços simples. "Nº" e "N°" (com o sinal de grau) viram "NO". */
export const normalizarTexto = (s: string): string =>
  s.normalize('NFKD').replace(/[̀-ͯ]/g, '').replace(/°/g, 'O').toUpperCase().replace(/\s+/g, ' ').trim();

/** Nome normalizado da coluna → campo. */
const COLUNAS: Record<string, keyof LinhaPlanilha> = {
  CODIGO: 'codigo',
  'RAZAO SOCIAL': 'razaoSocial',
  'NOME FANTASIA': 'nomeFantasia',
  CNPJ: 'documento',
  'CPF/CNPJ': 'documento',
  'NO DO CONVENIO': 'codigo',
  INICIO: 'inicio',
  'DATA DE INICIO': 'inicio',
  TERMINO: 'fim',
  'DATA DE TERMINO': 'fim',
  'NUMERO DO PROCESSO': 'processo',
  'NO PROCESSO SEI': 'processo',
  'NO DO PROCESSO SEI': 'processo',
  CIDADE: 'cidade',
  'LOCALIDADE-RJ': 'cidade',
  UF: 'uf',
  TIPO: 'tipo',
  'TIPO DA INSTITUICAO': 'tipo',
  'NATUREZA JURIDICA': 'tipo',
  'RAMO DE ATIVIDADE': 'ramo',
  'RAMO ATIVIDADE': 'ramo',
  OBJETO: 'objeto',
  ETAPA: 'andamento',
  STATUS: 'andamento',
  'E-MAIL EMPRESA': 'email',
  'E-MAIL CONCEDENTE': 'email',
  'RESOLUCAO CEPEX NO': 'resolucao',
  'NO RESOLUCAO CEPEX': 'resolucao',
  'TIPO DE INSTRUMENTO': 'instrumento',
  INSTRUMENTO: 'instrumento',
  OBSERVACOES: 'observacoes',
};

/**
 * Colunas que só o formato esqueleto lê. Os privados antigos também têm "Solicitante" e
 * "Curso", mas com outro uso e sem a decisão de importá-los.
 */
const COLUNAS_ESQUELETO: Record<string, keyof LinhaPlanilha> = {
  SOLICITANTE: 'solicitante',
  'E-MAIL DO USUARIO EXTERNO': 'emailUsuarioExterno',
  'DATA DE ABERTURA NO SEI': 'dataAberturaSei',
  'NO DO PROCESSO NA INSTITUICAO PUBLICA': 'processoInstituicaoPublica',
  'NO DO CONVENIO NA INSTITUICAO PUBLICA': 'numeroInstituicaoPublica',
  CURSO: 'cursos',
  CURSOS: 'cursos',
  'E-MAIL ADICIONAL': 'emailsAdicionais',
  'E-MAILS ADICIONAIS': 'emailsAdicionais',
};

/** Campos que juntam várias colunas (e vários valores numa célula). */
const CAMPOS_LISTA = new Set<keyof LinhaPlanilha>(['cursos', 'emailsAdicionais']);

/** Texto de uma célula do exceljs (rich text, hyperlink, fórmula ou valor simples). */
export function textoCelula(v: ExcelJS.CellValue): string {
  if (v === null || v === undefined) return '';
  if (v instanceof Date) return v.toISOString().slice(0, 10);
  if (typeof v === 'object') {
    if ('richText' in v) return v.richText.map((p) => p.text).join('').trim();
    if ('text' in v && typeof v.text === 'string') return v.text.trim();
    if ('result' in v) return textoCelula(v.result as ExcelJS.CellValue);
    return '';
  }
  return String(v).replace(/\s+/g, ' ').trim();
}

const iso = (a: number, m: number, d: number): string =>
  `${String(a).padStart(4, '0')}-${String(m).padStart(2, '0')}-${String(d).padStart(2, '0')}`;

function dataValida(a: number, m: number, d: number): string | null {
  const dt = new Date(Date.UTC(a, m - 1, d));
  return dt.getUTCFullYear() === a && dt.getUTCMonth() === m - 1 && dt.getUTCDate() === d ? iso(a, m, d) : null;
}

/**
 * Data de uma célula: data do Excel, número de série (entre 1955 e 2118) ou texto
 * `dd/mm/aaaa` (ou `dd/mm/aa`, sempre 20aa). Vazio é `null`; o resto lança erro.
 */
export function lerDataCelula(v: ExcelJS.CellValue): string | null {
  if (v === null || v === undefined || v === '') return null;
  if (typeof v === 'object' && !(v instanceof Date) && 'result' in v) {
    return lerDataCelula(v.result as ExcelJS.CellValue);
  }
  if (v instanceof Date) {
    const ano = v.getUTCFullYear();
    if (Number.isNaN(v.getTime()) || ano < 1900 || ano > 2100) throw new Error('data ilegível');
    return iso(ano, v.getUTCMonth() + 1, v.getUTCDate());
  }
  if (typeof v === 'number') {
    if (v < 20000 || v > 80000) throw new Error(`data ilegível: ${v}`);
    const dt = new Date(Date.UTC(1899, 11, 30) + Math.round(v) * 86_400_000);
    return iso(dt.getUTCFullYear(), dt.getUTCMonth() + 1, dt.getUTCDate());
  }
  const s = textoCelula(v);
  if (!s) return null;
  const m = /^(\d{1,2})\/(\d{1,2})\/(\d{2}|\d{4})$/.exec(s);
  const data = m && dataValida(m[3].length === 2 ? 2000 + Number(m[3]) : Number(m[3]), Number(m[2]), Number(m[1]));
  if (!data) throw new Error(`data ilegível: ${s}`);
  return data;
}

/**
 * CNPJ/CPF da célula, sem máscara. Número (o Excel perde o zero à esquerda) é completado
 * até 14 dígitos, ou 11 se só couber como CPF.
 */
export function lerDocumento(v: ExcelJS.CellValue): string {
  if (typeof v === 'number') {
    const s = String(Math.round(v));
    return s.length > 11 ? s.padStart(14, '0') : s.padStart(11, '0');
  }
  // Tira máscara e sujeira: hífen invisível, travessão, vírgula, colchete.
  return textoCelula(v)
    .normalize('NFKD')
    .replace(/[^A-Za-z0-9]/g, '')
    .toUpperCase();
}

/** Abas de convênio: "Privados AAAA" ou "Convênios AAAA". */
function classificarAba(nome: string): { modelo: Modelo; ano: number } | null {
  const m = /^(PRIVADOS|CONVENIOS) (\d{4})$/.exec(normalizarTexto(nome));
  if (!m) return null;
  return { modelo: m[1] === 'PRIVADOS' ? 'privado' : 'publico', ano: Number(m[2]) };
}

function linhaDoCabecalho(ws: ExcelJS.Worksheet): number | null {
  for (let n = 1; n <= Math.min(15, ws.rowCount); n++) {
    const row = ws.getRow(n);
    for (let c = 1; c <= row.cellCount; c++) {
      if (['CNPJ', 'CPF/CNPJ'].includes(normalizarTexto(textoCelula(row.getCell(c).value)))) return n;
    }
  }
  return null;
}

/** O formato esqueleto é reconhecido pela coluna "Nº do convênio", e não pelo nome da aba. */
function ehEsqueleto(ws: ExcelJS.Worksheet): boolean {
  const cab = linhaDoCabecalho(ws);
  if (!cab) return false;
  let achou = false;
  ws.getRow(cab).eachCell((cell) => {
    if (normalizarTexto(textoCelula(cell.value)) === 'NO DO CONVENIO') achou = true;
  });
  return achou;
}

/** Ano da linha do esqueleto: o do nº do convênio, senão o da abertura no SEI ou do início. */
function anoDaLinha(l: LinhaPlanilha): number {
  const m = /(\d{4})\s*$/.exec(l.codigo);
  if (m) return Number(m[1]);
  const data = l.dataAberturaSei ?? l.inicio;
  return data ? Number(data.slice(0, 4)) : 0;
}

/** `ano` nulo: formato esqueleto, com o ano tirado de cada linha. */
function lerAbaDeConvenios(ws: ExcelJS.Worksheet, modelo: Modelo, ano: number | null): LinhaPlanilha[] {
  const cab = linhaDoCabecalho(ws);
  if (!cab) return [];
  const colunas = new Map<number, keyof LinhaPlanilha>();
  let colunaOutraLocalidade: number | null = null;
  ws.getRow(cab).eachCell((cell, col) => {
    const bruto = textoCelula(cell.value);
    const nome = normalizarTexto(bruto);
    let campo: keyof LinhaPlanilha | undefined;
    if (modelo === 'esqueleto') campo = COLUNAS_ESQUELETO[nome] ?? COLUNAS[nome];
    // Nos privados há "TIPO" (natureza) e "Tipo" (novo ou renovação): só a caixa distingue.
    else campo = bruto === 'Tipo' ? 'instrumento' : COLUNAS[nome];
    if (campo && (CAMPOS_LISTA.has(campo) || ![...colunas.values()].includes(campo))) colunas.set(col, campo);
    if (nome === 'OUTRA LOCALIDADE') colunaOutraLocalidade = col;
  });

  const linhas: LinhaPlanilha[] = [];
  ws.eachRow({ includeEmpty: false }, (row, n) => {
    if (n <= cab) return;
    const l: LinhaPlanilha = {
      modelo, aba: ws.name, ano: ano ?? 0, linha: n, codigo: '', razaoSocial: '', nomeFantasia: '', documento: '',
      inicio: null, fim: null, dataIlegivel: null, processo: '', cidade: '', uf: '', tipo: '', ramo: '',
      objeto: '', andamento: '', email: '', resolucao: '', instrumento: '', observacoes: '',
      solicitante: '', emailUsuarioExterno: '', dataAberturaSei: null, aberturaIlegivel: null,
      processoInstituicaoPublica: '', numeroInstituicaoPublica: '', cursos: [], emailsAdicionais: [],
    };
    for (const [col, campo] of colunas) {
      const v = row.getCell(col).value;
      if (campo === 'cursos' || campo === 'emailsAdicionais') {
        for (const item of textoCelula(v).split(';')) {
          const t = item.trim();
          if (t && !l[campo].includes(t)) l[campo].push(t);
        }
      } else if (campo === 'dataAberturaSei') {
        try {
          l.dataAberturaSei = lerDataCelula(v);
        } catch {
          l.aberturaIlegivel = textoCelula(v) || String(v);
        }
      } else if (campo === 'inicio' || campo === 'fim') {
        try {
          l[campo] = lerDataCelula(v);
        } catch {
          l.dataIlegivel ??= textoCelula(v) || String(v);
        }
      } else if (campo === 'documento') {
        l.documento = lerDocumento(v);
      } else {
        (l[campo] as string) = textoCelula(v);
      }
    }
    if (!l.cidade && colunaOutraLocalidade) l.cidade = textoCelula(row.getCell(colunaOutraLocalidade).value);
    if (ano === null) l.ano = anoDaLinha(l);
    // Linha sem nome, código nem documento é sobra de formatação.
    if (l.razaoSocial || l.codigo || l.documento) linhas.push(l);
  });
  return linhas;
}

/** Nº do processo SEI normalizado (`23069.123456/2024-01`), ou '' se não estiver no formato. */
export function normalizarProcesso(s: string): string {
  const m = /^(\d{5})\.?(\d{6})\/?(\d{4})-?(\d{2})$/.exec(s.replace(/\s/g, ''));
  return m ? `${m[1]}.${m[2]}/${m[3]}-${m[4]}` : '';
}

function lerArquivados(ws: ExcelJS.Worksheet, arquivados: Map<string, string>): void {
  let colProcesso = 0;
  let colJustificativa = 0;
  ws.getRow(1).eachCell((cell, col) => {
    const nome = normalizarTexto(textoCelula(cell.value));
    if (nome.includes('PROCESSO')) colProcesso = col;
    if (nome.includes('JUSTIFICATIVA')) colJustificativa = col;
  });
  if (!colProcesso) return;
  ws.eachRow({ includeEmpty: false }, (row, n) => {
    if (n === 1) return;
    const processo = normalizarProcesso(textoCelula(row.getCell(colProcesso).value));
    if (!processo) return;
    arquivados.set(processo, colJustificativa ? textoCelula(row.getCell(colJustificativa).value) : '');
  });
}

/** Lê um ou mais arquivos (.xlsx ou .xlsm). As macros do .xlsm não são executadas. */
export async function lerPlanilhas(arquivos: Buffer[]): Promise<LeituraPlanilhas> {
  const leitura: LeituraPlanilhas = { linhas: [], arquivados: new Map(), abasIgnoradas: [] };
  for (const arquivo of arquivos) {
    const wb = new ExcelJS.Workbook();
    await wb.xlsx.load(arquivo as unknown as ArrayBuffer);
    for (const ws of wb.worksheets) {
      if (normalizarTexto(ws.name).includes('ARQUIVAD')) {
        lerArquivados(ws, leitura.arquivados);
        continue;
      }
      const aba = classificarAba(ws.name);
      if (aba && aba.ano >= ANO_MINIMO) leitura.linhas.push(...lerAbaDeConvenios(ws, aba.modelo, aba.ano));
      else if (!aba && ehEsqueleto(ws)) leitura.linhas.push(...lerAbaDeConvenios(ws, 'esqueleto', null));
      else leitura.abasIgnoradas.push(ws.name);
    }
  }
  return leitura;
}
