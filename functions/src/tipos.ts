/**
 * RN05: os 7 tipos de instituição definidos pela Divisão em 07/12/2026 (D29), na
 * mesma ordem e com os mesmos rótulos do app (`TipoConcedente`). Os tipos
 * anteriores continuam no banco até a concedente ser salva de novo:
 * `normalizarTipo` os converte na leitura, como o app.
 */
export const TIPOS: [string, string][] = [
  ['privada', 'Instituição Privada'],
  ['publica', 'Instituição Pública'],
  ['ensino', 'Instituição de Ensino'],
  ['profissional_liberal', 'Profissional Liberal'],
  ['integradora', 'Integradora'],
  ['mei', 'MEI'],
  ['outros', 'Outros'],
];

const VALIDOS = new Set(TIPOS.map(([valor]) => valor));
const ROTULOS = new Map(TIPOS);

/** Tipos antigos → novos. ONG/OSCIP e valor desconhecido viram Outros (D29). */
export const TIPOS_LEGADOS: Record<string, string> = {
  empresa_privada: 'privada',
  microempresa: 'privada',
  orgao_publico: 'publica',
  ensino_privada: 'ensino',
  ensino_publica: 'ensino',
  agente_integracao: 'integradora',
  ong_oscip: 'outros',
};

export function normalizarTipo(tipo: unknown): string {
  if (typeof tipo === 'string' && VALIDOS.has(tipo)) return tipo;
  return (typeof tipo === 'string' && TIPOS_LEGADOS[tipo]) || 'outros';
}

export const rotuloTipo = (tipo: unknown): string => ROTULOS.get(normalizarTipo(tipo))!;
