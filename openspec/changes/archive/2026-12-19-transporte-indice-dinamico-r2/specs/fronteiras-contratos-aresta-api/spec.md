## MODIFIED Requirements

### Requirement: Fiscalização Estática Automatizada contra Endpoints e Schemas Fora de Contrato
Os repositórios clientes DEVEM (MUST) executar testes arquiteturais automatizados que falhem caso arquivos `.proto` sejam criados fora de `aresta_api/proto/`, caso literais de hosts ou rotas próprias do ecossistema (incluindo `dinamico.arestaclimb.com`, `/v1/indice.binarypb`, `/v1/picos/` e `serving.arestaclimb.com/perfil/`) apareçam fora de `aresta_api`, ou caso código cliente referencie `estado_clima_picos`.

#### Scenario: Detecção de URL ou rota própria do ecossistema hardcoded no código-fonte cliente
- **WHEN** um módulo de produção no aplicativo ou no editor declara manualmente uma string literal contendo host `*.supabase.co`, `catalogo.arestaclimb.com`, `previa.arestaclimb.com`, `feedback.arestaclimb.com`, `serving.arestaclimb.com/perfil/`, `dinamico.arestaclimb.com` ou prefixos `/rest/v1/`, `/functions/v1/`, `/auth/v1/`, `/storage/v1/`, `/api/v1/perfil/`, `/v1/indice.binarypb` ou `/v1/picos/` em vez de importar as constantes geradas
- **THEN** o teste de arquitetura falha identificando o arquivo e a linha da violação.

#### Scenario: Bloqueio de regressão ao transporte legado `estado_clima_picos` no aplicativo
- **WHEN** qualquer arquivo em `frontend/lib/` fora de `frontend/lib/aresta_api/` referencia `estado_clima_picos`, `rotaConsultarEstadoClimaPicos` ou `LinhaEstadoClimaPicos`
- **THEN** o teste arquitetural de campos e contratos climáticos depreciados falha indicando o arquivo e a linha.
