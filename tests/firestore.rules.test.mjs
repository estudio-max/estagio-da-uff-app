import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  addDoc,
  collection,
  collectionGroup,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  serverTimestamp,
  setDoc,
  updateDoc,
  writeBatch,
} from 'firebase/firestore';

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-estagios-uff',
    firestore: { rules: readFileSync('firestore.rules', 'utf8') },
  });
});

beforeEach(() => env.clearFirestore());
after(() => env.cleanup());

const anonimo = () => env.unauthenticatedContext().firestore();
const semPapel = () => env.authenticatedContext('u1').firestore();
const divisao = () => env.authenticatedContext('d1', { divisao: true }).firestore();

const concedente = {
  documento: '11222333000181',
  razao_social: 'Empresa Fictícia Ltda',
  tipo: 'privada',
  uf: 'RJ',
  cidade: 'Niterói',
};

const convenio = {
  concedente_id: 'c1',
  concedente_nome: 'Empresa Fictícia Ltda',
  numero: 'PR-001/2026',
  minuta: 'padrao_uff',
  origem: 'concedente',
  situacao: 'finalizado',
  inicio_vigencia: '2026-01-01',
  fim_vigencia: '2030-12-31',
};

const semar = (db, caminho, dados) =>
  env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), caminho), dados));

// --- RN04: só a Divisão lê e escreve ---

for (const [nome, db] of [['anônimo', anonimo], ['autenticado sem papel', semPapel]]) {
  test(`${nome} não lê convênios nem concedentes`, async () => {
    await assertFails(getDocs(collection(db(), 'convenios')));
    await assertFails(getDocs(collection(db(), 'concedentes')));
  });
  test(`${nome} não escreve convênio nem concedente`, async () => {
    await assertFails(addDoc(collection(db(), 'convenios'), convenio));
    await assertFails(addDoc(collection(db(), 'concedentes'), concedente));
  });
}

test('divisão lê e cria concedente e convênio', async () => {
  const db = divisao();
  await assertSucceeds(addDoc(collection(db, 'concedentes'), concedente));
  await assertSucceeds(addDoc(collection(db, 'convenios'), convenio));
  await assertSucceeds(getDocs(collection(db, 'convenios')));
});

test('ninguém exclui: convênio errado vira cancelado', async () => {
  await semar(null, 'convenios/x', convenio);
  await semar(null, 'concedentes/c1', concedente);
  await assertFails(deleteDoc(doc(divisao(), 'convenios/x')));
  await assertFails(deleteDoc(doc(divisao(), 'concedentes/c1')));
  await assertSucceeds(updateDoc(doc(divisao(), 'convenios/x'), { situacao: 'cancelado' }));
});

test('outras coleções seguem fechadas, até para a divisão', async () => {
  await assertFails(getDocs(collection(divisao(), 'qualquer')));
});

// --- Invariantes (no Django, constraints do banco) ---

test('fim antes do início é barrado', async () => {
  await assertFails(
    addDoc(collection(divisao(), 'convenios'), {
      ...convenio,
      inicio_vigencia: '2026-05-01',
      fim_vigencia: '2026-04-01',
    }),
  );
});

for (const campo of ['numero', 'inicio_vigencia', 'fim_vigencia']) {
  test(`finalizado exige ${campo}`, async () => {
    const vazio = campo === 'numero' ? '' : null;
    await assertFails(addDoc(collection(divisao(), 'convenios'), { ...convenio, [campo]: vazio }));
  });
}

test('em tramitação pode ficar sem número e datas', async () => {
  const rascunho = {
    ...convenio,
    numero: '',
    situacao: 'em_tramitacao',
    inicio_vigencia: null,
    fim_vigencia: null,
  };
  await assertSucceeds(addDoc(collection(divisao(), 'convenios'), rascunho));
  await assertSucceeds(addDoc(collection(divisao(), 'convenios'), rascunho));
});

test('situação, minuta e origem fora da lista são barradas', async () => {
  for (const ruim of [{ situacao: 'publicado' }, { minuta: 'x' }, { origem: 'x' }]) {
    await assertFails(addDoc(collection(divisao(), 'convenios'), { ...convenio, ...ruim }));
  }
});

test('concedente: tipo fora dos 7 da RN05 e documento ausente são barrados', async () => {
  await assertFails(addDoc(collection(divisao(), 'concedentes'), { ...concedente, tipo: 'x' }));
  await assertFails(addDoc(collection(divisao(), 'concedentes'), { ...concedente, documento: null }));
  await assertFails(addDoc(collection(divisao(), 'concedentes'), { ...concedente, documento: '123' }));
});

test('D29: os 7 tipos novos são aceitos; os antigos e OSCIP/ONG não são mais gravados', async () => {
  for (const tipo of ['privada', 'publica', 'ensino', 'profissional_liberal', 'integradora', 'mei', 'outros']) {
    await assertSucceeds(addDoc(collection(divisao(), 'concedentes'), { ...concedente, tipo }));
  }
  for (const tipo of ['empresa_privada', 'orgao_publico', 'agente_integracao', 'microempresa', 'ong_oscip']) {
    await assertFails(addDoc(collection(divisao(), 'concedentes'), { ...concedente, tipo }));
  }
});

test('D31: com pendência é situação válida, sem exigir número e datas', async () => {
  await assertSucceeds(addDoc(collection(divisao(), 'convenios'), {
    ...convenio, situacao: 'com_pendencia', numero: '', inicio_vigencia: null, fim_vigencia: null,
  }));
});

test('PD01: e-mails adicionais e cursos são listas', async () => {
  const novos = { emails_adicionais: ['rh@exemplo.test'], cursos: ['Direito (Bacharelado) — Niterói'] };
  await assertSucceeds(addDoc(collection(divisao(), 'convenios'), { ...convenio, ...novos }));
  await assertFails(addDoc(collection(divisao(), 'convenios'), { ...convenio, cursos: 'Direito' }));
  await assertFails(addDoc(collection(divisao(), 'convenios'), { ...convenio, emails_adicionais: 'a@b.c' }));
});

// --- RF02: etapas ---

test('PD12: o app não grava avisos da importação; só esvazia a lista e guarda os resolvidos', async () => {
  const db = divisao();
  await assertFails(setDoc(doc(db, 'convenios/novo'), { ...convenio, avisos_importacao: ['inventado'] }));
  await assertSucceeds(setDoc(doc(db, 'convenios/vazio'), { ...convenio, avisos_importacao: [], avisos_resolvidos: [] }));

  await semar(db, 'convenios/x', { ...convenio, avisos_importacao: ['data ilegível: 10/21/2025; ficou sem datas'] });
  // Salvar o formulário mantém os avisos como estão.
  await assertSucceeds(updateDoc(doc(db, 'convenios/x'), { objeto: 'Estágio' }));
  await assertFails(updateDoc(doc(db, 'convenios/x'), { avisos_importacao: ['outro'] }));
  await assertFails(updateDoc(doc(db, 'convenios/x'), { avisos_resolvidos: 'texto' }));
  await assertSucceeds(
    updateDoc(doc(db, 'convenios/x'), {
      avisos_importacao: [],
      avisos_resolvidos: ['data ilegível: 10/21/2025; ficou sem datas'],
    }),
  );
});

test('PD12: ao salvar a concedente, o app tira só os avisos de CPF/CNPJ da lista', async () => {
  const db = divisao();
  const data = 'data ilegível: 10/21/2025; ficou sem datas';
  const cnpj = 'CNPJ/CPF inválido (29648478000105); concedente ficou sem documento';
  await semar(db, 'convenios/z', { ...convenio, avisos_importacao: [data, cnpj] });
  // Trocar um aviso por outro, ou acrescentar um, continua proibido.
  await assertFails(updateDoc(doc(db, 'convenios/z'), { avisos_importacao: [data, 'inventado'] }));
  await assertFails(updateDoc(doc(db, 'convenios/z'), { avisos_importacao: [data, cnpj, 'inventado'] }));
  await assertSucceeds(updateDoc(doc(db, 'convenios/z'), { avisos_importacao: [data], avisos_resolvidos: [cnpj] }));
});

test('PD05/D33: as etapas dos dois percursos são aceitas; as antigas não são mais gravadas', async () => {
  await semar(null, 'convenios/y', convenio);
  const etapas = collection(divisao(), 'convenios/y/etapas');
  for (const etapa of ['documentacao_pendencia', 'verificar_cadastro_externo', 'disponivel_assinatura_concedente',
    'disponivel_assinatura_pro_reitora', 'despacho_elaborado', 'despacho_assinado_chefia',
    'despacho_assinado_pro_reitora', 'enviado_cepex', 'extrato_elaborado', 'extrato_assinado_chefia',
    'extrato_enviado_bs', 'assinatura_pro_reitor', 'documentacao_incluida']) {
    await assertSucceeds(addDoc(etapas, { etapa, data: '2026-09-01', observacao: '' }));
  }
  for (const etapa of ['ratificacao', 'extrato_bs', 'outra']) {
    await assertFails(addDoc(etapas, { etapa, data: '2026-09-01' }));
  }
});

test('divisão registra etapa; etapa inválida é barrada', async () => {
  await semar(null, 'convenios/x', convenio);
  const etapas = collection(divisao(), 'convenios/x/etapas');
  await assertSucceeds(addDoc(etapas, { etapa: 'analise', data: '2026-09-01', observacao: '' }));
  await assertFails(addDoc(etapas, { etapa: 'inventada', data: '2026-09-01' }));
  await assertFails(addDoc(collection(semPapel(), 'convenios/x/etapas'), { etapa: 'analise', data: '2026-09-01' }));
});

test('PD15: só a divisão exclui etapa, com a etapa atual e o histórico no mesmo lote', async () => {
  await semar(null, 'convenios/x', { ...convenio, etapa_atual: 'analise', etapa_atual_data: '2026-09-01' });
  await semar(null, 'convenios/x/etapas/e1', { etapa: 'analise', data: '2026-09-01' });
  await assertFails(deleteDoc(doc(anonimo(), 'convenios/x/etapas/e1')));
  await assertFails(deleteDoc(doc(semPapel(), 'convenios/x/etapas/e1')));
  const db = divisao();
  const lote = writeBatch(db);
  lote.delete(doc(db, 'convenios/x/etapas/e1'));
  lote.update(doc(db, 'convenios/x'), { etapa_atual: null, etapa_atual_data: null });
  lote.set(doc(collection(db, 'convenios/x/historico')), {
    por: 'd1', em: serverTimestamp(), acao: 'etapa_excluida', campos: ['analise'],
  });
  await assertSucceeds(lote.commit());
});

test('PD06: a divisão lê as etapas de todos os convênios e preenche a etapa atual', async () => {
  await semar(null, 'convenios/x', convenio);
  await semar(null, 'convenios/x/etapas/e1', { etapa: 'analise', data: '2026-09-01' });
  await assertSucceeds(getDocs(collectionGroup(divisao(), 'etapas')));
  await assertFails(getDocs(collectionGroup(semPapel(), 'etapas')));
  await assertFails(getDocs(collectionGroup(anonimo(), 'etapas')));
  await assertSucceeds(
    updateDoc(doc(divisao(), 'convenios/x'), { etapa_atual: 'analise', etapa_atual_data: '2026-09-01' }),
  );
});

// --- RF08: histórico só se acrescenta ---

test('histórico: quem e quando vêm do servidor e o registro é imutável', async () => {
  await semar(null, 'convenios/x', convenio);
  const hist = collection(divisao(), 'convenios/x/historico');
  const ok = { por: 'd1', em: serverTimestamp(), acao: 'alterado', campos: ['numero'] };
  await assertSucceeds(addDoc(hist, ok));
  await assertFails(addDoc(hist, { ...ok, por: 'outra-pessoa' }));
  await assertFails(addDoc(hist, { ...ok, em: new Date('2020-01-01') }));
  await semar(null, 'convenios/x/historico/h1', { por: 'd1', em: new Date(), acao: 'criado' });
  await assertFails(updateDoc(doc(divisao(), 'convenios/x/historico/h1'), { acao: 'x' }));
  await assertFails(deleteDoc(doc(divisao(), 'convenios/x/historico/h1')));
  await assertSucceeds(getDoc(doc(divisao(), 'convenios/x/historico/h1')));
  await assertFails(getDocs(collection(semPapel(), 'convenios/x/historico')));
});

test('alertas de vencimento: a divisão lê, ninguém grava pelo app', async () => {
  await env.withSecurityRulesDisabled((ctx) =>
    setDoc(doc(ctx.firestore(), 'convenios/x/alertas/30_2026-10-30'), {
      fim_vigencia: '2026-10-30',
      antecedencia_dias: 30,
    }),
  );
  const alerta = 'convenios/x/alertas/30_2026-10-30';
  await assertSucceeds(getDoc(doc(divisao(), alerta)));
  await assertFails(getDoc(doc(semPapel(), alerta)));
  await assertFails(setDoc(doc(divisao(), 'convenios/x/alertas/90_2026-10-30'), {
    fim_vigencia: '2026-10-30',
    antecedencia_dias: 90,
  }));
  await assertFails(deleteDoc(doc(divisao(), alerta)));
});
