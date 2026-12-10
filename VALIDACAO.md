# Validação e decisões de engenharia — DevOps CORE v3.0

## Implementação

- RPC core_snapshot consolidada, com revisões independentes de escala e perfis.
- Cache em memória de até oito períodos, sincronização de 15 s somente em aba ativa e conectada.
- Salvamento somente dos dias alterados, bloqueio exclusivo transacional, RLS e auditoria.
- Escala mobile-first, ações rápidas, férias e compensação por intervalo, confirmação de descarte.
- Schema inicial unificado em uma transação; nenhuma migração anterior necessária.

## Validação executada

- `node --check docs/app.js`: aprovado.
- `python tests/smoke.py`: aprovado em Chromium headless com HTML/CSS/JS locais, localStorage simulado, sem Supabase; rede externa bloqueada.
- Testes: escala inicial, horários, total diário e semanal, férias cruzando semanas, compensação integral e parcial, observações apenas nos detalhes, alerta de conflito, alteração de jornada e sobreaviso, persistência demo, remoção de férias em lote, feriado, confirmação de descarte, restauração do formulário cancelado, ausência de erros JS, telas de 320/390 px.
- Não medimos Lighthouse, Core Web Vitals reais, latência de produção ou TPS do banco. A redução de chamadas é inferida do código, não um benchmark de velocidade. SQL revisado estaticamente, não executado em PostgreSQL/Supabase real. Testar duas contas e permissões antes de produção.
- Para reproduzir: instale Python, Playwright e Chromium (o teste usa /usr/bin/chromium; ajuste o caminho conforme seu ambiente). Execute `python tests/smoke.py` na raiz. O teste simula armazenamento e injeta arquivos em uma página, não testa publicação real. Para a produção, execute o checklist do README e teste nos celulares reais.

## Decisões e limites

Sem React ou novos frameworks, sem serviço de IA e sem gravação offline de dados reais. A atualização remota ainda usa polling de 15 s, não push em tempo real. Cache apenas em memória, sem persistir registros reais no localStorage. Auth do SDK mantém sessão conforme configuração padrão. A projeção de rodízio fixa de 2027 continua; troca de escala não recalcula todas as semanas futuras. Férias/compensação não mudam automaticamente responsável nem entrada. Não é sistema de folha de ponto. Fotos usam base64 reduzido, mas o snapshot não as reenvia a cada poll. A CDN do SDK ainda é dependência da versão conectada. Confirme autorização corporativa, não publique nomes ou dados reais sem aprovação. O pacote não foi publicado nem conectado a contas reais.
