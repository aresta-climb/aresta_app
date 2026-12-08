# Tasks

## 1. Internacionalização e Componente Dumb UI da Aba Perfil

- [x] 1.1 Atualizar `ChaveTexto.navMeusCroquis` para a forma curta (`'CROQUIS'` / `'TOPOS'` / `"TOPO'S"`) e adicionar `ChaveTexto.navPerfil` e `ChaveTexto.cadVerNaCaderneta` em `frontend/lib/idioma/modelo_idioma_app.dart` e nos 5 dicionários (`pt`, `en`, `es`, `de`, `nl`), atualizando e validando `frontend/test/idioma/` via TDD
- [x] 1.2 Criar via TDD `frontend/test/widgets/navegacao/icone_aba_perfil_test.dart` e `frontend/lib/widgets/navegacao/icone_aba_perfil.dart` cobrindo ícone padrão deslogado, avatar circular logado, fallback em erro de imagem, estado ativo e atalho `onLongPress`

## 2. Barra Inferior de 5 Abas, Remoção do Botão Redundante na Home e Atalho na Via

- [x] 2.1 Remover `btn_home_perfil` e `onProfile` de `frontend/lib/widgets/app_bar_home_aresta.dart` (corte limpo) e atualizar via TDD `app_bar_home_aresta_test.dart`, `home_test.dart`, `funcoes_home_test.dart` e `widget_test.dart`
- [x] 2.2 Atualizar via TDD `buildPrimaryBottomNav` (`biblioteca_funcoes_comuns.dart`), `TreeNavigationWrapper` (`wrapper_navegacao_arvore.dart`) e `executor_jornada_smoke.dart` para suportar a 5ª aba `Perfil` (`IndexedStack` quando autenticado, `LoginNode` quando desautenticado e `SettingsNode` no toque longo), validando `biblioteca_funcoes_comuns_test.dart` e `wrapper_navegacao_arvore_test.dart`
- [x] 2.3 Adicionar via TDD o atalho contextual `btn_ver_caderneta_via` em `CorpoDetalhesVia` (`via_functions.dart`) e `SecaoCadernetaVia` (`secao_caderneta_via.dart`), validando `secao_caderneta_via_test.dart` e `via_test.dart`
