# Design: Tradução Offline-First de Croquis no App (PEA-0023 — Fase 2)

- **Chaves Tipadas (`CamposTraducaoCroqui`)**: centraliza as 16 chaves canônicas da Matriz §2.2 da PEA-0023 em `lib/data/modelos/traducao_croqui.dart`, garantindo consumo limpo e seguro contra erros de digitação em todos os ViewModels e páginas.
- **Negociação BCP 47**: `GerenciadorTraducaoCroqui` solicita `ControladorIdiomaApp.instancia.idiomaAtual.codigoBcp47`, compara `idiomaAtivo` contra `croqui.idiomaOriginal` via `ResolvedorTraducaoCroqui.idiomasEquivalentes` (evitando download ou fallback redundante quando `pt-PT` lê `pt-BR` ou `en-US` lê `en`) e carrega `traducoes/<tagBcp47>.binarypb`.
- **Orçamento de Meio Frame**: leitura de disco, verificação SHA-256 e `PacoteTraducaoCroqui.fromBuffer` rodam em `Isolate.run`, entregando um mapa plano `O(1)` (`"$uid::$campo"`) sem bloquear o UI Isolate.
- **Observabilidade Sentry**: SHA-256 divergente, Protobuf corrompido ou erro HTTP definitivo são reportados via `AppLogger` com `StackTrace` completo mantendo fallback explícito ao texto original.
