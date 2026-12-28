# Tasks

## 1. Testes Arquiteturais, Fakes, Unitários e Smoke CI (Red)

- [x] 1.1 Atualizar `frontend/test/architecture/fronteiras_contratos_aresta_api_test.dart` e `frontend/test/architecture/README.md` incluindo `'perfil.arestaclimb.com'` nos hosts proibidos fora de `aresta_api`.
- [x] 1.2 Atualizar `frontend/test/fakes/backend_auth_http_fake.dart` (emitindo `baseUrl: request.url.origin`) e `frontend/test/fakes/backend_auth_http_fake_test.dart` (usando `urlServidorPadraoMidiaPerfil` e cobrindo origem canônica + customizada sem `/perfil/`).
- [x] 1.3 Atualizar `frontend/test/tool/release_tools/servidor_smoke_ci_test.dart` (exigindo `GET 200` pós-`PUT` com `?v=`, `GET 404` pós-`DELETE` e `GET 404` na rota legada `/perfil/*` ou `?v=` inválido) e os testes de perfil/autenticação (`sincronizador_perfil_supabase_test.dart` com caso loopback + caso legado via `ClienteHttpFake`, `cliente_supabase_autenticacao_test.dart`, `servico_autenticacao_test.dart`, `perfil_escalador_test.dart`, `decodificador_indice_dinamico_test.dart`, `funcoes_hub_perfil_caderneta_test.dart`, `edicao_perfil_view_model_test.dart`).

## 2. Implementação e Documentação (Green)

- [x] 2.1 Atualizar `frontend/lib/services/autenticacao/sincronizador_perfil_supabase.dart` (passando `baseUrl: baseMidia` e atualizando docstrings linhas 30 e 500), `frontend/lib/services/smoke_ci/etapas_conta_e_catalogo_smoke.dart` (passando `baseUrl: configuracao.uriBase.toString()`) e `frontend/tool/release_tools/servidor_smoke_ci.dart` (validando `path + query` via `extrairEnderecoMidiaPerfilDeUrl`, retornando `404` quando ausente/deletado e `404` explícito para `/perfil/*` ou `?v=` inválido).
- [x] 2.2 Atualizar a documentação em `frontend/lib/data/modelos/perfil_escalador.dart`, `docs/recursos/README.md` (incluindo tabela da Seção 4 e `512×512`), `frontend/README.md` e `frontend/lib/services/README.md`.

## 3. Validação Completa (`aresta_app`)

- [x] 3.1 Executar `flutter analyze --fatal-infos --fatal-warnings`, `flutter test --coverage` e `dart run tool/coverage_report.dart --minimo=100` em `frontend/`, confirmando 100% verde.
