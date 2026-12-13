# Nexo Studio Space (NSS)

App de estudos do André para a FAAMA (2027), construído do zero sem depender dos créditos do Lovable.
Site: https://nexo-studio-space.vercel.app

Visual inspirado no estilo que o André escolheu, redesenhado mobile-first em 13/12/2026 depois que ele achou a primeira versão feia e não achou o botão de criar conta: fonte Onest, paleta **branco e preto com branco principal** (correção do André em 13/12/2026) e **Swiss Design** (número 2 do reel de estilos que ele mandou): grade rígida, tipografia grande em caixa-baixa, labels em caixa-alta, números 01/02/03 como elemento gráfico, filetes de 1px, cantos retos, sem gradiente/blur/sombra decorativa e movimento mínimo. Loader branco 000→100, menu floating descolado das bordas e barra inferior chapada no celular. Sem marca, textos ou imagens do site de referência.

## O que funciona
- Painel com horas de hoje, questões, streak, próxima prova, metas e horas por matéria
- Estudo: Pomodoro/Flowtime em flip-clock, pausa que congela de verdade, modo bônus sem fechar sozinho, contador de questões, sessão manual
- Matérias com tópicos e prioridade em 4 níveis
- Notas com média parcial (vazio não conta como zero), recuperação só substitui se for maior, aprovação editável, média ponderada
- Flashcards com decks, virar, anterior/próximo e embaralhar
- Cronograma semanal arrastável + **cronograma inteligente por regras** (prioridade, notas, provas próximas, meta semanal, pausas de 5/10/15 min e janela de estudo editável)
- Provas com countdown e metas
- Assistente de estudos **local** (regras + dados do próprio NSS; ainda não é uma IA externa)
- Laboratório: figuras geométricas não planas e volumes, com calculadora e exercícios
- Calculadora científica flutuante com histórico, porcentagem, trigonometria em graus, equação linear e gráfico f(x)
- Foco separado do Estudo, com 7 atividades de exemplo e metas opcionais
- Configurações: tema claro/escuro, Pomodoro, exportar/importar JSON validado, reset
- PWA instalável com offline básico (`manifest.json` + `sw.js`)
- **19 princípios de UX e animação** (inspirados num reel que o André mandou, sem copiar tela/textos/marca): stagger nos cards, menu/calculadora/flashcard crescendo a partir do toque, squash ao tocar, feedback imediato (<400ms), botões grandes perto do polegar, um único preto para a ação principal, animações de 150–260ms interrompíveis, contador de questões voando em arco e celebração com check branco sobre preto ao concluir sessão/meta/exercício. Respeita `prefers-reduced-motion`

- **10 detalhes de design UI/CSS** (inspirados num reel que o André mandou, sem copiar tela/textos/marca): raio concêntrico (interno = externo − padding) no hero, barra inferior, cronograma, calculadora e cronômetro; bordas translúcidas que se misturam a qualquer fundo; marcador de matéria em tons de cinza/preto com rótulo textual (cor salva antiga vira tom de cinza só na apresentação, dado intacto); gradientes neutros preto/cinza; ícones SVG com traço no peso do rótulo (ativo mais grosso); máscara com fade nas bordas de listas horizontais só quando há overflow; troca de ícone play/pause e copiar→check com blur curto; profundidade no dark mode por superfícies que clareiam conforme sobem; altura dinâmica `100dvh` com fallback e safe-area para nada ficar atrás da barra do navegador no celular; diagramas do Laboratório com fundo branco em `mix-blend-mode: multiply` só no tema claro. Respeita `prefers-reduced-motion`

- **4 efeitos escolhidos** (de um reel com 10 efeitos que o André mandou; só entraram os que combinam com app de estudos no celular, sem copiar tela/textos/marca): **clip-path reveal** — painel preto abre a partir do botão/card ao estudar agora, iniciar cronômetro/Foco, abrir Provas/Metas, Notas ou estudar uma matéria do card (450ms, não trava a navegação; reduced-motion vira fade); **momentum/spring** — token spring tátil padronizado de 300ms em cards de matérias, chips e botões do Estudo, flashcard quica de leve ao virar e ao trocar de card; **cylinder carousel contido** — só na seleção de baralhos dos Flashcards e na fileira de matérias do Painel, `rotateY` discreto conforme o scroll horizontal, com snap e texto legível; **genie simplificado** — cards empilhados sticky ao rolar o Painel e a lista de Matérias no celular, o anterior encolhe com scale/translateY + sombra enquanto o próximo cobre. Só `transform`, `opacity` e `clip-path`, sem canvas/WebGL. Ficaram fora de propósito: liquid cursor reveal, 3D page flythrough, particle disintegration, 3D product flip, hyperspace tunnel e agentic build (cursor/desktop, WebGL pesado, bateria, enjoo ou distração do estudo). Respeita `prefers-reduced-motion`

- **Dashboard glass branco/preto no Painel** (inspirado num reel que o André mandou, sem copiar marca, textos, foto ou imagens): fundo branco com respiro, painel de vidro claro com blur, sidebar translúcida no desktop e barra inferior branca no celular com item ativo em pill preto, busca de matéria, saudação por horário com chip de sequência, hero da próxima prova com countdown, 4 stat cards (horas/questões de hoje, sequência, meta da semana) com count-up, gráfico de barras preto/cinza Semana/Mês com linha de meta, donut de horas por matéria da semana em escala de cinza, metas e próximas provas em linhas de vidro com badges de urgência e banner de conta/sincronização. Só dados reais do estado, estados vazios honestos, contraste conferido no claro e no escuro. Respeita `prefers-reduced-motion`

- **Menu floating nº 8** (de um reel com 8 estilos de navegação lateral que o André mandou; ele escolheu o número 8, sem copiar tela/textos/marca): o antigo menu de tela cheia virou um painel flutuante descolado das bordas, aberto pelo hambúrguer no topo esquerdo — vidro branco com blur, raio 24px, sombra difusa, véu leve, itens com ícone e item ativo em pill preto, botão preto de Criar conta no rodapé do painel para quem ainda não tem conta. Fecha pelo hambúrguer, tocando fora, no X, com Esc, com swipe para a esquerda e ao navegar; entrada de 300ms com stagger de 20ms, saída de 200ms, movimento interrompível, foco preso no painel e devolvido ao hambúrguer. Não cobre a barra inferior nem os controles do cronômetro (altura máxima com `100dvh` + safe-area e rolagem interna da lista). Respeita `prefers-reduced-motion`

- **Swiss Design em branco e preto** (número 2 de um reel de estilos de design que o André mandou; sem copiar marca, textos ou imagens, e sem o bloco de cor do exemplo porque a paleta dele é branco e preto com branco principal): fundo branco plano, títulos enormes em caixa-baixa com ponto final (estudar. / matérias. / notas.), label numerado em caixa-alta acima de cada tela, listas em linhas com filete e índice 01/02/03, cards retos com borda de 1px e sem sombra, botões retangulares pretos que invertem ao pressionar, chips outline, progresso em barra fina reta, dashboard com a mesma estrutura mas sem vidro/gradiente, floating branco chapado de raio mínimo, barra inferior branca com filete superior e ativo marcado por traço preto, cronômetro com número tabular enorme. Tema escuro é a inversão suíça. Movimento contido de 150–250ms, respeitando `prefers-reduced-motion`

## Dados e banco na nuvem
Os dados ficam no navegador (`localStorage`) e podem ser copiados para a conta do André na nuvem. O projeto **Supabase** do NSS (São Paulo, plano Free) já está criado e configurado no código, com a tabela `nss_data` e Row Level Security por usuário: cada conta só lê e grava a própria linha.

Para usar, o André toca em **Criar conta** no topo do site ou no banner da tela inicial (também há a aba **Conta** na navegação inferior do celular e o atalho em Configurações):

1. Criar a conta com um e-mail dele e uma senha inventada para o NSS (mínimo 6 caracteres).
2. Se o NSS pedir confirmação de e-mail, abrir o e-mail, tocar no link e voltar para **Entrar**.
3. Pronto: a **sincronização é automática**. Ao entrar e ao abrir o site, o NSS compara este aparelho com a nuvem usando a última base conhecida; ao alterar qualquer dado logado, salva local na hora e envia sozinho com debounce curto. Sem internet, a pendência fica guardada e é enviada quando a conexão volta. Se este aparelho e a nuvem mudarem ao mesmo tempo, o NSS mostra um conflito e pergunta qual versão manter, sem sobrescrever nada em silêncio. Os botões **Enviar para a nuvem**/**Baixar da nuvem** continuam como reserva manual (baixar pede confirmação antes).

A chave pública (anon/publishable) vai no código do cliente por desenho e é protegida pelo RLS; nunca usar `service_role`/secret no cliente e nunca enviar senha por chat. A senha nunca é salva; os tokens de sessão ficam no navegador para não precisar entrar toda vez, e **Sair** apaga a sessão local. Em **Avançado** dá para trocar o projeto Supabase ou voltar ao padrão.

## Rodar localmente
Sirva a pasta com qualquer servidor estático (ex.: `python3 -m http.server`) e abra no navegador. Abrir `index.html` direto também funciona, exceto o offline do PWA, que exige http(s).
