# Tasks

## 1. Gerenciamento de Foco na Barra de Busca da Aba Explorar

- [x] 1.1 Escrever testes comportamentais em `frontend/test/widgets/explorar/barra_busca_filtros_explorar_test.dart` cobrindo: (a) toque externo des-seleciona o campo mantendo o texto buscado, (b) submissão pelo teclado (`TextInputAction.search`) des-seleciona mantendo o texto, (c) toque no botão limpar (`X`) preserva o foco quando o campo estava focado e mantém des-selecionado quando o campo estava fechado — confirmar falha inicial (TDD Red), implementar `FocusNode`, `onTapUpOutside`, `textInputAction`, `onSubmitted` e `TextFieldTapRegion` em `frontend/lib/widgets/explorar/barra_busca_filtros_explorar.dart` e verificar passagem dos testes com 100% de cobertura (TDD Green).

## 2. Desfoco em Gestos de Lista, Gaveta e Globo 3D na Aba Explorar

- [x] 2.1 Escrever testes comportamentais em `frontend/test/widgets/explorar/lista_catalogo_explorar_classica_test.dart`, `frontend/test/widgets/explorar/gaveta_deslizante_explorar_test.dart` e `frontend/test/widgets/explorar/superficie_globo_explorar_test.dart` verificando o desfoco ao iniciar rolagem na lista clássica, rolagem/arrasto na gaveta e gesto no globo 3D — confirmar falha inicial (TDD Red), adicionar `keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag` e desfoco no início de arrasto da alça/globo em `lista_catalogo_explorar_classica.dart`, `gaveta_deslizante_explorar.dart` e `superficie_globo_explorar.dart` e verificar passagem dos testes com 100% de cobertura (TDD Green).

## 3. Isolamento de Foco entre Abas e Rotas Empilhadas na Árvore de Navegação

- [x] 3.1 Escrever testes comportamentais em `frontend/test/navigation/wrapper_navegacao_arvore_test.dart` cobrindo: (a) focar a busca na aba `Explorar`, trocar para outra aba (`Início`/`Comunidade`) e voltar para `Explorar` mantendo o texto buscado sem reabrir foco/teclado, e (b) focar a busca na aba `Explorar`, empilhar rota filha (`PicoNode`) e voltar mantendo o texto buscado sem reabrir foco/teclado — confirmar falha inicial (TDD Red), envolver cada aba em `ExcludeFocus(excluding: !abaVisivel)` em `frontend/lib/navigation/wrapper_navegacao_arvore.dart`, atualizar a documentação pertinente em `frontend/lib/navigation/README.md` se aplicável e verificar passagem dos testes com 100% de cobertura (TDD Green).

## 4. Verificação Integrada, Análise Estática e Cobertura

- [x] 4.1 Executar `flutter analyze --fatal-infos --fatal-warnings`, a suíte completa `flutter test` e conferir cobertura comportamental LCOV de 100% em todos os arquivos Dart modificados.

## Workflow follow-up

- Sincronizar a spec delta em `openspec/specs/navigation/spec.md` e arquivar a mudança com `openspec-archive-change`.
- Commitar com DCO (`git commit -s`) em branch `fix/foco-busca-explorar`, abrir Pull Request com dispensa explícita de PEA, aguardar/validar checks e concluir o merge na `main`.
