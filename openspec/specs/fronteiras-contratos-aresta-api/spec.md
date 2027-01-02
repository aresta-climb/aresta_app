# fronteiras-contratos-aresta-api Specification

## Purpose

Garante que toda infraestrutura de servidor e banco remoto viva exclusivamente em `aresta_backend` e que toda comunicação entre processos e schemas compartilhados (`.proto`, `.sql` de borda/catálogo e `.yaml` OpenAPI 3.1) sejam definidos e consumidos a partir dos artefatos gerados por `aresta_api`, com fiscalização automatizada em integração contínua.

## Requirements

### Requirement: Confinamento Exclusivo de Infraestrutura Serverless e Migrations em Backend
Toda infraestrutura de execução remota — incluindo diretórios `supabase/` e `cloudflare/`, Edge Functions, Cloudflare Workers, migrations PostgreSQL/RLS/RPCs e regras de replicação remota — DEVE (MUST) residir exclusivamente no repositório `aresta_backend`, sendo proibida a existência desses artefatos em repositórios clientes.

#### Scenario: Migração e deploy automatizado de função periódica de clima no backend
- **WHEN** alterações na branch principal do `aresta_backend` são integradas
- **THEN** a suíte de validação executa os testes comportamentais e de conformidade SPDX de todas as Edge Functions (incluindo sincronização de clima, altimetria e malha viária) e aplica migrations idempotentes sem interromper agendamentos ativos.

#### Scenario: Tentativa de introduzir diretório de infraestrutura remota no aplicativo cliente
- **WHEN** um arquivo ou diretório `supabase/`, `cloudflare/` ou script DDL PostgreSQL remoto é adicionado ao repositório do aplicativo cliente
- **THEN** a suíte automatizada de testes arquiteturais falha apontando o caminho indevido fora do `aresta_backend`.

### Requirement: Compilação Multi-Linguagem de Mapas Tipados, Listas Aninhadas e Campos Opcionais OpenAPI
O compilador de especificações OpenAPI 3.1 do `aresta_api` DEVE (MUST) gerar artefatos determinísticos em Python, Dart e TypeScript suportando dicionários tipados (`additionalProperties`), matrizes multidimensionais aninhadas e omissão de propriedades opcionais ausentes na serialização JSON para preservar valores padrão do banco remoto.

#### Scenario: Compilação de contrato contendo dicionário indexado por pico e coordenadas aninhadas
- **WHEN** o compilador processa um schema OpenAPI 3.1 contendo `additionalProperties` referenciando um objeto ou lista e propriedades `array` de `array` numérico
- **THEN** emite tipos estáticos precisos nas três linguagens sem degradar os valores para tipos genéricos não estruturados.

#### Scenario: Serialização de payload de inserção com colunas opcionais omitidas
- **WHEN** um objeto gerado de transporte é serializado para JSON com propriedades não obrigatórias nulas
- **THEN** o mapa JSON resultante omite as chaves opcionais ausentes, permitindo que o banco remoto aplique suas cláusulas `DEFAULT` sem erro de restrição `NOT NULL`.

### Requirement: Registro Canônico Segregado dos Contratos HTTP, PostgREST e Autenticação
Toda superfície de comunicação HTTP, PostgREST, Storage/R2 e autenticação do ecossistema DEVE (MUST) estar formalizada em especificações OpenAPI 3.1 modulares segregadas por consumidor em `aresta_api/openapi/` (`clima`, `perfil`, `midia_perfil`, `caderneta` e `interacoes_comunidade`) e módulos utilitários puros compartilhados (`identidade_perfil` e catálogo de clubes/associações), compilados antes do consumo pelos sistemas clientes e de borda.

#### Scenario: Segregação de contratos por domínio de consumo entre aplicativo e editor
- **WHEN** os contratos OpenAPI do `aresta_api` são compilados
- **THEN** os módulos de autenticação/perfil público (`perfil`) e de upload/endereçamento de mídia de perfil no R2 (`midia_perfil`) ficam disponíveis para os aplicativos móveis, o editor desktop e o backend sem acoplar schemas exclusivos da caderneta esportiva privada ao ambiente Python do editor

#### Scenario: Endereçamento e validação estrita de caminhos de mídia de perfil
- **WHEN** um cliente ou Worker constrói ou valida chaves e URLs de avatares de usuário usando `identidade_perfil`
- **THEN** o módulo aceita exclusivamente identificadores NanoID Base62 de 14 caracteres e nomes de arquivo `.webp` sem travessia de diretório, emitindo URLs canônicas em `https://perfil.arestaclimb.com/{autor_id_publico}/avatar.webp?v={sha256}`

### Requirement: Consumo Obrigatório de Artefatos Gerados na Camada de Transporte
Os clientes de rede do aplicativo móvel, do editor desktop e das funções de backend DEVEM (MUST) consumir diretamente as constantes de servidor, rotas e estruturas de transporte geradas por `aresta_api`, convertendo-as na fronteira para modelos ricos de domínio quando aplicável e eliminando decodificadores binários ou DTOs JSON escritos manualmente.

#### Scenario: Leitura e escrita em fronteira de rede com modelos de domínio ricos no cliente
- **WHEN** um cliente HTTP do aplicativo envia ou recebe dados de clima, perfil, caderneta, feedback ou fila de interações
- **THEN** a serialização e a desserialização JSON utilizam as estruturas geradas pelo `aresta_api`, convertendo os dados para os modelos imutáveis de domínio com suas validações físicas e temporais preservadas.

#### Scenario: Decodificação binária de índice Protobuf em função serverless
- **WHEN** a função serverless de clima lê o arquivo binário `indice.binarypb` da CDN oficial
- **THEN** decodifica as mensagens utilizando exclusivamente o leitor TypeScript gerado a partir de `aresta_api/proto/`, sem manter parser binário manual próprio.

### Requirement: Fiscalização Estática Automatizada contra Endpoints e Schemas Fora de Contrato
Os repositórios clientes DEVEM (MUST) executar testes arquiteturais automatizados que falhem caso arquivos `.proto` sejam criados fora de `aresta_api/proto/`, caso literais de hosts ou rotas próprias do ecossistema (incluindo `dinamico.arestaclimb.com`, `perfil.arestaclimb.com`, `serving.arestaclimb.com/perfil/`, `/v1/indice.binarypb` e `/v1/picos/`) apareçam fora de `aresta_api`, ou caso código cliente referencie `estado_clima_picos`.

#### Scenario: Detecção de URL ou rota própria do ecossistema hardcoded no código-fonte cliente
- **WHEN** um módulo de produção no aplicativo ou no editor declara manualmente uma string literal contendo host `*.supabase.co`, `catalogo.arestaclimb.com`, `previa.arestaclimb.com`, `feedback.arestaclimb.com`, `perfil.arestaclimb.com`, `serving.arestaclimb.com/perfil/`, `dinamico.arestaclimb.com` ou prefixos `/rest/v1/`, `/functions/v1/`, `/auth/v1/`, `/storage/v1/`, `/api/v1/perfil/`, `/v1/indice.binarypb` ou `/v1/picos/` em vez de importar as constantes geradas
- **THEN** o teste de arquitetura falha identificando o arquivo e a linha da violação.

#### Scenario: Bloqueio de regressão ao transporte legado `estado_clima_picos` no aplicativo
- **WHEN** qualquer arquivo em `frontend/lib/` fora de `frontend/lib/aresta_api/` referencia `estado_clima_picos`, `rotaConsultarEstadoClimaPicos` ou `LinhaEstadoClimaPicos`
- **THEN** o teste arquitetural de campos e contratos climáticos depreciados falha indicando o arquivo e a linha.
