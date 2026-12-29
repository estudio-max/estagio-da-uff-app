# Manual do usuário: Sistema de Estágios UFF

Para quem trabalha na **Divisão de Estágio** e vai cadastrar e acompanhar os convênios. Não precisa saber nada de informática: o passo a passo está em linguagem simples.

> **Versão de demonstração.** Os nomes, os CNPJs e os convênios que você verá são **inventados**. Pode mexer à vontade: nada aqui é real.

## O que o sistema faz

- Guarda os **convênios de estágio** da UFF com as **empresas e instituições** (as "concedentes").
- Mostra, de cada convênio, se ele está **vigente**, **vencido**, **a iniciar**, **em tramitação** ou **cancelado**. O sistema descobre isso sozinho, pelas datas; ninguém precisa digitar.
- Registra o **andamento do processo** (documentação recebida, análise, assinaturas etc.).
- Guarda o **histórico**: quem mexeu em cada convênio, quando e o que mudou.

## 1. Como entrar

1. Abra o endereço do sistema no navegador (Chrome, Edge ou Firefox, no computador ou no celular).
2. Toque em **Entrar com a conta Google da UFF** e escolha sua conta `@id.uff.br`.
3. Quem recebeu e-mail e senha de demonstração usa os campos de baixo e toca em **Entrar**.

Se aparecer "E-mail ou senha inválidos", confira se digitou certo (cuidado com letras maiúsculas e minúsculas na senha) e tente de novo. Se continuar, peça uma nova senha a quem administra o sistema.

Se aparecer "Este usuário não pertence à Divisão de Estágio e não tem acesso", seu usuário ainda não foi liberado. Fale com quem administra.

Para **sair**, toque no ícone de porta com seta: no computador, ao lado do seu nome, no pé do menu à esquerda; no celular, no canto superior direito.

## 2. A tela principal

No computador, o menu fica à esquerda; no celular, as mesmas seções ficam embaixo da tela:

- **Convênios**: a lista de todos os convênios.
- **Concedentes**: as empresas e instituições cadastradas.
- **Painel**: os números gerais (quantos vigentes, quantos vencem, tempo de tramitação).

O menu continua à vista quando você abre um convênio. Tocar de novo na seção em que você está volta para o começo dela.

## 3. Procurar um convênio

Na seção **Convênios**:

- **Busca:** digite no campo de cima parte da razão social ou do nome fantasia da concedente, o número do convênio (por exemplo, `PR-212/2026`) ou o número do processo SEI. A lista se ajusta enquanto você digita.
- **Situação:** toque em um dos botões abaixo da busca para ver só os convênios nessa situação; cada botão mostra quantos há. Toque em **Todos** para voltar a ver todas.
- **Tipo:** toque em **Instituição Pública**, **Instituição Privada** ou outro tipo de concedente para ver só os convênios desse tipo. Dá para marcar mais de um; toque de novo para desmarcar, ou em **Todos os tipos**.
- **Combinar filtros:** os filtros valem juntos. Para ver os convênios públicos prestes a vencer, complete a frase **Com vencimento entre 0 e 30 dias** e toque em **Instituição Pública**; para os que já venceram, toque em **Vencido**, que substitui o prazo e mantém o tipo. O número em cada botão mostra quantos convênios ele traz com os outros filtros ligados. **Limpar filtros** tira todos de uma vez.
- **Exportar planilha:** o botão **Exportar planilha** salva um arquivo `.csv`, que o Excel abre, com os convênios que estão na tela (com a busca e os filtros aplicados). As colunas seguem a planilha da Divisão.
- **Com vencimento entre … e … dias:** complete as duas lacunas da frase (por exemplo, entre **31** e **60** dias) para ver só os convênios vigentes que vencem nesse prazo, a começar pelo que vence antes. Os campos começam com **0** e com os dias que faltam para o convênio mais distante de vencer; assim, a lista aparece inteira, inclusive os vencidos e os em tramitação.
- **Com aviso da importação:** quando a importação das planilhas grava um convênio com algum problema (por exemplo, uma data que não pôde ser lida ou um CNPJ inválido), aparece este botão, com o número de convênios. Toque nele para ver só esses convênios e corrigi-los. Ele some quando não há mais avisos pendentes.

O que significa cada etiqueta colorida:

| Etiqueta | Significa |
|---|---|
| **Vigente** (verde) | Convênio assinado e dentro do prazo. |
| **A iniciar** (azul) | Assinado, mas a vigência ainda não começou. |
| **Vencido** (vermelho) | O prazo acabou. |
| **Em tramitação** (laranja) | Ainda está sendo preparado; ainda não foi concluído. |
| **Com pendência** (roxo) | Em tramitação, mas parado à espera de algo (por exemplo, documento que falta). |
| **Cancelado** (cinza) | Foi cancelado (por exemplo, cadastrado por engano). |

Em todos os convênios, a linha mostra a **etapa atual** do processo e desde quando ela está registrada, abaixo da barra da vigência. Quando o convênio ainda não tem etapa, a linha diz "Nenhuma etapa registrada"; nos convênios importados das planilhas, ainda em tramitação, aparece o texto da etapa que veio da planilha.

Em cada convênio, a barra mostra quanto da vigência já passou. Quando faltam 90 dias ou menos, aparece "Vence em … dias" (em laranja a partir de 30 dias); também aparecem "Começa em … dias" e "Venceu há … dias".

## 4. Ver os detalhes de um convênio

Toque no convênio na lista. No alto, os ícones de copiar ao lado da **razão social** e do **processo SEI** copiam o texto para você colar em outra consulta. Você verá:

- a **vigência** numa linha do tempo, com o início, hoje e o fim, e quanto falta;
- os **dados** (situação, tipo de minuta, origem, objeto, observações);
- o **andamento do processo**, com cada etapa em sequência e a data;
- os **avisos da importação**, quando houver: o que a importação das planilhas não conseguiu gravar como estava na planilha. Corrija o convênio pelo botão de editar e depois toque em **Marcar como resolvidos**. Os avisos saem do convênio e do filtro, e uma nova importação não os traz de volta;
- os **alertas de vencimento enviados**: todo dia o sistema avisa a Divisão por e-mail quando um convênio fica a 365, 180, 90 ou 30 dias do fim, uma vez em cada prazo; aqui aparece cada aviso e quando foi mandado;
- o **histórico de alterações**, do mais novo para o mais antigo.

Para voltar à lista, use a seta no canto superior esquerdo.

## 5. Cadastrar uma nova concedente

**Antes de cadastrar um convênio, a empresa ou instituição precisa estar cadastrada.**

1. Abra a seção **Concedentes** e toque em **Nova concedente**.
2. Preencha:
   - **CPF ou CNPJ:** pode digitar com ou sem pontos e traços. Profissional liberal (pessoa física) usa o CPF.
   - **Razão social / nome:** o nome oficial.
   - **Nome fantasia:** o nome pelo qual ela é conhecida (opcional). Se existir, aparece nas listas e no convênio logo abaixo da razão social.
   - **Tipo:** escolha o que melhor descreve: Instituição Privada, Instituição Pública, Instituição de Ensino, Profissional Liberal, Integradora, MEI ou Outros. As concedentes cadastradas antes como OSCIP/ONG aparecem como Outros.
   - **UF** e **Cidade.**
   - **Ramo de atividade** e **E-mail** (opcionais).
3. Toque em **Salvar**.

O sistema confere o CPF/CNPJ. Se algum número estiver errado, aparece **"CPF ou CNPJ inválido"**: corrija e salve de novo. Se a empresa já estiver cadastrada, aparece **"Já existe concedente com este CPF/CNPJ"**; procure-a na lista em vez de cadastrar outra.

Para **corrigir** os dados de uma concedente, toque nela na lista, altere e salve.

**Filtrar as concedentes:** abaixo da busca, escolha um ou mais **tipos** de instituição, a situação dos **convênios** e o **local** (UF e cidade; dá para digitar para achar a cidade). Em **Convênio**, aparecem as concedentes que têm pelo menos um convênio naquela situação: a que tem um convênio vencido e outro vigente aparece nas duas. **Sem convênio** mostra as que não têm nenhum. Os filtros valem juntos, e **Limpar filtros** tira todos de uma vez.

**Exportar as concedentes:** na seção **Concedentes**, o botão **Exportar planilha** salva um arquivo `.csv`, que o Excel abre, com as concedentes que estão na tela (com a busca e os filtros aplicados). As colunas são razão social, nome fantasia, CPF/CNPJ, tipo, cidade, UF, ramo de atividade e e-mail.

## 6. Cadastrar um novo convênio

1. Na seção **Convênios**, toque em **Novo convênio** (no computador, no alto à direita; no celular, embaixo).
2. Em **Concedente**, digite parte da razão social, do nome fantasia ou do CNPJ e escolha na lista que aparece.
3. Preencha o que já souber:
   - **Nº do convênio** (exemplo: `PR-212/2026`).
   - **Solicitante** (quem pediu o convênio).
   - **Nº do processo SEI**, a **data de abertura no SEI**, o **e-mail do usuário que abriu o processo no SEI** e **outros e-mails** de contato (toque em **Adicionar e-mail**).
   - **Cursos de preferência:** toque em **Escolher cursos**, procure pelo nome do curso ou da cidade e marque quantos quiser. Se a concedente for **Instituição Pública**, os cursos também saem na página pública; nos demais tipos, ficam só no app.
   - Se a concedente for **Instituição Pública**, aparecem também o **nº do processo** e o **nº do convênio na instituição pública**; os dois saem na página pública.
   - **Situação:** *Em tramitação* enquanto estiver sendo preparado; *Com pendência* quando estiver parado à espera de algo; *Concluído* quando estiver assinado e concluído; *Cancelado* se for desfeito.
   - **Início** e **fim da vigência:** digite só os números (`27122031` vira `27/12/2031`) ou toque no ícone do calendário. No calendário, toque no mês e ano, no alto, para ir direto a outro ano. Para limpar a data, apague o texto.
   - **Minuta** (padrão UFF ou externa) e **Origem** (quem procurou quem).
   - **Nº** e **link da Resolução CEPEX**, **objeto** e **observações internas** (opcionais).
4. Toque em **Salvar**.

Um convênio **em tramitação** pode ser salvo incompleto, sem número e sem datas, para completar depois.

### Se aparecer um aviso em vermelho

| Aviso | O que fazer |
|---|---|
| **Concluído exige número e datas de vigência** | Para marcar como *Concluído*, preencha o número do convênio e as duas datas. Se ainda não tem, deixe *Em tramitação*. |
| **Data inválida. Use dd/mm/aaaa.** | A data está incompleta ou não existe no calendário (por exemplo, 31/02). Digite o dia, o mês e o ano com quatro algarismos. |
| **O fim da vigência deve ser depois do início** | Confira as datas: o fim não pode ser igual ou anterior ao início. |
| **A vigência máxima é de 5 anos** | O convênio pode durar até 5 anos, menos um dia. Exemplo: de 08/09/2026 a 07/09/2031. |
| **Já existe convênio com este número** | Esse número já está em outro convênio. Confira se não é duplicado. |
| **Escolha a concedente** | Falta selecionar a empresa ou instituição. |
| **E-mail inválido** | Confira o e-mail digitado (exemplo: `nome@empresa.com.br`). |

## 7. Corrigir ou atualizar um convênio

1. Abra o convênio e toque no **lápis**, no canto superior direito.
2. Altere o que precisar e toque em **Salvar**.

Tudo o que você mudar fica registrado no histórico.

**Não existe excluir.** Se um convênio foi cadastrado por engano, mude a situação para **Cancelado** (e, se quiser, explique nas observações internas). Assim a história fica guardada.

## 8. Registrar o andamento do processo

Cada vez que o processo avança, registre a etapa:

1. Abra o convênio e, em **Andamento do processo**, toque em **Registrar etapa**.
2. Escolha a **etapa**. A lista tem as 16 etapas do processo, até *Extrato de Publicação enviado para o Boletim de Serviço*, e já vem com a seguinte à última registrada. A primeira etapa depende do tipo da concedente: *Documentação incluída* quando ela é **Instituição Pública**, e *Documentação recebida* nos demais tipos.
3. Confira a **data** (já vem com a de hoje; para mudar, digite outra ou toque no ícone do calendário).
4. Se quiser, escreva uma **observação.**
5. Toque em **Registrar.**

A etapa aparece na lista do andamento, no histórico e, como **etapa atual**, na lista de convênios.

Se você registrou uma etapa por engano, toque na **lixeira vermelha** ao lado da data dela (**Excluir etapa**) e confirme. Só a **última** etapa pode ser excluída: para apagar uma anterior, exclua antes as que vêm depois dela. A etapa sai do andamento, a etapa atual volta para a anterior, e a exclusão fica no histórico.

## 9. Ler o histórico

No fim da tela de um convênio, o **Histórico de alterações** mostra frases como:

- *"fulano@uff.br criou o convênio"*
- *"fulano@uff.br alterou: fim da vigência, situação"*
- *"fulano@uff.br registrou a etapa Análise da documentação"*
- *"fulano@uff.br excluiu a etapa Análise da documentação"*

com o dia e a hora. O histórico **não pode ser editado nem apagado**, para garantir a transparência. Ele mostra **quem** alterou, **quando** e **quais campos**; não mostra o valor que havia antes.

## 10. Dúvidas frequentes

**Digitei errado o número de um convênio. E agora?**
Abra o convênio, toque no lápis, corrija o número e salve. A correção fica no histórico.

**Não encontro uma empresa na lista de concedentes.**
Pesquise pelo CNPJ ou por um pedaço do nome. Se realmente não existir, cadastre-a (seção 5).

**O convênio aparece como "Vencido", mas foi renovado.**
A renovação é feita cadastrando um novo convênio (ou ajustando as datas, se for o mesmo). A situação *Vencido* é automática: muda assim que a data final passa.

**Posso usar no celular?**
Sim. A tela se adapta ao tamanho do celular.

**Quem pode ver os dados?**
Só quem é da Divisão de Estágio e tem login. O CPF de pessoas físicas só aparece aqui dentro, nunca em páginas públicas.

**Algo deu errado ("Não foi possível salvar").**
Verifique a conexão com a internet e tente de novo. Se persistir, avise quem administra o sistema e conte o que estava fazendo.

## O que ainda não existe nesta versão

Estão previstos, mas **ainda não funcionam**: a página pública de consulta para empresas e o painel com gráficos. Os avisos automáticos de vencimento já estão prontos, mas só começam a chegar por e-mail quando o envio for configurado no servidor; até lá, use o filtro **Com vencimento entre** da lista de convênios.
