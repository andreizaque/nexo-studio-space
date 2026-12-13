# Nexo Studio Space (NSS)

App de estudos do André para a FAAMA (2027), construído do zero sem depender dos créditos do Lovable.

Visual inspirado no estilo que o André escolheu: fonte Onest, fundo branco, superfícies #f1f0ee, cards pretos #0a0a0a, acento laranja queimado #b15f2c, loader escuro 000→100, watermark NEXO, menu overlay e animações suaves.

## O que funciona nesta V1
- Painel com horas de hoje, questões, streak, próxima prova, metas e horas por matéria
- Estudo: Pomodoro/Flowtime em flip-clock, pausa que congela, modo bônus, contador de questões, sessão manual
- Matérias com tópicos e prioridade em 4 níveis
- Notas com média parcial (vazio não conta como zero), recuperação e média de aprovação editável
- Flashcards com decks
- Cronograma semanal arrastável + sugestão por prioridade
- Provas com countdown e metas
- Calculadora científica flutuante com histórico, equação linear e gráfico f(x)
- Foco separado, com 7 atividades de exemplo e metas opcionais
- Configurações, tema claro/escuro, exportar/importar JSON

## Dados
Nesta V1 os dados ficam no navegador (localStorage), em modelos estruturados prontos para migrar para banco na nuvem. Começa zerado, exceto as 7 atividades de exemplo do Foco.

## Rodar localmente
Abra `index.html` no navegador ou sirva a pasta com qualquer servidor estático.
