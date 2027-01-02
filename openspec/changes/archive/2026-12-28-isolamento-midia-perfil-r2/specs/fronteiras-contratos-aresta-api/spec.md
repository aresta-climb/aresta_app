## MODIFIED Requirements

### Requirement: Registro Canônico Segregado dos Contratos HTTP, PostgREST e Autenticação
Toda superfície de comunicação HTTP, PostgREST, Storage/R2 e autenticação do ecossistema DEVE (MUST) estar formalizada em especificações OpenAPI 3.1 modulares segregadas por consumidor em `aresta_api/openapi/` (`clima`, `perfil`, `midia_perfil`, `caderneta` e `interacoes_comunidade`) e módulos utilitários puros compartilhados (`identidade_perfil` e catálogo de clubes/associações), compilados antes do consumo pelos sistemas clientes e de borda.

#### Scenario: Segregação de contratos por domínio de consumo entre aplicativo e editor
- **WHEN** os contratos OpenAPI do `aresta_api` são compilados
- **THEN** os módulos de autenticação/perfil público (`perfil`) e de upload/endereçamento de mídia de perfil no R2 (`midia_perfil`) ficam disponíveis para os aplicativos móveis, o editor desktop e o backend sem acoplar schemas exclusivos da caderneta esportiva privada ao ambiente Python do editor

#### Scenario: Endereçamento e validação estrita de caminhos de mídia de perfil
- **WHEN** um cliente ou Worker constrói ou valida chaves e URLs de avatares de usuário usando `identidade_perfil`
- **THEN** o módulo aceita exclusivamente identificadores NanoID Base62 de 14 caracteres e nomes de arquivo `.webp` sem travessia de diretório, emitindo URLs canônicas em `https://perfil.arestaclimb.com/{autor_id_publico}/avatar.webp?v={sha256}`

### Requirement: Fiscalização Estática Automatizada contra Endpoints e Schemas Fora de Contrato
Os repositórios clientes DEVEM (MUST) executar testes arquiteturais automatizados que falhem caso arquivos `.proto` sejam criados fora de `aresta_api/proto/`, caso literais de hosts ou rotas próprias do ecossistema (incluindo `dinamico.arestaclimb.com`, `perfil.arestaclimb.com`, `serving.arestaclimb.com/perfil/`, `/v1/indice.binarypb` e `/v1/picos/`) apareçam fora de `aresta_api`, ou caso código cliente referencie `estado_clima_picos`.

#### Scenario: Detecção de URL ou rota própria do ecossistema hardcoded no código-fonte cliente
- **WHEN** um módulo de produção no aplicativo ou no editor declara manualmente uma string literal contendo host `*.supabase.co`, `catalogo.arestaclimb.com`, `previa.arestaclimb.com`, `feedback.arestaclimb.com`, `perfil.arestaclimb.com`, `serving.arestaclimb.com/perfil/`, `dinamico.arestaclimb.com` ou prefixos `/rest/v1/`, `/functions/v1/`, `/auth/v1/`, `/storage/v1/`, `/api/v1/perfil/`, `/v1/indice.binarypb` ou `/v1/picos/` em vez de importar as constantes geradas
- **THEN** o teste de arquitetura falha identificando o arquivo e a linha da violação.

#### Scenario: Bloqueio de regressão ao transporte legado `estado_clima_picos` no aplicativo
- **WHEN** qualquer arquivo em `frontend/lib/` fora de `frontend/lib/aresta_api/` referencia `estado_clima_picos`, `rotaConsultarEstadoClimaPicos` ou `LinhaEstadoClimaPicos`
- **THEN** o teste arquitetural de campos e contratos climáticos depreciados falha indicando o arquivo e a linha.
