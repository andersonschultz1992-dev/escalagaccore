# Prompt de implementação

Atue como arquiteto de software, engenheiro full-stack e especialista em UX mobile. Implemente um aplicativo web estático, em português brasileiro, para controle de escala de sobreaviso do time DevOps CORE (Core, Crédito e Risco), substituindo o Excel atual. O frontend deve ser publicável no GitHub Pages e a persistência compartilhada deve usar Supabase/Postgres, sem exigir servidor próprio.

## Requisitos
- Interface mobile-first, sem rolagem horizontal, com calendário semanal em matriz semelhante ao Excel (quatro horários, total diário e sobreaviso), mensal em grade de sete colunas e navegação por períodos.
- Quatro analistas: Gilson, Diego, Anderson e Matheus. Avatar individual com foto opcional e iniciais como fallback; destaque do responsável atual.
- Rodízio de segunda a domingo. Base inicial do Excel: Diego de 01 a 03/01/2027; Matheus de 04 a 10/01; Diego de 11 a 17/01; Gilson de 18 a 24/01; Anderson de 25 a 31/01; repetir essa sequência como previsão ajustável.
- Horários padrão 09:00 para Gilson, Diego e Anderson, 08:00 para Matheus; editar horários e status individuais por dia/semana. Totais diários e semanais, sem rolagem lateral.
- Cadastro de férias por intervalo e compensação parcial/integral com justificativa, horas por dia e atualização dos totais de trabalho. Alerta de conflito com sobreaviso, sem trocar automaticamente.
- Alteração manual por dia ou semana, inclusive dia sem responsável. Alteração semanal preserva demais registros.
- Registrar feriados, compensação, folga, férias, afastamento, hora extra e outros eventos; permitir vários por dia, analista associado, horas e descrição. Feriados da planilha inicial: 01/01, 02/02, 08/02 e 09/02 de 2027. Não presumir os demais feriados.
- Observação/justificativa integral visível apenas após tocar no dia, sem exibir seu conteúdo no calendário.
- Autenticação Supabase por e-mail/senha, acesso por lista de membros, papéis editor e consulta. Não incluir credenciais privadas no frontend.
- Bloqueio global exclusivo, atômico e validado no Postgres, por usuário e token aleatório por edição. TTL de 120 s, renovação periódica, expiração automática em caso de desconexão, liberação ao salvar ou cancelar. Não permitir escrita direta nas tabelas para os clientes. Revalidar bloqueio na transação de gravação e registrar auditoria. Recarregar os dados após obter o bloqueio para evitar sobrescrita de estado antigo.
- Consulta permanece acessível durante a edição. Atualizar os dados compartilhados em até 15 segundos quando houver conexão e aba ativa, ao retornar à aba e ao salvar.
- Resumo de dias cobertos, feriados, horas compensadas e extras, sem inferir cálculo salarial. Fotos armazenadas no banco, comprimidas no navegador.
- Entregar frontend HTML/CSS/JS, schema SQL único de instalação inicial com RLS e RPCs, instruções de cadastro de membros no README, README, manifesto e ícones para atalho mobile, modo demonstração explicitamente separado dos dados reais e testes manuais de aceitação.
- Validar sintaxe do JS e testar navegação/edição em viewport mobile. Informar dependências, limites e testes que dependem de um Supabase real. Não afirmar publicação ou validação remota se não executadas.


## Desempenho e experiência de uso
Atue como engenheira de software/SRE: preserve a escala e regras de negócio; consolide leituras na RPC core_snapshot com revisões independentes de dias e perfis, cache limitado em memória, controle de respostas fora de ordem e pausa de polling em abas ocultas. Priorize tabela, ações rápidas, estados claros, confirmação de descarte, feriados e remoção de ausências por intervalo. Preserve RLS e lock transacional. Entregue instalação inicial consolidada, testes reproduzíveis e documentação dos limites. Não introduza serviços de IA, frameworks pesados ou armazenamento offline de dados reais sem necessidade.
