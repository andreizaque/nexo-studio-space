# Nexo Studio Space (NSS)

App de estudos do André para a FAAMA (2027), construído do zero sem depender dos créditos do Lovable.
Site: https://nexo-studio-space.vercel.app

Visual inspirado no estilo que o André escolheu, redesenhado mobile-first em 13/12/2026 depois que ele achou a primeira versão feia e não achou o botão de criar conta: fonte Onest, fundo quente `#f7f6f3`, superfícies `#f1f0ee`, cards pretos `#0a0a0a`, acento laranja queimado `#b15f2c`, hero preto com watermark NEXO, loader escuro 000→100, menu overlay, navegação inferior no celular e animações suaves. Sem marca, textos ou imagens do site de referência.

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
- **19 princípios de UX e animação** (inspirados num reel que o André mandou, sem copiar tela/textos/marca): stagger nos cards, menu/calculadora/flashcard crescendo a partir do toque, squash ao tocar, feedback imediato (<400ms), botões grandes perto do polegar, um único laranja para a ação principal, animações de 150–260ms interrompíveis, contador de questões voando em arco e celebração com check laranja ao concluir sessão/meta/exercício. Respeita `prefers-reduced-motion`

- **10 detalhes de design UI/CSS** (inspirados num reel que o André mandou, sem copiar tela/textos/marca): raio concêntrico (interno = externo − padding) no hero, barra inferior, cronograma, calculadora e cronômetro; bordas translúcidas que se misturam a qualquer fundo; paleta de matérias em OKLCH com luminosidade/croma constantes e só o matiz variando (cor antiga é convertida para o matiz OKLCH, texto pequeno escurecido para contraste); gradientes interpolados em OKLCH com fallback; ícones SVG com traço no peso do rótulo (ativo mais grosso); máscara com fade nas bordas de listas horizontais só quando há overflow; troca de ícone play/pause e copiar→check com blur curto; profundidade no dark mode por superfícies que clareiam conforme sobem; altura dinâmica `100dvh` com fallback e safe-area para nada ficar atrás da barra do navegador no celular; diagramas do Laboratório com fundo branco em `mix-blend-mode: multiply` só no tema claro. Respeita `prefers-reduced-motion`

## Dados e banco na nuvem
Os dados ficam no navegador (`localStorage`) e podem ser copiados para a conta do André na nuvem. O projeto **Supabase** do NSS (São Paulo, plano Free) já está criado e configurado no código, com a tabela `nss_data` e Row Level Security por usuário: cada conta só lê e grava a própria linha.

Para usar, o André toca em **Criar conta** no topo do site ou no banner da tela inicial (também há a aba **Conta** na navegação inferior do celular e o atalho em Configurações):

1. Criar a conta com um e-mail dele e uma senha inventada para o NSS (mínimo 6 caracteres).
2. Se o NSS pedir confirmação de e-mail, abrir o e-mail, tocar no link e voltar para **Entrar**.
3. Pronto: a **sincronização é automática**. Ao entrar e ao abrir o site, o NSS compara este aparelho com a nuvem usando a última base conhecida; ao alterar qualquer dado logado, salva local na hora e envia sozinho com debounce curto. Sem internet, a pendência fica guardada e é enviada quando a conexão volta. Se este aparelho e a nuvem mudarem ao mesmo tempo, o NSS mostra um conflito e pergunta qual versão manter, sem sobrescrever nada em silêncio. Os botões **Enviar para a nuvem**/**Baixar da nuvem** continuam como reserva manual (baixar pede confirmação antes).

A chave pública (anon/publishable) vai no código do cliente por desenho e é protegida pelo RLS; nunca usar `service_role`/secret no cliente e nunca enviar senha por chat. A senha nunca é salva; os tokens de sessão ficam no navegador para não precisar entrar toda vez, e **Sair** apaga a sessão local. Em **Avançado** dá para trocar o projeto Supabase ou voltar ao padrão.

## Rodar localmente
Sirva a pasta com qualquer servidor estático (ex.: `python3 -m http.server`) e abra no navegador. Abrir `index.html` direto também funciona, exceto o offline do PWA, que exige http(s).
