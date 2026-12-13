# Tasks

## 1. Contrato de delegação de arrasto e monitoramento de zoom no MapaInterativoPage

- [x] 1.1 Escrever testes comportamentais em `frontend/test/pages/mapa_interativo_test.dart` cobrindo o `DelegadoArrastoCarrossel` (encaminhamento de arrasto com 1 dedo em visão panorâmica `1.0x`, notificação de estado ampliado ao dar zoom e retornar via recentralização/duplo toque, cancelamento de arrasto em gesto de 2 dedos e isolamento do modo standalone sem delegado) e confirmar falha inicial (Red) via `flutter test test/pages/mapa_interativo_test.dart`.
- [x] 1.2 Implementar `DelegadoArrastoCarrossel`, monitoramento reativo de zoom (`scale > 1.01`), `panEnabled` condicional no `InteractiveViewer` e docstrings em PT-BR em `frontend/lib/pages/mapa_interativo.dart`, verificando que todos os testes de `frontend/test/pages/mapa_interativo_test.dart` passam (Green).

## 2. Swipe horizontal, isolamento de zoom por página e setas animadas no MapasCarrosselPage

- [x] 2.1 Escrever testes de widget em `frontend/test/pages/mapas_carrossel_test.dart` cobrindo swipe horizontal para esquerda/direita em `1.0x` (com `MapaInterativoPage` real e com `mapBuilder` customizado), bloqueio do swipe quando o mapa ativo está ampliado (`scale > 1.01`), retomada do swipe após recentralizar/zoom-out, isolamento do estado de zoom entre páginas, cancelamento de arrasto ao fazer pinça com 2 dedos, não-interferência com o swipe do card flutuante de múltiplas vias e transição animada nos botões `<` e `>` (inclusive com mapa ampliado), confirmando falha inicial (Red) via `flutter test test/pages/mapas_carrossel_test.dart`.
- [x] 2.2 Implementar o controle de arrasto encaminhado via `PageController.position.drag`, física condicional (`PageScrollPhysics` vs `NeverScrollableScrollPhysics`) por página ativa, sincronização do indicador via `onPageChanged`, transição animada (`animateToPage`) nas setas `<` e `>` e docstrings em PT-BR em `frontend/lib/pages/mapas_carrossel.dart`, verificando que todos os testes de `frontend/test/pages/mapas_carrossel_test.dart` passam (Green).

## 3. Validação integrada, análise estática e cobertura de 100%

- [x] 3.1 Executar `flutter analyze`, `flutter test --coverage test/pages/mapas_carrossel_test.dart test/pages/mapa_interativo_test.dart` e validar 100% de cobertura nas linhas alteradas/adicionadas de `mapas_carrossel.dart` e `mapa_interativo.dart` (além da suíte de fronteiras `fronteiras_contratos_aresta_api_test.dart`).
- [x] 3.2 Validar os artefatos OpenSpec com `openspec validate swipe-carrossel-mapas-interativos` garantindo zero erros de validação.

## Workflow follow-up

- Sincronizar delta specs (`multi-map-navigation`) e arquivar a mudança OpenSpec (`openspec-archive-change`).
- Realizar commit na branch `feat/swipe-carrossel-mapas-interativos`, push, abertura de Pull Request e merge na `main`.
