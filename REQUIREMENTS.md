# REQUIREMENTS — Sistema de Estágios UFF (app Flutter + Firebase)

> **Origem:** requisitos herdados de [estudio-max/estagio-da-uff](https://github.com/estudio-max/estagio-da-uff) (versão Django), que segue como **referência funcional e de testes**. O "o quê" não muda com a plataforma; o "como" está em `ARCHITECTURE.md`.
> Status abaixo é **desta** plataforma: tudo pendente. Onde diz "referência pronta no Django", a regra já foi implementada e testada lá; os testes de lá são a especificação daqui.
> Decisão de plataforma: `docs/DECISAO-PLATAFORMA.md` (D23, D24 e D25 decididas).
>
> **Contexto: projeto piloto.** Será apresentado à PROGRAD; depois de funcional, migra para a infraestrutura da UFF. Por ora a STI é ignorada (hospedagem no Firebase, conta do Cosme). Na migração, reavaliar hospedagem, dados, LGPD e SEI com a STI.


## 1. Objetivo

Substituir o controle disperso (planilhas internas de convênios públicos e privados, página estática no site, e-mails, peticionamento no SEI) por um sistema único que:

1. Controle o ciclo de vida dos convênios de estágio com alertas proativos de vencimento.
2. Publique automaticamente os convênios vigentes (com campos seletivos definidos pela PROGRAD).
3. Reduza a barreira de entrada de empresas e instituições públicas na solicitação de convênio.
4. Em fases posteriores, conduza o TCE, aditivos, relatórios e encerramento do estágio.

Diretriz da reunião: **separar o "o quê" do "como"**. O "o quê" do processo atual se mantém; o "como" pode mudar. Entregas pequenas e frequentes (ágil); primeiro micropasso é o módulo de convênios.

## 2. Usuários

| Perfil | Fase em que entra | Papel |
|---|---|---|
| Divisão de Estágio / PROGRAD | MVP | Única com escrita no MVP. Cadastra e acompanha convênios, define o que é público, recebe alertas. |
| Público (qualquer pessoa) | MVP | Consulta convênios vigentes. |
| Concedente / Agente de Integração (externo) | Fase 2 | Solicita convênio e envia documentos via gov.br. |
| Estudante | Fase 3+ | Consulta, submete TCE, relatórios. |
| Coordenação de curso / Orientador / Supervisor | Fase 3+ | Aprovação e assinatura de TCE e plano de atividades. |
| SDC (arquivo da UFF) | Futuro | Guarda histórica legal dos documentos. |

## 3. Requisitos funcionais

### Alta prioridade — MVP (Fase 1: convênios internos)

| ID | Requisito | Status |
|---|---|---|
| RF01 | Cadastrar convênio: concedente (razão social, CNPJ, tipo — ver RN05), nº do convênio, nº do processo SEI, modalidade de minuta (padrão UFF / externa), datas de início e fim de vigência, situação, observações internas. | Implementado no app (1a): cadastro de concedente e de convênio, com RN03, RN05, RN06 e RN07. Campos da Divisão (05/12/2026) implementados: PD01–PD04 e PD07 |
| RF02 | Registrar o andamento interno do processo (etapas: as 16 do PD05, em dois percursos, D33). | Implementado no app (1a): etapas registradas no detalhe do convênio; desde 05/12/2026 com as etapas do PD05 e a etapa atual na lista (PD06); desde 07/12/2026 com uma lista de 16 etapas para cada percurso, escolhida pelo tipo da concedente. As etapas antigas continuam legíveis no histórico |
| RF03 | Marcar, por campo, o que é público. Definição pela PROGRAD. Hoje é fixa no template, espelhando o site atual; CPF nunca é público. | Implementado (1c): campos fixos no código, espelhando a página do site e a versão Django (premissa da D2); CPF nunca aparece. A marcação por campo, pela PROGRAD, continua pendente |
| RF04 | Página pública com convênios vigentes, com busca por nome/CNPJ/tipo. Convênio entra na página automaticamente ao ser concluído. | Implementado (1c): Function `paginaPublica` em `/convenios`, HTML gerado a cada pedido (D24), busca por nome, nome fantasia, CNPJ, número e nº na instituição pública, filtros por tipo, cidade e UF (PP01–PP07, 05/12/2026), 50 por página; casos de teste do Django portados. Convênio finalizado aparece em até 10 minutos (cache do Hosting). Falta publicar no projeto |
| RF05 | Alertas de vencimento para a Divisão (e-mail e painel), com antecedências configuráveis. | Implementado (1d): Function agendada `enviarAlertasVencimento` (diária, 07h de Brasília), um e-mail por dia com os avisos novos, sem repetir faixa; antecedências em `ALERTA_ANTECEDENCIAS_DIAS` (premissa da D3); no app, filtro "vence em" na lista e alertas enviados no detalhe; casos de teste do Django portados. Falta: SMTP e `DIVISAO_EMAIL` no projeto (plano Blaze) e as respostas de D3 e D21 |
| RF06 | Painéis estratégicos: vigentes, encerrados/vencidos, vencendo em 30/90/180 dias, em tramitação, por tipo de concedente. Visibilidade (pública/privada) definida pela PROGRAD. | Implementado (1e): Function `painelConvenios` e tela "Painel de convênios" no app, com os casos de teste do Django portados; contagens calculadas na hora, batendo com o banco. Só para a Divisão (premissa da D4) |
| RF07 | Importar os dados atuais das planilhas (públicos e privados) e da página do site. | Implementado (1b): Function `importarConveniosDrupal` (só `divisao`), idempotente pelo nó do Drupal, com simulação e relatório CSV; casos de teste do Django portados. Tela de envio no app (simula antes de gravar). Falta rodar com o XML real. **Planilhas da Divisão (20/11/2026):** Function `importarConveniosPlanilhas` (só `divisao`) lê as planilhas de privados e de públicos (.xlsx/.xlsm), só as abas de 2022 em diante, com simulação e relatório CSV; regras na D28. Rodada no emulador com as planilhas reais: 2.432 linhas, 2.400 convênios (1.883 finalizados, 502 em tramitação, 19 cancelados), 24 rejeitadas e 473 avisos; importar de novo não grava nada. **Exportação (PD08, 05/12/2026):** botão "Exportar planilha" na lista de convênios gera um CSV com as colunas da planilha "esqueleto". **Planilha esqueleto (14/12/2026):** a importação também lê a planilha única que a Divisão preencheu com as colunas do esqueleto (D28 l). Simulada com a planilha real: 1.730 linhas, 1.726 convênios (1.718 concluídos, 8 em tramitação por datas incoerentes), 4 rejeitadas como repetidas e 89 avisos. Importada no `estagiosuff` pelo João em 14/12/2026; desde então o app publicado não mostra a importação (fica só no emulador), e as Functions continuam publicadas. |
| RF08 | Histórico de alterações de cada convênio (quem, quando, o quê). | Implementado no app (1a): quem, quando e quais campos (D17, opção a, sem valor anterior) |
### Média prioridade — Fase 2 (entrada externa)

| ID | Requisito | Status |
|---|---|---|
| RF09 | Login de usuário externo via gov.br (login único); primeira entrada gera pré-cadastro. | Pendente |
| RF10 | Divisão valida o pré-cadastro e vincula a pessoa como representante do CNPJ. | Pendente |
| RF11 | Representante solicita convênio com checklist dinâmico de documentos por tipo de proponente e upload. | Pendente |
| RF12 | Divisão analisa a documentação e, aprovada, abre o processo no SEI (manualmente no início). | Pendente |
| RF13 | Proponente acompanha o andamento da solicitação. | Pendente |
| RF14 | Fluxo interno distinto para convênios iniciados pela UFF (instituições públicas). | Pendente |

### Baixa prioridade / futuro (Fases 3+)

- TCE + Plano de Atividades com validações automáticas; assinatura em cadeia (gov.br).
- Termos aditivos, relatórios semestrais com lembrete, rescisão e Termo de Realização.
- Integração com sistema acadêmico (matrícula ativa, pré-requisitos, horários).
- Assinatura eletrônica gov.br de convênios dentro do sistema.
- Integração com SEI e transferência ao arquivo (SDC).
- Publicação de vagas pela concedente.

## 4. Regras de negócio

Aplicáveis ao MVP:

- RN01 — Convênio aparece na página pública quando finalizado e com vigência em curso ou a iniciar; o "a iniciar" leva selo "A partir de dd/mm/aaaa" (D18).
- RN02 — Convênio com fim de vigência passado muda para "vencido" automaticamente (derivado da data, não editado à mão).
- RN03 — CNPJ válido (dígito verificador) e único por concedente. Obrigatório no cadastro e na edição; só a importação aceita concedente sem documento (D20). Aceita o CNPJ alfanumérico da Receita (emitido desde julho de 2026).
- RN04 — Apenas a Divisão de Estágio escreve no MVP (grupo "Divisão de Estágio"). Convênio e concedente não são excluídos: convênio errado vira "cancelado". A última etapa, registrada por engano, pode ser excluída, com registro no histórico (PD15).
- RN06 — Concedente identificada por CPF (pessoa física, ex.: profissional liberal) ou CNPJ, com dígito verificador validado. *Premissa, D14.*
- RN07 — Vigência do convênio de no máximo 5 anos. *Premissa, D15.*
- RN08 — CPF não aparece na página pública nem é buscável publicamente (LGPD); internamente (admin da Divisão) aparece completo. Se algum dia precisar ser exposto ao público, usa a máscara do gov.br: `***.456.789-**` (só os 6 dígitos do meio). Decidido em 07/10/2026.
- RN05 — Tipos de convênio (pedido da Divisão de 05/12/2026, PP06, D29; lista final da Divisão em 07/12/2026): Instituição Privada; Instituição Pública; Instituição de Ensino; Profissional Liberal; Integradora; MEI; Outros. Substituem os 9 tipos do formulário antigo da PROGRAD. Os valores já gravados são convertidos na leitura: Empresa Privada e Microempresas → Instituição Privada; Órgãos dos Governos → Instituição Pública; Instituições de Ensino Privadas e Públicas → Instituição de Ensino; Agente de Integração → Integradora; OSCIP/ONG (da versão de 05/12/2026) → Outros; valor desconhecido → Outros. Na importação, o texto "MEI" vira MEI e ONG/OSCIP/Organização da Sociedade Civil vira Outros (decisão de 07/12/2026).

Para fases futuras (fonte: Lei 11.788/2008 e páginas da PROGRAD — confirmar com a Divisão antes de implementar):

- Jornada máxima 6h/dia e 30h/semana (graduação); estágio interno não obrigatório 4h/20h.
- Vigência máxima de 24 meses na mesma concedente, exceto estudante com deficiência.
- Recesso de 30 dias a cada 12 meses (proporcional).
- TCE só com convênio vigente da concedente ou de agente de integração conveniado.
- Apólice de seguro obrigatória no TCE; no obrigatório sem apólice da empresa, usar apólice institucional.
- Matrícula ativa como pré-condição para início e continuidade.
- Convênio com minuta externa exige ratificação pelos Conselhos Superiores.

## 4.0 Melhorias em relação ao SIGAA (requisito fundamental)

O SIGAA é a referência de fluxo (ARCHITECTURE A7), mas **superar as falhas dele é o motivo de existir deste sistema**. Cada fase precisa entregar as melhorias que lhe cabem, e cada uma tem critério de aceitação testável. As falhas de origem estão documentadas na seção 4.3.

| ID | Falha no SIGAA | Melhoria exigida | Critério de aceitação | Fase | Status |
|---|---|---|---|---|---|
| MS01 | A coordenação não fica sabendo de um novo pré-cadastro; o estudante precisa avisar por email | Quem tem a próxima ação recebe aviso automático (email e painel) | Toda mudança de etapa gera notificação ao responsável seguinte, verificada em teste | 1d, 2, 3 | Pendente — referência parcial no Django (1d: a Divisão é avisada do vencimento sem precisar consultar planilha) |
| MS02 | SIGAA e SIPAC não se integram: o termo é baixado de um e enviado ao outro, nos dois sentidos | O documento é gerado, assinado e arquivado dentro do sistema | Nenhum passo do fluxo exige baixar e reenviar arquivo | 3, 4 | Pendente |
| MS03 | Assinantes externos precisam criar conta no SIPAC antes | O externo entra com gov.br, sem cadastro prévio | Supervisor ou concedente assina na primeira visita, só com gov.br | 2, 4 | Pendente |
| MS04 | Ninguém vê quem falta assinar (a dica oficial é o estudante assinar por último) | Todos os envolvidos veem o status de cada assinatura | Painel do processo lista assinado/pendente por parte, para todas as partes | 3 | Pendente |
| MS05 | É preciso começar com 10 dias de antecedência por causa da tramitação | O tempo de tramitação é medido e exibido, para poder ser reduzido | Painel mostra o tempo médio entre o pedido e a ativação | 1e, 3 | Parcial (1e): o painel mostra média e mediana do tempo de tramitação dos convênios finalizados no último ano e os 10 parados há mais tempo; falta o TCE na Fase 3 |
| MS06 | A consulta de convênio exige login no SIGAA | Qualquer pessoa ou empresa consulta os convênios vigentes sem login | Página pública sem login, com busca por nome, CNPJ e número | 1c | Implementado (1c), falta publicar no projeto |
| MS07 | Empresa sem convênio só descobre o caminho por formulário perdido no site do curso | A página pública orienta como pedir convênio quando a busca não encontra nada | Busca sem resultado mostra o caminho para solicitar | 1c (texto), 2 (fluxo) | Parcial: o texto está na página (1c); o fluxo fica para a Fase 2 |

Ao propor ou revisar qualquer funcionalidade, verifique se ela reproduz uma dessas falhas. Se reproduzir, a falha vira item novo nesta tabela.

## 4.1 Campos do convênio no sistema atual (estagio.uff.br, Drupal)

Levantamento feito em 06/10/2026 a partir da página pública e do formulário "Editar Convenio". Ele descreve o sistema atual e não é uma decisão de modelo.

| Campo atual | Na página pública | Observação |
|---|---|---|
| Title (nome da concedente) | sim (título) | |
| Nº CONVÊNIO | sim | formato `PR-NNN/AAAA` |
| INICIO DO CONVENIO | sim | entra como `dd.mm.aa` |
| TÉRMINO CONVÊNIO | sim | entra como `dd/mm/aa` (formato diferente do início) |
| NÚMERO DO PROCESSO | sim | formato SEI `23069.NNNNNN/AAAA-DV` |
| ANO | sim | redundante com o nº do convênio e a data de início? |
| UF | sim | taxonomia |
| Cidade | sim | taxonomia |
| Tipo da Instituição | sim | taxonomia; substituída pelos 7 tipos da RN05 (D11, D29), com os valores antigos mapeados na importação |
| Ramo de Atividade | sim | taxonomia, parece CNAE |
| Objeto (textarea curta) | sim | quase sempre um texto padrão |
| CNPJ | sim | entra sem máscara, a página exibe formatado |
| Objeto (corpo HTML grande) | não | costuma ficar vazio |
| PUBLICADO | não | status do convênio; substituído por `situacao` + vigência derivada (RN02) |
| Resolução CEP | não | número e link da norma interna da UFF que autorizou o convênio |
| Email | não | |

## 4.1.1 Qualidade dos dados reais (importação de 07/10/2026)

Exportação XML do Drupal com 4.190 convênios. Resultado da importação no banco local:

- **4.133 importados** (1.934 vigentes, 2.199 vencidos), 4.073 concedentes.
- **57 rejeitados**, listados no relatório CSV com o motivo: 30 nº de convênio repetido, 10 término antes do início, 10 sem datas, 6 CNPJ com dígito verificador inválido, 1 sem número.
- **1.921 sem CNPJ** (quase todos vencidos, de 2015 a 2021): entram com a concedente sem documento (D20).
- **103 com vigência acima de 5 anos**, um deles até 2099: evidência para a D15.
- Tipo da instituição em 14 grafias (D11); 13 UFs inválidas ("EUA", "BH", vazio); cidades com estado, CNPJ e erros de digitação no lugar do município.
- O XML usa ano de 2 dígitos (`30/09/31`); a importação lê sempre como 20aa.

## 4.2 Referência externa: Central de Estágios do SIGAA (UFOB)

Fonte: guia do usuário v2.0 da UFOB (https://ufob.edu.br/acesso-a-informacao/convenios-e-transferencias/GuiaCentraldeEstgiosv.2.0.pdf). É o módulo de estágio do SIGAA, usado por várias federais. Lido em 06/10/2026. Nada aqui vale para a UFF sem confirmação da PROGRAD.

| Ideia do SIGAA | Uso proposto aqui | Fase |
|---|---|---|
| Concedente pode ser **pessoa física (CPF)** ou jurídica (CNPJ); o profissional liberal entra com CPF | Documento da concedente aceita CPF ou CNPJ (D14) | 1a |
| Vigência do convênio de no máximo 5 anos | Validação no cadastro (D15); o exemplo PR-212/2026 da UFF tem exatamente 5 anos | 1a |
| Razão social + nome fantasia; endereço completo; telefones | Nome fantasia ajuda na busca pública; endereço completo só quando houver termo gerado | 1a / 2 |
| Situações SUBMETIDO → RECUSADO (com motivo visível ao solicitante) → ANALISADO → APROVADO | Base da situação da solicitação externa | 2 |
| Checklist de documentos e representante legal com cargo e email | Base do RF11 | 2 |
| Âmbito nacional/internacional; flags agente de integração / órgão público | Avaliar com a PROGRAD | 2 |
| Estágio só fica ATIVO depois do upload do TCE assinado | Regra de ativação na fase do TCE | 3 |
| Aviso ao estudante 30 dias antes de completar 6 meses ou do fim | Regra de notificação dos relatórios | 3 |
| Aditivo não pode deixar lacuna entre a vigência anterior e a nova | Validação do aditivo | 3 |
| Certificado do supervisor ao fim do estágio | Funcionalidade candidata | 3+ |
| Oferta de vagas pela concedente e/ou coordenação | Já previsto como futuro | 4 |

## 4.3 Referência externa: início de estágio no SIGAA (UFRN)

Fontes (06/10/2026): BPMN "Cadastramento de Estágio Obrigatório", "Tutorial para Pré-Cadastro de Estágio" (UFRN, 2021) e "Passo a Passo – Início de um Estágio" (SAIGAD/UFRN). Servem de base para a Fase 3 e não valem como regra da UFF sem confirmação.

**Fluxo de referência (pré-cadastro → TCE ativo):**

```mermaid
stateDiagram-v2
  [*] --> AguardandoAprovacao: estudante faz o pré-cadastro
  AguardandoAprovacao --> AguardandoAprovacao: coordenação devolve para correção
  AguardandoAprovacao --> AguardandoAssinatura: coordenação aprova e emite o TCE
  AguardandoAssinatura --> Ativo: todas as partes assinam
  Ativo --> [*]
```

Assinam o TCE: estudante, professor orientador, coordenação do curso, supervisor e responsável pela concedente ou pelo local. Na UFRN, a assinatura acontece no SIPAC (eletrônica) ou em papel.

**Dados do pré-cadastro:** convênio (busca por nome, CNPJ, responsável ou número); tipo (obrigatório ou não obrigatório); carga horária semanal (≤ 30 h, ou ≤ 40 h se o curso alterna teoria e prática e o PPC prevê); valor da bolsa e do auxílio-transporte por dia (obrigatórios no estágio não obrigatório); professor orientador; **local de estágio** (CNPJ, nome e endereço da unidade) e setor; responsável pelo local; supervisor (formação na área ou experiência comprovada; pode ser cadastrado na hora); horários por dia, sem choque com as aulas; seguro (seguradora, apólice, valor e cópia; no obrigatório a universidade custeia); vigência; plano de atividades.

**Pontos que afetam o nosso modelo:**
- **Concedente não é o mesmo que local de estágio.** Exemplo: o convênio é com a Secretaria Estadual de Educação, e o estágio acontece numa escola. O estágio precisa dos dois.
- Agentes de integração (CIEE, IEL...) são selecionados como o convênio do estágio não obrigatório.

**Falhas do SIGAA que o nosso sistema deve evitar:**
- A coordenação não recebe aviso de novo pré-cadastro; o estudante precisa mandar email.
- SIGAA e SIPAC não se integram: o termo é baixado de um sistema e enviado ao outro à mão, nos dois sentidos.
- Assinantes externos precisam se cadastrar antes no SIPAC (barreira de entrada; aqui seria o gov.br).
- O estudante não sabe quem ainda falta assinar (a orientação é assinar por último para ver os pendentes).
- É preciso pré-cadastrar com 10 dias de antecedência por causa dessa tramitação.

**Guarda de documentos:** na UFRN, o TCE físico fica arquivado na coordenação por 52 anos. Perguntar ao SDC qual é o prazo na UFF (D9).

## 4.4 Pedidos da Divisão de Estágio sobre o protótipo (recebidos em 05/12/2026)

A Divisão testou o protótipo publicado no `estagiosuff` (a tela anexa é de 24/11/2026) e mandou dois arquivos: um documento de observações e uma planilha "esqueleto" com os campos que quer guardar. Os arquivos têm só nomes de campos, sem dados reais, mas ficam fora do repositório, como as planilhas da D8. Vários pedidos mudaram premissas já adotadas; as mudanças de regra estão nas dúvidas D29 a D34. Os pedidos foram implementados em 05/12/2026 e apresentados à Divisão, que respondeu em 07/12/2026: corrigiu o PP03 (só o ano sai; o processo SEI pode constar), fechou a lista de 7 tipos (PP06), confirmou D30 e D31, liberou os cursos na página para instituição pública (D32) e mandou as etapas dos dois percursos (D33). A D34 continua aberta.

**Cadastro de convênio**

| ID | Pedido | Onde afeta | Status |
|---|---|---|---|
| PD01 | Campos novos no convênio, abaixo do nº do processo SEI: data de abertura do processo no SEI pelo usuário externo; e-mail do usuário externo que abriu o processo; e-mails adicionais de contato da concedente; cursos de preferência da concedente, escolhidos numa lista com todos os cursos da UFF (a planilha prevê até 3). | RF01; D32 (cursos) | Implementado em 05/12/2026 (cursos da lista do site da UFF); desde 07/12/2026 os cursos aparecem na página quando a concedente é Instituição Pública (D32) |
| PD02 | Campos do convênio com instituição pública: nº do processo na instituição pública e nº do convênio na instituição pública. | RF01, RF14; D30 | Implementado em 05/12/2026 (só para concedente do tipo Instituição Pública) |
| PD03 | Campo "solicitante" (quem pediu o convênio). Aparece só na planilha, sem explicação. | RF01; D34 | Implementado em 05/12/2026 (texto livre, interno) |
| PD04 | Situações do convênio: **Em tramitação, Com pendência, Concluído, Cancelado**. Hoje o app tem em tramitação, finalizado e cancelado, e o vencido é derivado da data (RN02). | RF01, RN01, RN02, D28; D31 | Implementado em 05/12/2026 ("finalizado" aparece como Concluído; Com pendência é situação nova) |
| PD05 | Etapas do andamento, nesta ordem (lista de 07/12/2026, D33): Documentação recebida; Análise da documentação; Documentação com pendência; Verificar cadastro do usuário externo; Termo de convênio preparado; Disponibilizado para assinatura da concedente; Assinado pela concedente; Disponibilizado para assinatura da Pró-reitora; Assinado pela Pró-reitora; Despacho elaborado; Despacho assinado pela chefia da DES; Despacho assinado pela Pró-reitora; Enviado para o CEPEX; Elaborado Extrato de Publicação; Extrato de Publicação assinado pela chefia da DES; Extrato de Publicação enviado para o Boletim de Serviço. No percurso público, a primeira etapa é "Documentação incluída" no lugar de "Documentação recebida". | RF02, D7, D33 | Implementado em 05/12/2026 (15 etapas); ajustado em 07/12/2026 (16 etapas em dois percursos) |
| PD06 | Lista de convênios mostra a etapa atual de cada processo, ao lado do convênio. | RF02 | Implementado em 05/12/2026; corrigido em 08/12/2026: a etapa aparece em todos os convênios (antes, só nos em tramitação ou com pendência) e os convênios com etapas registradas antes de 08/12/2026 passam a mostrá-la; sem etapa, a lista diz "Nenhuma etapa registrada" |
| PD07 | No formulário de convênio, a concedente é escolhida digitando as primeiras letras do nome. Hoje a lista não filtra pelo que se digita, e vai ficar longa com o cadastro. | RF01 | Implementado em 05/12/2026 (busca por nome, nome fantasia ou CNPJ) |
| PD08 | Exportar para planilha os dados registrados no sistema (além de importar, RF07). | RF07 | Implementado em 05/12/2026 (CSV que o Excel abre, com o que está filtrado na tela) |
| PD09 | Aproveitar o e-mail automático que o SEI manda à Divisão quando o usuário externo abre o processo (traz nº do processo, nome completo e e-mail do usuário externo) para preencher o convênio. | D1; integração com SEI está fora do escopo atual (seção 7) | Pendente, Fase 2 ou depois |
| PD10 | Exportar para planilha também as concedentes, na página das concedentes, como a lista de convênios (PD08). Pedido de 08/12/2026, depois da publicação. | RF07; PD08 | Implementado em 08/12/2026 (CSV que o Excel abre, com as concedentes da busca; colunas na ordem do cadastro: razão social, nome fantasia, CPF/CNPJ, tipo, cidade, UF, ramo de atividade e e-mail) |
| PD11 | Listas de convênios e de concedentes em páginas de 50, como a página pública, porque a lista ficou lenta com os dados reais. Pedido do João em 14/12/2026. | RNF05; PD08, PD10 | Implementado e publicado no `estagiosuff` em 14/12/2026, depois do merge do PR 42 (só o app web) ("← Anterior", "Página X de Y" e "Próxima →" no fim da lista; busca e filtros voltam à página 1; resumos, contagens e planilha exportada continuam com a lista toda) |
| PD12 | Filtro para a Divisão achar os convênios que a importação das planilhas gravou com problema (data ilegível, CNPJ inválido, vigência acima do limite etc.) e preenchê-los. Pedido do João em 15/12/2026, depois da simulação da planilha oficial de públicos (98 datas em formato americano). | RF07; D28 | Implementado e publicado no `estagiosuff` em 15/12/2026, depois do merge do PR 45 (regras do Firestore, Function `importarConveniosPlanilhas` e app web): a importação das planilhas grava no convênio os avisos da linha (`avisos_importacao`); a lista ganha o filtro "Com aviso da importação", que só aparece quando há algum; o detalhe mostra os avisos e o botão "Marcar como resolvidos", que os tira do convênio e do filtro e registra no histórico. Aviso resolvido não volta numa reimportação (`avisos_resolvidos`); aviso novo, sim. Salvar o formulário não resolve os avisos. Só a importação das planilhas grava avisos; a do Drupal, não. Em 15/12/2026, as planilhas de privados e de públicos foram reimportadas no `estagiosuff` (sem a aba "Exemplo de Cadastro Completo"): 1.906 convênios no banco, 194 com aviso; 98 avisos são datas em formato americano na planilha de públicos. Em 16/12/2026, depois do retorno da Divisão (a orientação mandava corrigir o CNPJ pelo botão Editar do convênio, que não tem esse campo), o aviso de CPF/CNPJ inválido ou ausente ganhou o botão "Editar concedente", que abre o formulário da concedente no próprio detalhe, e a orientação da seção passou a dizer onde se corrige o CPF ou CNPJ. Publicado no `estagiosuff` em 16/12/2026, depois do merge do PR 47 (só o app web). Também em 16/12/2026 (pedido do João): ao salvar a concedente, que só salva com CPF/CNPJ válido, o sistema marca como resolvidos os avisos de CPF/CNPJ de todos os convênios dela e registra isso no histórico de cada um; os outros avisos continuam pendentes. Publicado no `estagiosuff` em 16/12/2026, depois do merge do PR 49 (regras do Firestore e app web) |
| PD13 | Botão para copiar o número do processo SEI no detalhe do convênio, porque a Divisão consulta o SEI pelo número o tempo todo e hoje precisa abrir a aba de edição só para copiá-lo. Pedido da Divisão em 21/12/2026. | RF07 | Implementado em 21/12/2026: o ícone de copiar ao lado de "Processo SEI" no cabeçalho do detalhe copia só o número (sem o texto "Processo SEI") e mostra o aviso "Número do processo SEI copiado." Publicado no `estagiosuff` em 21/12/2026, depois do merge do PR 51 (só o app web) |
| PD14 | Digitar as datas do convênio, porque o campo só abria o calendário e chegar ao fim da vigência (2031, por exemplo) mês a mês exige muitos cliques. Pedido do João em 28/12/2026. | RF01; PD01, PD05 | Implementado em 28/12/2026 e publicado no `estagiosuff` no mesmo dia, depois do merge do PR 53 (só o app web): início e fim da vigência, abertura no SEI e data da etapa aceitam a data digitada, com as barras postas pelo app, e continuam com o calendário, pelo ícone. Data incompleta, inexistente ou fora de 1990 a 2100 mostra o erro e não salva |
| PD15 | Excluir uma etapa registrada por engano. Pedido da Divisão em 29/12/2026. | RF02, RF08; RN04, PD06 | Implementado e publicado no `estagiosuff` em 29/12/2026, depois do merge do PR 54 (regras do Firestore e app web): a última etapa do andamento, e só ela, tem a lixeira vermelha "Excluir etapa", que pede confirmação; a etapa atual da lista volta à anterior, e o histórico mostra quem excluiu, quando e qual etapa |
| PD16 | Botão para copiar a razão social no detalhe do convênio, como o do processo SEI (PD13). Pedido da Divisão em 29/12/2026. | RF07 | Implementado e publicado no `estagiosuff` em 29/12/2026, depois do merge do PR 54: o ícone ao lado da razão social copia só a razão social, sem o nome fantasia, e mostra o aviso "Razão social copiada." |
| PD17 | Filtrar a lista de convênios por tipo de instituição, para acompanhar de perto os convênios públicos vencidos e os que vencem em 30 dias, e escolher a faixa de dias do vencimento em vez de só as opções prontas. Ter filtros semelhantes na lista de concedentes. Pedido da Divisão e do João em 29/12/2026. | RF05; RN05, PD08, PD11, PD12 | Implementado e publicado no `estagiosuff` em 29/12/2026, depois do merge do PR 55 (só o app web): a lista filtra por um ou mais dos 7 tipos e pela frase "Com vencimento entre … e … dias", com os dois campos como lacunas; eles começam com 0 e com os dias do vigente mais distante de vencer, e assim não filtram nada. Os botões de prazos prontos (30, 90, 180 e 365 dias) saíram. Os filtros se combinam entre si e com a busca, e a planilha exportada os segue. Cada número é quantos convênios a opção traz com os outros filtros ligados. Com a faixa de vencimento, a lista começa pelo que vence antes; nos vencidos, pelo que venceu por último. "Limpar filtros" tira todos. "Com aviso da importação" (PD12) continua à vista enquanto houver aviso. Os quatro quadros do alto (vigentes, vencem em 30 dias, em tramitação e vencidos) saíram, porque os botões dos filtros mostram os mesmos números. A lista de concedentes tem filtros iguais: tipo, situação dos convênios (inclusive "Sem convênio"), UF e cidade |

**Página pública (`/convenios`)**

| ID | Pedido | Onde afeta | Status |
|---|---|---|---|
| PP01 | Razão social como primeiro campo e nome fantasia logo abaixo. | RF04 | Implementado em 05/12/2026 |
| PP02 | Rótulo "CNPJ" no lugar de "Documento". | RF04, RN08 | Implementado em 05/12/2026; profissional liberal tem CPF, que não aparece (RN08) |
| PP03 | Tirar o campo "Ano". Só o ano: o processo SEI pode constar (correção da Divisão, 07/12/2026). | RF04, D2 | Implementado em 05/12/2026; o processo SEI voltou à página e à busca em 07/12/2026 |
| PP04 | Incluir o objeto do convênio. | RF04, D2 | Implementado em 05/12/2026 ("Não informado." quando vazio) |
| PP05 | Convênio com instituição pública mostra o nº do convênio na instituição pública e o nº do processo. | RF04, D2, D30 | Implementado em 05/12/2026 |
| PP06 | Tipos de instituição para seleção (lista final de 07/12/2026): Instituição Privada, Instituição Pública, Instituição de Ensino, Profissional Liberal, Integradora, MEI, Outros. | RN05, D11; D29 | Implementado em 05/12/2026 (6 tipos); ajustado em 07/12/2026 (7 tipos, sem OSCIP/ONG) |
| PP07 | Busca por nome, nome fantasia e CNPJ; filtros por tipo de instituição, cidade e UF. Hoje já há busca por esses três (e por número e processo) e filtros por tipo e UF; falta o filtro por cidade. | RF04 | Implementado em 05/12/2026 (filtro por cidade, com as cidades da UF escolhida) |
| PP08 | A Divisão perguntou se o convênio entra sozinho na página quando é marcado como concluído. **Resposta:** sim, pela RN01, em até 10 minutos (cache do Hosting). | RF04, RN01 | Respondido |
| PP09 | Sugestão interna da Divisão: escrever obrigatório/não obrigatório e os cursos no objeto e no título, logo após a razão social, para que a busca da página os encontre. | D32 | Em discussão |
| PP10 | Razão social e nome fantasia com o nome do campo, não só o valor: na lista, "Razão social:" e "Nome fantasia:" antes de cada nome; no detalhe, os dois como itens do cartão "Concedente", como CNPJ e cidade. Pedido do João em 10/12/2026. | RF04; PP01 | Implementado e publicado no `estagiosuff` em 10/12/2026 (Function `paginaPublica`) |

**Campos públicos segundo a planilha.** A planilha marca em verde o que aparece na consulta pública: nº do convênio, razão social, nome fantasia, CNPJ, início, término, tipo, cidade, UF, ramo de atividade, objeto e nº da Resolução CEPEX. Marca em vermelho o que é só de convênio com instituição pública e também aparece: nº do processo e nº do convênio na instituição pública. Ficam internos: solicitante, e-mail do usuário externo, nº do processo SEI, data de abertura no SEI, cursos e e-mail adicional. A comparação com a premissa atual está na D2. **Correção da Divisão (07/12/2026):** o processo SEI pode constar na página, e os cursos também, quando o convênio é com instituição pública.

## 5. Requisitos não funcionais

- RNF01 — Dados pessoais tratados conforme LGPD; hospedagem na infraestrutura da UFF.
- RNF02 — Login institucional para usuários internos; gov.br para externos (Fase 2).
- RNF03 — Trilha de auditoria em toda alteração de convênio.
- RNF04 — Página pública acessível (WCAG AA básico) e responsiva.
- RNF05 — Volume de referência: ~2.000 convênios ativos; ~60 mil estudantes nas fases futuras.
- RNF06 — Documentos em armazenamento de objetos; banco guarda só metadados.
- RNF07 — Backup diário do banco e dos documentos.

## 6. Critérios de aceitação do MVP

- Divisão cadastra, edita e consulta convênio sem planilha paralela.
- Ao marcar "finalizado", o convênio aparece na página pública sem passo manual, exibindo só os campos marcados como públicos.
- Usuário não autenticado não acessa campos internos (teste automatizado).
- Alerta é enviado nas antecedências configuradas; teste com data simulada.
- Painel mostra contagens que batem com consulta direta ao banco.
- Dados das planilhas atuais importados com relatório de linhas rejeitadas.

## 7. Fora do escopo atual

TCE e ciclo do estágio, integração com sistema acadêmico, assinatura digital, integração automática com SEI e SDC, vagas, app móvel.

## 8. Dúvidas e decisões pendentes

| # | Dúvida | Alternativas | Quem decide |
|---|---|---|---|
| D1 | O processo de convênio precisa obrigatoriamente tramitar no SEI? | (a) SEI continua sendo o processo oficial, sistema só controla; (b) sistema abre processo no SEI via API; (c) migrar fluxo para fora do SEI. Consenso provisório: trabalhar em paralelo, Divisão abre o processo no SEI. | PROGRAD + STI |
| D2 | Quais campos do convênio são públicos? | **Premissa adotada em 18/11/2026, a confirmar com a PROGRAD:** os campos da página atual do site, como na versão Django. Lista: razão social, nome fantasia, CNPJ (CPF nunca), tipo, ramo de atividade, cidade/UF, número do convênio, processo SEI, início, término, ano e objeto. Fora da página: e-mail, observações internas, etapas, histórico, minuta, origem e Resolução CEP (D13). Mudar a lista é mudar `functions/src/paginaPublica.ts`. **Pedido da Divisão (05/12/2026, seção 4.4):** a planilha "esqueleto" tira da página o processo SEI e o ano, e põe a Resolução CEPEX e, nos convênios com instituição pública, o nº do processo e o nº do convênio na instituição pública (D30). Falta confirmar se o processo SEI sai mesmo da página, porque a busca por processo existe hoje. ~~Premissa de 05/12/2026: sem processo SEI (nem na busca) e sem ano.~~ **Respondida pela Divisão em 07/12/2026:** o pedido era só tirar o **ano**; o processo SEI pode constar. A página mostra o processo SEI (e busca por ele), o objeto, a Resolução CEPEX, o nº do processo e o nº do convênio na instituição pública e, quando a concedente é Instituição Pública, os cursos (D32); não mostra o ano. A marcação por campo pela PROGRAD (RF03) continua pendente. | PROGRAD |
| D3 | Antecedências dos alertas de vencimento? **Premissa adotada em 06/10/2026:** 365, 180, 90 e 30 dias (variável `ALERTA_ANTECEDENCIAS_DIAS`, muda sem código). Confirmar com a PROGRAD, e qual email recebe. | — | PROGRAD |
| D4 | Quais painéis são públicos? **Premissa adotada em 20/11/2026, a confirmar com a PROGRAD:** o painel é só da Divisão (a Function recusa quem não tem o papel). Abrir depois é simples; o inverso, não. | STI sugere público; PROGRAD decide. | PROGRAD |
| D5 | ~~Stack~~ Django decidido em 06/10/2026. Hospedagem: padrão da STI? | — | STI |
| D6 | Login: gov.br ou idUFF (provável), a definir. **Para usuários internos, ver D26 (Google `@id.uff.br`).** | Até lá, login nativo do Django; o escolhido entra como backend de autenticação sem reestruturar. | STI |
| D7 | Etapas exatas do processo interno, nos dois modelos (empresa procura UFF / UFF procura instituição pública). | **Respondida em parte em 11/11/2026**, pela apresentação da Divisão de Estágio (a confirmar com a PROGRAD). **Privada** (a empresa se cadastra como usuário externo do SEI e peticiona): a Divisão acompanha no SEI e disponibiliza o termo para as assinaturas da empresa e do Pró-Reitor → Pró-Reitoria de Graduação assina → CEPEx ratifica a assinatura e publica a Resolução → Boletim de Serviço publica o extrato → o processo volta à Divisão. **Pública** (a Divisão inicia, no protocolo da outra instituição): a Divisão acompanha o processo externo e providencia a assinatura do Pró-Reitor → a Divisão abre o processo no SEI após as assinaturas e envia ao CEPEx → CEPEx ratifica e publica a Resolução → Boletim de Serviço publica o extrato. Nos dois, a Divisão registra as informações principais numa planilha, que o sistema substitui. As etapas do app (RF02) já cobrem os dois percursos; falta ordená-las por modelo e confirmar a etapa "abertura do processo no SEI" no percurso público. **Pedido da Divisão (05/12/2026, PD05):** 15 etapas numa ordem única, de "Documentação recebida" a "Extrato de Publicação enviado para o Boletim de Serviço", com despacho e assinaturas da chefia da DES e da Pró-reitora. Falta saber se a mesma lista serve ao percurso público, que começa no protocolo da outra instituição (D33). **Respondida pela Divisão em 07/12/2026 (D33):** cada percurso tem 16 etapas; a pública começa em "Documentação incluída". | PROGRAD |
| D8 | ~~Formato e qualidade das planilhas atuais~~ **Respondida em 19 e 20/11/2026** pela análise das cópias enviadas (dados reais, fora do repositório). **Privados 2022-2026** (.xlsx): uma aba por ano, cabeçalho na linha 1, 2.090 linhas; código `PR-nnn/aaaa` em 97%; ETAPA em texto livre (mais de cem variações, ver D28); 95 linhas sem CNPJ, 23 com CPF; aba "Processos arquivados" (123, com justificativa). **Públicos 2023-2026** (.xlsm): abas de 2024 a 2026 com cabeçalho na linha 2 e STATUS em relato; a aba de 2023 tem bloco de título nas linhas 1 a 7, cabeçalho na linha 9, mais colunas (natureza jurídica, cursos, instrumento) e 26 linhas ocultas por filtro (quase todas vencidas); as negociações não têm código, processo nem CNPJ. Problemas encontrados: término com ano digitado em 2 dígitos que o Excel leu como 1930/1931; término um dia antes do início; CNPJ com sujeira (hífen invisível, travessão, texto) ou sem o zero à esquerda; linhas marcadas "REPETIDO"; aditivos e renovações registrados como linhas próprias. O tratamento de cada um está na D28. **Planilha esqueleto (recebida em 14/12/2026):** uma aba só ("Plan1"), 1.730 convênios privados de 2022 a 2026, com as colunas da planilha "esqueleto" de 05/12/2026 (solicitante, e-mail do usuário externo, data de abertura no SEI, Resolução CEPEX, até 3 cursos e 3 e-mails adicionais) e sem ETAPA; "N°" escrito com o sinal de grau. Todas as linhas têm nº do convênio e datas; 6 não têm Resolução CEPEX. Os cursos são texto livre (481 valores, como "TODOS" e "DIREITO"), fora da lista da UFF; há e-mails adicionais com texto livre e nomes de pessoa no lugar do e-mail do usuário externo. | — | — |
| D9 | Exigências do SDC sobre guarda de documentos. | Aguardar participação do SDC. | SDC |
| D11 | ~~Qual vocabulário de tipo vale?~~ **Resolvida em 06/10/2026: os 9 tipos da RN05.** **Premissa de conversão (07/10/2026, `importacao.MAPA_TIPOS`):** Privada→Empresa Privada; Pública→Órgãos públicos; Integradora/Agente de Integração→Agente de Integração; ONG/OSCIP/Organização da Sociedade Civil→ONGs e OSCIPs; Profissional Liberal→Profissional Liberal; resto→Outros. O Drupal não distingue microempresa nem instituição de ensino: a PROGRAD revisa. **Reaberta em 05/12/2026:** a Divisão pediu 6 tipos (PP06), ver D29. **Fechada em 07/12/2026:** 7 tipos (D29). | — | PROGRAD |
| D12 | Ramo de Atividade é o CNAE? | (a) CNAE oficial; (b) lista própria | PROGRAD |
| D13 | ~~PUBLICADO e Resolução CEP~~ resolvidas em 06/10/2026 (ver 4.1). Pendente: o Objeto padrão pode virar o valor sugerido? ~~A Resolução CEP é pública?~~ **Pela planilha da Divisão (05/12/2026), sim:** o nº da Resolução CEPEX aparece na página (D2). | — | PROGRAD |
| D14 | ~~CPF para profissional liberal?~~ **Premissa adotada em 06/10/2026:** concedente aceita CPF ou CNPJ, como no SIGAA (mesma legislação federal). Confirmar com a PROGRAD. | — | PROGRAD |
| D15 | ~~Vigência máxima de 5 anos?~~ **Premissa adotada em 06/10/2026:** o cadastro bloqueia vigência acima de 5 anos. Confirmar com a PROGRAD. | — | PROGRAD |
| D16 | ~~Adotar o SIGAA?~~ **Resolvida em 06/10/2026:** a UFF não tem acesso ao SIGAA. Seguimos com sistema próprio, usando a Central de Estágios do SIGAA como referência de fluxo (seção 4.2). | — | — |
| D17 | O histórico (RF08) precisa mostrar o valor anterior de cada campo, ou basta saber quem mudou, quando e quais campos? | (a) basta o histórico nativo do admin (atual); (b) adotar django-simple-history | PROGRAD |
| D18 | ~~Convênio "a iniciar" na página pública?~~ **Resolvida em 06/10/2026:** aparece, com selo "A partir de dd/mm/aaaa". | — | — |
| D19 | ~~Data de finalização dos antigos?~~ **Decidido em 07/10/2026:** importados ficam sem data e fora do tempo de tramitação, porque o início da tramitação também é desconhecido e qualquer duração seria inventada. | — | — |
| D20 | 1.921 convênios importados não têm CNPJ (quase todos vencidos). **Premissa adotada:** entram com a concedente sem documento, agrupada pelo nome; o admin exige o CNPJ ao editar. A Divisão quer completar os vigentes (28)? | (a) completar só os vigentes; (b) completar todos; (c) apagar os vencidos sem CNPJ | PROGRAD |
| D21 | Na primeira execução dos alertas em produção, 471 convênios cairiam num único email. Como começar? | (a) mandar assim, como relatório inicial; (b) começar só com a faixa de 30 dias; (c) marcar os atuais como já avisados | PROGRAD |
| D22 | *(Análise feita sobre os dados do Drupal; o painel da 1e, como o do Django, não tem indicador de renovação. Refazer a conta com os dados das planilhas antes de perguntar.)* O painel mostra renovação de só 4% (434 das 453 concedentes cujo convênio venceu nos últimos 12 meses não têm outro ativo). É real ou a renovação costuma vir com outro CNPJ (filial, matriz) ou sem CNPJ no Drupal? | (a) real: virar ação de contato; (b) efeito dos dados: ligar renovações ao convênio anterior | PROGRAD |
| D23 | Banco: Firestore (documentos) ou Firebase Data Connect (PostgreSQL)? | **Decidida e confirmada pela PROGRAD em 27/10/2026: Firestore (opção A)**. Reavaliar antes da Fase 3. Ver `docs/DECISAO-PLATAFORMA.md` | Cliente + equipe |
| D24 | Página pública em Flutter web ou em HTML gerado (Firebase Hosting)? Flutter web indexa mal no Google e é pior para leitor de tela | **Decidida em 28/10/2026: (a) HTML gerado por Cloud Function**, servido pelo Firebase Hosting. Flutter web fica só para o painel da Divisão. | Cliente + equipe |
| D25 | A "burocracia" a evitar é a de hospedagem (servidor da STI) ou a de aprovação (comitês)? LGPD, guarda no SDC e SEI continuam valendo no Firebase | **Decidida em 28/10/2026:** a burocracia a evitar é a de **hospedagem**; a hospedagem fica na estrutura do Firebase. Dono da conta Google Cloud e pagador do plano Blaze: **Cosme (cosmefc@id.uff.br)**. | Cliente |
| D26 | Como os usuários **internos** entram e como se define quem pode usar a ferramenta? | **Decidida em 28/10/2026 (proposta do Cosme, concordada):** login com **Google restrito a `@id.uff.br`** (verificado no servidor, não só na tela). Autorização por um **grupo do Google** do Workspace `id.uff.br`, com os tipos nativos: **Participante** = quem usa a ferramenta; **Administrador** = quem inclui e remove participantes (no próprio grupo); **Proprietário** = só intervenção, para recuperar o grupo se os administradores se perderem. *Correção em 11/11/2026:* no Google cada pessoa tem **um** papel no grupo, e Proprietário e Administrador (Gerente) já são membros; por padrão os três tipos dão acesso ao sistema, e isso é configurável (`PAPEIS_COM_ACESSO`). **Decidido em 11/11/2026: o Proprietário também tem acesso ao sistema.** Substitui a D6 para usuários internos. Pendente: nome do grupo, permissão da conta de serviço para ler os membros e plano Blaze (a consulta roda em Function). **Grupo criado em 11/11/2026: `estagios.uff@id.uff.br`**, vinculado ao espaço do Google Chat "Estágios@UFF". **Composição inicial (04/11/2026):** **Administradores: Cosme (cosmefc@id.uff.br) e João Fanara (joaofanara@id.uff.br)**; **Proprietário inicial: Cosme**. Os Participantes ainda serão indicados. | Cliente + equipe |
| D28 | Como importar as planilhas da Divisão? **Premissas de 19 e 20/11/2026, por decisão do cliente e proposta da equipe, a confirmar com a PROGRAD:** (a) **só as abas de 2022 em diante**; os anteriores podem vir depois (da página do site, 1b). (b) **Identificação:** o código PR-/PU- (é o número do convênio); sem ele, o processo SEI e, por último, o CNPJ com o mesmo início, só contra convênio ainda sem código (assim o convênio em tramitação que ganha código é atualizado, sem duplicar); negociação sem nenhum desses dados é a que a mesma concedente tem em tramitação, sem número. CNPJ com data de assinatura não serve: a planilha não tem a data de assinatura, o início só existe depois de assinado e muda se for corrigido. (c) **Situação dos privados pela ETAPA:** PUBLICADO/CONCLUÍDO, REGISTRADO, ENVIADO BS, ASSINADO POR AMBAS AS PARTES, CONCLUÍDO/ARQUIVADO e EXPIRADO/ARQUIVADO → finalizado; outro texto com ARQUIVADO → cancelado; REPETIDO → não entra; o resto (FALTA…, PENDÊNCIA…, DISPONIBILIZADO, ANALISAR…, VERIFICAR, vazio) → em tramitação. Nos privados, código e datas não bastam: são preenchidos antes da assinatura. (d) **Situação dos públicos:** código e datas → finalizado; o resto → em tramitação. (e) Processo na aba "Processos arquivados" cancela o que tramitava (o finalizado continua finalizado). (f) O texto original (etapa, status, instrumento, observações, justificativa do arquivamento) vai para as observações internas, com o prefixo `Planilha:`; a nota que a Divisão escreveu no app é preservada. (g) Ano 19xx vira 20xx, com aviso; datas incoerentes e convênio assinado sem código ou datas entram em tramitação e sem datas, com aviso, para a Divisão corrigir. (h) A situação não volta atrás: o que já está finalizado ou cancelado não volta a tramitar. (i) Aditivos e renovações entram como convênios próprios, com o instrumento nas observações. (j) Tipo da concedente: os públicos são órgão público (como a D11); nos privados e no esqueleto, pela coluna TIPO ("PÚBLICA" sozinha vira Instituição Pública, como "PRIVADA" vira Instituição Privada; visto na planilha oficial de públicos em 14/12/2026). (k) Relatório com aviso para o que está em tramitação desde abas de dois anos antes, para a Divisão decidir se cancela. (l) **Planilha esqueleto (decisão do João em 14/12/2026):** reconhecida pela coluna "Nº do convênio", com qualquer nome de aba e sem o corte de 2022; nº do convênio e datas → concluído, como nos públicos (d), com aviso quando falta a Resolução CEPEX; o resto em tramitação. Solicitante, e-mail do usuário externo, data de abertura no SEI, e-mails adicionais e os números na instituição pública vão para os campos da PD01 e da PD03; os cursos, em texto livre, vão para as observações internas (`Planilha: cursos: …`), porque o campo Cursos só aceita a lista da UFF (D32). E-mail inválido fica de fora, com aviso. | Confirmar (c), (i), (k) e (l) | PROGRAD |
| D27 | Como as **concedentes** (externas) entram e o que veem? Pedido em 28/10/2026: acesso externo **com login**. | **Premissa adotada em 04/11/2026**, por delegação do responsável, **a confirmar com a PROGRAD**: (a) **login por e-mail com link**, sem senha e sem cadastro aberto; o gov.br entra depois como segundo provedor, quando o credenciamento da UFF (D10) existir; (b) **vínculo por convite**: a Divisão cadastra na concedente o e-mail dos representantes, e só quem estiver na lista tem acesso; (c) **só leitura** dos próprios convênios (dados, vigência e andamento), sem histórico interno, sem observações internas e sem dados de outras concedentes. Pedir convênio e editar dados da concedente ficam para a Fase 2. A página pública sem login (RF04) continua prevista e independente. | Cliente + equipe |
| D29 | Os **6 tipos** pedidos pela Divisão em 05/12/2026 (Instituição Privada, Instituição Pública, Instituição de Ensino, OSCIP/ONG, Profissional Liberal, Integradora; PP06) substituem os 9 da RN05 ou só agrupam os 9 na página e nos filtros? ~~Premissa de 05/12/2026: os 6 tipos substituem os 9; "Outros" vira Instituição Privada.~~ **Respondida pela Divisão em 07/12/2026:** a lista final tem **7 tipos**: Instituição Privada, Instituição Pública, Instituição de Ensino, Profissional Liberal, Integradora, **MEI** e **Outros**; OSCIP/ONG sai. Os 7 substituem os 9 (opção a). **Decisão da equipe com o cliente (07/12/2026):** OSCIP/ONG já cadastrada ou importada vira Outros; o tipo antigo "Microempresas" vira Instituição Privada, e só o texto "MEI" das planilhas vira MEI; valor desconhecido vira Outros, com aviso na importação. | (a) substituem: muda RN05, a conversão da importação (D11, D28 j) e o painel por tipo; (b) agrupam: os 9 continuam no cadastro e a página mostra os 6. Nos 6, "Instituição de Ensino" não diz se é pública ou privada, e microempresa e "Outros" somem. | Divisão + PROGRAD |
| D30 | O que é o **nº do convênio na instituição pública** e o **nº do processo na instituição pública** (PD02)? **Respondida pela Divisão em 07/12/2026:** confirmado; os dois campos só aparecem para concedente do tipo Instituição Pública, e a página mostra os dois. | São o número e o processo no protocolo da outra instituição, além do código PU- e do processo SEI da UFF? Valem só para o tipo "Instituição Pública"? A página mostra os dois (planilha) ou só o nº do convênio (documento)? | Divisão |
| D31 | Situações pedidas em 05/12/2026 (PD04): Em tramitação, **Com pendência**, **Concluído**, Cancelado. **Respondida pela Divisão em 07/12/2026:** confirmadas Concluído e Com pendência, que é muito comum. "Concluído" é o novo nome de "finalizado" (o valor gravado não muda). "Com pendência" é uma situação nova, escolhida à mão, tratada como em tramitação nos alertas e no painel. O vencido continua derivado da data. | "Concluído" é só o novo nome de "finalizado"? "Com pendência" é uma situação ou basta a etapa "Documentação com pendência" (PD05)? O vencido continua derivado da data (RN02)? | Divisão |
| D32 | **Cursos** da concedente (PD01, PP09): a planilha os põe como dado interno, mas a observação sugere escrevê-los no objeto e no título para a busca pública os achar. ~~Premissa de 05/12/2026: opção (a), campo interno.~~ **Respondida pela Divisão em 07/12/2026:** os cursos podem constar na página quando o convênio é com Instituição Pública. **Premissa de 07/12/2026:** a página mostra os cursos no detalhe do convênio com Instituição Pública, sem filtro por curso; nos demais tipos os cursos continuam internos e nem chegam à página. Os cursos são escolhidos na lista de cursos de graduação do site da UFF (consultada em 05/12/2026). A PP09 continua em discussão. | (a) campo de cursos interno, só para a Divisão; (b) campo de cursos também na página, com filtro por curso, sem escrever no título; (c) texto no objeto, como sugerido. Onde está a lista oficial de cursos da UFF? Obrigatório/não obrigatório vira campo? | Divisão + PROGRAD |
| D33 | As 15 etapas (PD05) valem para os dois percursos da D7, ou o convênio com instituição pública tem outra lista? Uma etapa pode ser pulada ou repetida (por exemplo, voltar a "Documentação com pendência")? ~~Premissa de 05/12/2026: uma única lista de 15 etapas.~~ **Respondida pela Divisão em 07/12/2026:** duas listas de 16 etapas (PD05): a privada começa em "Documentação recebida" e a pública em "Documentação incluída"; as duas ganharam "Assinado pela Pró-reitora". **Premissa de 07/12/2026:** o percurso é escolhido pelo tipo da concedente (Instituição Pública segue a lista pública; os demais tipos, a privada), o mesmo critério do PD02. Qualquer etapa do percurso pode ser registrada, sem ordem imposta; o app sugere a seguinte à última. A etapa atual é a de data mais recente. | — | Divisão |
| D34 | O que é o campo **"Solicitante"** da planilha (PD03)? **Premissa de 05/12/2026, a confirmar com a Divisão:** texto livre e interno. A Divisão não respondeu em 07/12/2026. | Quem pediu o convênio (curso, coordenação, empresa) ou o usuário externo que abriu o processo no SEI? | Divisão |
| D10 | Credenciamento gov.br da UFF para login único (Fase 2) já existe? | — | STI |
