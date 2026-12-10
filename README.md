# DevOps CORE v3.0 | Instalação inicial completa

Este pacote é autossuficiente e destinado a um banco novo. Não exige arquivos, versões ou migrações anteriores. A auditoria começa vazia.

Aplicação web mobile-first em HTML, CSS e JavaScript, hospedável no GitHub Pages, usando Supabase Auth e Postgres. Sem Node/npm na publicação. O SDK Supabase JS 2.49.4 é carregado por CDN somente quando configurado o Supabase. Horários de referência: America/Sao_Paulo.

## 1. Teste local (sem conta Supabase)

Na raiz deste projeto:

```bash
python3 -m http.server 8080 --directory docs
```

Abra `http://localhost:8080` e selecione **Experimentar demonstração**. O modo demo usa localStorage; não há sincronização ou bloqueio compartilhado nesse modo. Não insira dados reais na demonstração. A data inicial da demo é 04/01/2027; o botão Hoje navega para a data real.

## 2. Configurar Supabase

1. Crie um projeto Supabase novo e dedicado, aprovado para esse uso.
2. Abra **SQL Editor > New query**. Cole e execute o conteúdo de `supabase/schema.sql` uma única vez. O SQL cria as tabelas, regras RLS, funções de bloqueio e gravação, os quatro analistas e os feriados iniciais.
3. Em **Authentication > Users**, crie as quatro contas com os e-mails autorizados e senhas individuais fortes. Confirme os usuários conforme a configuração do projeto. Desabilite o cadastro público em Authentication (Signups). A lista `core_members` também impede acesso de contas não autorizadas.
4. Após criar as contas, execute a consulta de autorização abaixo, substituindo os e-mails fictícios pelos reais no SQL Editor. Confira que aparecem quatro linhas. Não publique os e-mails reais no GitHub. Para acesso somente leitura, use `false` em `can_edit`. Novos membros são autorizados pelo administrador via SQL, não pela interface.

```sql
-- FIRST create the users in Authentication > Users (disable public signup).
-- Replace each email with the actual account email before running. Do not commit real emails.
insert into public.core_members(user_id,display_name,can_edit)
select u.id, m.name, m.can_edit from auth.users u join (values
 ('gilson@example.invalid','Gilson',true),
 ('diego@example.invalid','Diego',true),
 ('anderson@example.invalid','Anderson',true),
 ('matheus@example.invalid','Matheus',true)
) as m(email,name,can_edit) on lower(u.email)=lower(m.email)
on conflict(user_id) do update set display_name=excluded.display_name,can_edit=excluded.can_edit;
-- Confirm all four users were inserted:
select display_name,can_edit from public.core_members order by display_name;
```

5. Em **Connect** ou **Project Settings > API Keys**, obtenha a Project URL e a chave **publishable** (`sb_publishable_...`) ou a chave legada `anon`.
6. Edite `docs/config.js`:

```js
window.CORE_CONFIG = {
  supabaseUrl: 'https://SEU-PROJETO.supabase.co',
  supabaseKey: 'sb_publishable_SUA_CHAVE',
  allowDemo: false
};
```

**Nunca** use `service_role`, `sb_secret_...` ou senha do banco no frontend. Uma chave publishable é pública por design; a proteção vem da autenticação, RLS e RPCs. Não desative RLS nem conceda escrita direta. Teste com duas contas antes de disponibilizar. Para reset de senha, use os mecanismos administrativos do Supabase; esta versão não inclui recuperação de senha na interface.


## 3. Publicar no GitHub Pages

Crie um repositório, extraia os arquivos na raiz (sem uma pasta intermediária), configure o `config.js` e envie:

```bash
git init -b main
git add .
git commit -m "Initial CORE schedule app"
git remote add origin https://github.com/SEU-USUARIO/devops-core-escala.git
git push -u origin main
```

Em **Settings > Pages > Build and deployment** selecione **Deploy from a branch**, branch `main`, pasta `/docs`, e clique em Save. Use o endereço mostrado no GitHub Pages. A pasta `docs` contém o site estático; SQL e README não são servidos pelo Pages, mas continuam visíveis no repositório caso este seja público.

**Segurança corporativa:** GitHub Pages normalmente é público; a autenticação restringe os dados do Supabase, não o acesso ao código HTML ou JS. O código e o SQL deste pacote contêm nomes de exemplo derivados da planilha (primeiros nomes) e a identificação do time. Antes de enviar a um repositório público, substitua os dados identificáveis por nomes fictícios, remova o seed/demonstração identificável e insira os dados reais privadamente no Supabase, ou use hospedagem/repositório corporativo aprovado. Verifique política de segurança, LGPD, retenção, classificação e autorização para fotos/escala; não coloque incidentes, dados de clientes, segredos ou informações médicas nas observações. Não use projeto pessoal para dados corporativos sem autorização.

## 4. Usar no celular

- No Safari (iOS), abra o endereço, use Compartilhar > Adicionar à Tela de Início. No Android, menu do Chrome > Adicionar à tela inicial, conforme disponibilidade.
- Toque em um dia para ler eventos e justificativas. Toque em **Editar este dia** para alterar responsável, eventos e observação. Adicione quantos eventos forem necessários (até 20 por dia).
- Na visão Semana, a tabela exibe os horários dos quatro analistas, total diário e avatar do responsável. **Editar jornadas da semana** modifica horários/status individuais; **Alterar responsável da semana** troca os sete dias preservando os outros dados. Na visão Mês, os avatares identificam o responsável e cada célula informa a quantidade de analistas trabalhando.
- Use **+ Férias / compensação de horas** para selecionar analista, tipo, início, fim, horas por dia (quando aplicável) e justificativa obrigatória. Férias incluem todos os dias do período, inclusive fins de semana; compensação é aplicada aos dias de trabalho. Compensação integral e férias retiram o analista do total diário; parcial mantém o horário de trabalho com marcador. O período pode ter até 366 dias e é salvo em uma única transação. A justificativa aparece apenas nos detalhes ou edição do dia, não na tabela.
- Um conflito com o responsável de sobreaviso gera alerta, mas não troca o plantonista automaticamente. Para corrigir ou remover uma ausência, toque no dia, edite/remova o evento e salve; para atualizar um intervalo, cadastre novamente o mesmo tipo e analista nas datas desejadas. Para remoção em lote, use **Remover ausência**, selecione analista, tipo e intervalo. Use **+ Feriado** para cadastrar feriados em lote.
- Toque no avatar de um analista para cadastrar/remover uma foto. Foto quadrada reduzida a 192 px, salva no banco; todos os membros podem ver e editores podem trocar.
- O histórico exibe as últimas 50 alterações; detalhes antes/depois dos registros de dias ficam na tabela de auditoria (restrita a membros). Não apague logs sem política de retenção.

## 5. Regra de rodízio e limites

A escala padrão começa em 01/01/2027 e replica o Excel: Diego 01–03/01; Matheus 04–10/01; Diego 11–17/01; Gilson 18–24/01; Anderson 25–31/01. O padrão se repete de quatro em quatro semanas. Antes de 01/01/2027, não há sugestão de responsável. A projeção futura é calculada no cliente com a regra fixa; exceções e eventos salvos no Supabase prevalecem. Não há editor da regra global de rodízio nesta versão; alteração de longo prazo exige mudar o código ou registrar semanas manualmente. A escala além da imagem é uma projeção, não uma escala confirmada. Foram cadastradas somente as quatro datas de feriado visíveis no Excel; valide outras datas com a equipe.

O aplicativo gerencia sobreaviso, horários de entrada e eventos. Horários padrão: Gilson, Diego e Anderson 09:00; Matheus 08:00. Dias úteis são escalados por padrão, fins de semana e feriados gerais não. Ausências individuais cadastradas como eventos têm prioridade sobre horários individuais; uma jornada explícita pode substituir um feriado geral. Não importa automaticamente toda a planilha, não calcula horário de saída, duração da jornada, percentual de pagamento (100%) ou folha de ponto. Compensação parcial não altera automaticamente o horário de entrada; ajuste-o se necessário. O total diário representa pessoas com jornada prevista, não presença real. O indicador semanal de analistas conta pessoas distintas; jornadas previstas somam os totais diários. O total de horas é o somatório de eventos cadastrados. O calendário não calcula feriados automaticamente e a escala não exige cobertura caso o usuário escolha Sem responsável. Não há modo offline para dados reais: o Supabase precisa estar acessível. O manifesto permite atalho na tela inicial, não inclui service worker/cache offline.

## 6. Controle de concorrência

`core_lock` tem uma única linha por time. `core_acquire` usa SELECT FOR UPDATE para serializar tentativas concorrentes. Cada edição gera um token UUID novo, inclusive em abas da mesma conta. O bloqueio dura 120 segundos e o cliente tenta renovar a cada 30 segundos. Após adquirir, o editor relê os dados. `core_save_days` e `core_save_avatar` verificam o usuário/token/validade com bloqueio da mesma linha e gravam tudo em uma transação, auditam e liberam o lock. Sem token válido, o banco rejeita a alteração. A leitura continua disponível; as outras telas consultam a RPC core_snapshot a cada 15 s enquanto visíveis e conectadas (não é WebSocket). A RPC devolve os registros ou avatares apenas se a revisão mudou ou o período não está no cache temporário. Se a aba dormir, o TTL pode expirar; reabra a edição se isso ocorrer. O salvamento pode falhar devido à rede; confira se o registro foi persistido ao reconectar.

## 7. Teste de aceitação antes de produção

- [ ] Usuário sem login ou sem cadastro em core_members não acessa dados; usuário somente consulta não escreve.
- [ ] Login com dois editores em navegadores separados: A edita; B tenta editar e é recusado pelo banco. B consegue consultar dados anteriores.
- [ ] A salva; B vê novo valor após atualização/poll; A cancela e B obtém lock.
- [ ] Feche a aba de A sem cancelar: após 120 s sem renovação, B pode editar. Token antigo de A não salva.
- [ ] Mesma conta em duas abas: apenas a aba com token válido pode editar.
- [ ] Teste escrita direta via API usando publishable/anon e JWT de editor: INSERT/UPDATE/DELETE nas tabelas devem falhar.
- [ ] Valide que troca semanal preserva eventos, observações e feriados; salve mais de um evento por dia.
- [ ] Cadastre férias por intervalo que cruza semanas, compensação parcial e integral; confirme totais, justificativa oculta no calendário e alertas de conflito.
- [ ] Teste upload de foto, cancelamento, auditoria e visualização em iPhone/Android.
- [ ] Revise logs, backups, acessos e autorização corporativa.

Referências: https://supabase.com/docs/guides/database/postgres/row-level-security ; https://supabase.com/docs/guides/getting-started/api-keys ; https://docs.github.com/pt/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site

## 8. Desempenho e validação

Consulte `VALIDACAO.md` para decisões e testes. O cache guarda até oito períodos somente na memória da sessão e é invalidado após salvar. Navegação para períodos não carregados mostra estado de carregamento, em vez de dados presumidos. Se a atualização falhar, a tela sinaliza falta de sincronização e impede iniciar edição. Botões de salvar/cancelar acompanham a rolagem no editor, e rascunhos alterados exigem confirmação ao cancelar. O aplicativo não adiciona IA externa ao fluxo: isso reduz dependências e não envia dados de escala a modelos externos.
