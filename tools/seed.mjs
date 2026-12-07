// Dados fictícios para o Emulator Suite. Uso: npm run seed (com os emuladores no ar).
// Nenhum dado real: nomes inventados e CNPJs gerados com dígito verificador válido.
import { getApps, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';

// Alvo: emulador (padrão) ou o projeto dev na nuvem (SEED_ALVO=nuvem, ver docs/DEMO-NUVEM.md).
const nuvem = process.env.SEED_ALVO === 'nuvem';
let senha = 'senha-de-teste';
if (nuvem) {
  const { FIREBASE_PROJECT_ID: projeto, SEED_SENHA, CONFIRMO_NUVEM } = process.env;
  if (!projeto || CONFIRMO_NUVEM !== 'sim' || (SEED_SENHA ?? '').length < 12) {
    console.error('Nuvem exige FIREBASE_PROJECT_ID, CONFIRMO_NUVEM=sim e SEED_SENHA com 12+ caracteres.');
    process.exit(1);
  }
  if (projeto.startsWith('demo-') || /prod/i.test(projeto)) {
    console.error('Recusado: o seed da nuvem é só para o projeto dev.');
    process.exit(1);
  }
  senha = SEED_SENHA;
  if (!getApps().length) initializeApp({ projectId: projeto });
} else {
  process.env.FIRESTORE_EMULATOR_HOST ??= '127.0.0.1:8080';
  process.env.FIREBASE_AUTH_EMULATOR_HOST ??= '127.0.0.1:9099';
  if (!getApps().length) initializeApp({ projectId: 'demo-estagios-uff' });
}

const auth = getAuth();
const db = getFirestore();

// --- usuários: um da Divisão (claim) e um sem papel, para mostrar o bloqueio (RN04) ---
async function usuario(uid, email, claims) {
  await auth.deleteUser(uid).catch(() => {});
  await auth.createUser({ uid, email, password: senha });
  if (claims) await auth.setCustomUserClaims(uid, claims);
}
await usuario('divisao-dev', 'divisao@exemplo.test', { divisao: true });
await usuario('externo-dev', 'externo@exemplo.test', null);

// --- CNPJ com dígito verificador válido ---
function cnpj(base12) {
  const dv = (s, pesos) => {
    const r = [...s].reduce((a, c, i) => a + (c.charCodeAt(0) - 48) * pesos[i], 0) % 11;
    return r < 2 ? '0' : String(11 - r);
  };
  const p1 = [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2];
  const d1 = dv(base12, p1);
  return base12 + d1 + dv(base12 + d1, [6, ...p1]);
}

const dia = (n) => {
  const d = new Date();
  d.setDate(d.getDate() + n);
  return d.toISOString().slice(0, 10);
};

const concedentes = [
  { id: 'c1', documento: cnpj('112223330001'), razao_social: 'Alfa Tecnologia Fictícia Ltda', nome_fantasia: 'Alfa Tech', tipo: 'privada', uf: 'RJ', cidade: 'Niterói', ramo_atividade: 'Software', email: 'estagio@alfa.exemplo.test' },
  { id: 'c2', documento: cnpj('220334440001'), razao_social: 'Instituto Beta de Ensino Fictício', nome_fantasia: 'Instituto Beta', tipo: 'ensino', uf: 'RJ', cidade: 'Rio de Janeiro', ramo_atividade: 'Educação', email: '' },
  { id: 'c3', documento: cnpj('330445550001'), razao_social: 'Prefeitura Municipal de Gama Fictícia', nome_fantasia: '', tipo: 'publica', uf: 'RJ', cidade: 'Gama', ramo_atividade: 'Administração pública', email: '' },
  { id: 'c4', documento: cnpj('440556660001'), razao_social: 'ONG Delta Solidária', nome_fantasia: 'Delta Solidária', tipo: 'outros', uf: 'SP', cidade: 'São Paulo', ramo_atividade: 'Assistência social', email: '' },
  { id: 'c5', documento: '52998224725', razao_social: 'Marina Exemplo (profissional liberal)', nome_fantasia: '', tipo: 'profissional_liberal', uf: 'RJ', cidade: 'Niterói', ramo_atividade: 'Psicologia', email: '' },
  { id: 'c6', documento: cnpj('660778880001'), razao_social: 'Agência Épsilon de Integração Ltda', nome_fantasia: 'Épsilon', tipo: 'integradora', uf: 'MG', cidade: 'Belo Horizonte', ramo_atividade: 'Integração de estágios', email: '' },
  { id: 'c7', documento: cnpj('770889990001'), razao_social: 'Zeta Consultoria Fictícia MEI', nome_fantasia: 'Zeta Consultoria', tipo: 'mei', uf: 'RJ', cidade: 'Niterói', ramo_atividade: 'Consultoria administrativa', email: '' },
];

const base = {
  resolucao_cep: '', resolucao_cep_url: '', objeto: 'Realização de estágio obrigatório e não obrigatório por estudantes da UFF.',
  minuta: 'padrao_uff', origem: 'concedente', observacoes_internas: '', finalizado_em: null,
  data_abertura_sei: null, email_usuario_externo: '', emails_adicionais: [], cursos: [], solicitante: '',
  processo_instituicao_publica: '', numero_instituicao_publica: '',
};
const nome = Object.fromEntries(concedentes.map((c) => [c.id, c.nome_fantasia || c.razao_social]));

const convenios = [
  { id: 'v1', c: 'c1', numero: 'PR-212/2026', processo_sei: '23069.179497/2026-46', situacao: 'finalizado', inicio_vigencia: dia(-120), fim_vigencia: dia(1700), objeto: 'Estágio em desenvolvimento de software.', finalizado_em: dia(-125), resolucao_cep: '412/2026', data_abertura_sei: dia(-150), email_usuario_externo: 'rh@alfa.exemplo.test', emails_adicionais: ['estagio@alfa.exemplo.test'], cursos: ['Ciência da Computação (Bacharelado) — Niterói', 'Sistemas de Informação (Bacharelado) — Niterói'], solicitante: 'Coordenação de Ciência da Computação' },
  { id: 'v2', c: 'c2', numero: 'PR-087/2021', processo_sei: '23069.044120/2021-11', situacao: 'finalizado', inicio_vigencia: dia(-1800), fim_vigencia: dia(-60) },
  { id: 'v3', c: 'c3', numero: 'PU-301/2026', processo_sei: '23069.210033/2026-02', situacao: 'finalizado', inicio_vigencia: dia(45), fim_vigencia: dia(1800), minuta: 'externa', origem: 'uff', finalizado_em: dia(-3), processo_instituicao_publica: 'PMG-0457/2026', numero_instituicao_publica: '018/2026', resolucao_cep: '431/2026', cursos: ['Pedagogia (Licenciatura) — Niterói', 'Serviço Social (Bacharelado) — Niterói'] },
  { id: 'v4', c: 'c4', numero: '', processo_sei: '23069.230001/2026-77', situacao: 'em_tramitacao', inicio_vigencia: null, fim_vigencia: null, observacoes_internas: 'Aguardando a assinatura da concedente.', data_abertura_sei: dia(-20), email_usuario_externo: 'contato@delta.exemplo.test', cursos: ['Serviço Social (Bacharelado) — Campos dos Goytacazes'] },
  { id: 'v5', c: 'c5', numero: 'PR-150/2024', processo_sei: '', situacao: 'finalizado', inicio_vigencia: dia(-600), fim_vigencia: dia(25) },
  { id: 'v6', c: 'c6', numero: 'PR-199/2025', processo_sei: '23069.099911/2025-30', situacao: 'cancelado', inicio_vigencia: null, fim_vigencia: null, observacoes_internas: 'Cancelado: cadastrado em duplicidade.' },
  { id: 'v7', c: 'c1', numero: 'PR-044/2023', processo_sei: '23069.030500/2023-90', situacao: 'finalizado', inicio_vigencia: dia(-900), fim_vigencia: dia(900) },
  { id: 'v9', c: 'c7', numero: 'PR-031/2026', processo_sei: '23069.150210/2026-08', situacao: 'finalizado', inicio_vigencia: dia(-30), fim_vigencia: dia(1795) },
  { id: 'v8', c: 'c2', numero: '', processo_sei: '23069.241188/2026-15', situacao: 'com_pendencia', inicio_vigencia: null, fim_vigencia: null, observacoes_internas: 'Falta o contrato social atualizado.', data_abertura_sei: dia(-12), email_usuario_externo: 'secretaria@beta.exemplo.test', solicitante: 'Coordenação de Pedagogia' },
];

// PD05/D33: as 16 etapas de cada percurso, na ordem; os concluídos passaram por todas.
// Instituição Pública começa com a documentação incluída; os demais tipos, com a recebida.
const comuns = [
  'analise', 'documentacao_pendencia', 'verificar_cadastro_externo', 'termo_preparado',
  'disponivel_assinatura_concedente', 'assinatura_concedente', 'disponivel_assinatura_pro_reitora',
  'assinatura_pro_reitor', 'despacho_elaborado', 'despacho_assinado_chefia', 'despacho_assinado_pro_reitora',
  'enviado_cepex', 'extrato_elaborado', 'extrato_assinado_chefia', 'extrato_enviado_bs',
];
const comDatas = (lista) => lista.map((etapa, i) => [etapa, -150 + i * 2]);
const percurso = {
  privado: comDatas(['documentacao_recebida', ...comuns]),
  publico: comDatas(['documentacao_incluida', ...comuns]),
};
const tipoDe = Object.fromEntries(concedentes.map((c) => [c.id, c.tipo]));
// Em andamento: até onde cada um chegou.
const etapasDe = { v4: percurso.privado.slice(0, 6), v8: percurso.privado.slice(0, 3) };

for (const c of concedentes) {
  const { id, ...dados } = c;
  await db.collection('concedentes').doc(id).set(dados);
}

for (const v of convenios) {
  const { id, c, ...dados } = v;
  const ref = db.collection('convenios').doc(id);
  const etapasPadrao = tipoDe[c] === 'publica' ? percurso.publico : percurso.privado;
  const etapas = etapasDe[id] ?? (v.situacao === 'finalizado' ? etapasPadrao : []);
  // Cópia da etapa atual (PD06), como o app grava ao registrar uma etapa.
  const ultima = etapas.at(-1);
  await ref.set({
    ...base, ...dados, concedente_id: c, concedente_nome: nome[c],
    etapa_atual: ultima ? ultima[0] : null, etapa_atual_data: ultima ? dia(ultima[1]) : null,
  });
  await ref.collection('historico').doc('criado').set({ por: 'divisao-dev', por_nome: 'divisao@exemplo.test', em: FieldValue.serverTimestamp(), acao: 'criado', campos: [] });
  for (const [i, [etapa, deslocamento]] of etapas.entries()) {
    await ref.collection('etapas').doc('e' + i).set({ etapa, data: dia(deslocamento), observacao: '' });
  }
}
console.log(`Seed fictício aplicado: 2 usuários, ${concedentes.length} concedentes, ${convenios.length} convênios.`);
