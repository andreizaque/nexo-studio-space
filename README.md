# Nexo Studio Space (NSS)

App de estudos do André para a FAAMA (2027), construído do zero sem depender dos créditos do Lovable.
Site: https://nexo-studio-space.vercel.app

Visual inspirado no estilo que o André escolheu: fonte Onest, fundo branco, superfícies `#f1f0ee`, cards pretos `#0a0a0a`, acento laranja queimado `#b15f2c`, loader escuro 000→100, watermark NEXO, menu overlay e animações suaves. Sem marca, textos ou imagens do site de referência.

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

## Dados e banco na nuvem (opcional)
Por padrão os dados ficam no navegador (`localStorage`). A integração com **Supabase** já está pronta no código, mas só ativa depois que o André:

1. Criar um projeto grátis em supabase.com.
2. Rodar, no SQL Editor do Supabase, o SQL mostrado em **Configurações → Conta e banco na nuvem** no NSS (cria a tabela `nss_data` com Row Level Security por usuário).
3. Colar no NSS, em Configurações, a URL do projeto e a chave **anon public** (nunca a `service_role`, nunca enviar chave ou senha por chat).
4. Criar a conta / entrar no NSS e usar **Enviar para a nuvem** / **Baixar da nuvem**.

A configuração e a chave anon ficam só no navegador; a senha nunca é salva e o token de sessão fica em `sessionStorage`. Sem essa ativação, nenhum dado sai do navegador.

## Rodar localmente
Sirva a pasta com qualquer servidor estático (ex.: `python3 -m http.server`) e abra no navegador. Abrir `index.html` direto também funciona, exceto o offline do PWA, que exige http(s).
