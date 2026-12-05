/**
 * RN05: os 6 tipos de instituição pedidos pela Divisão em 05/12/2026 (premissa
 * da D29), na mesma ordem e com os mesmos rótulos do app (`TipoConcedente`).
 * Os 9 tipos anteriores continuam no banco até a concedente ser salva de novo:
 * `normalizarTipo` os converte na leitura, como o app.
 */
export const TIPOS: [string, string][] = [
  ['privada', 'Instituição Privada'],
  ['publica', 'Instituição Pública'],
  ['ensino', 'Instituição de Ensino'],
  ['ong_oscip', 'OSCIP/ONG'],
  ['profissional_liberal', 'Profissional Liberal'],
  ['integradora', 'Integradora'],
];

const VALIDOS = new Set(TIPOS.map(([valor]) => valor));
const ROTULOS = new Map(TIPOS);

/** Tipos antigos → novos. "Outros" e valor desconhecido viram Privada (D29). */
export const TIPOS_LEGADOS: Record<string, string> = {
  empresa_privada: 'privada',
  microempresa: 'privada',
  outros: 'privada',
  orgao_publico: 'publica',
  ensino_privada: 'ensino',
  ensino_publica: 'ensino',
  agente_integracao: 'integradora',
};

export function normalizarTipo(tipo: unknown): string {
  if (typeof tipo === 'string' && VALIDOS.has(tipo)) return tipo;
  return (typeof tipo === 'string' && TIPOS_LEGADOS[tipo]) || 'privada';
}

export const rotuloTipo = (tipo: unknown): string => ROTULOS.get(normalizarTipo(tipo))!;
