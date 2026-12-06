# Spec Delta

## ADDED Requirements

### Requirement: Geração de Contratos Protobuf em TypeScript no `aresta_api`
O pipeline `python build.py` no repositório `aresta_api` DEVE (MUST) compilar os schemas `proto/*.proto` (`edition = "2023"`) também para módulos TypeScript sem dependências externas em `proto/generated/ts/`, expondo interfaces tipadas e decodificadores binários determinísticos (`Uint8Array`) consumíveis diretamente pelos Cloudflare Workers em `aresta_backend`.

#### Scenario: Decodificação fiel de `Croqui` e `Indice` em TypeScript
- **WHEN** `python build.py` gera os artefatos em `proto/generated/ts/` e um Worker decodifica bytes `.binarypb` serializados pelo Protobuf oficial
- **THEN** os campos escalares, enums, `repeated`, `oneof` e submensagens aninhadas de `Croqui` e `Indice` são reconstruídos com fidelidade integral.

### Requirement: Diretiva `X-Robots-Tag` nos Workers Técnicos de API
Os Cloudflare Workers de infraestrutura técnica que não servem páginas web públicas (`alertas.arestaclimb.com`, `catalogo.arestaclimb.com`, `feedback.arestaclimb.com` e `previa.arestaclimb.com`) DEVEM (MUST) incluir o cabeçalho HTTP `X-Robots-Tag: noindex, nofollow` em suas respostas HTTP para impedir indexação acidental via logs de transparência de certificados TLS.

#### Scenario: Resposta de healthcheck em subdomínio técnico com `X-Robots-Tag`
- **WHEN** um motor de busca requisita `GET /` ou `GET /health` nos Workers `alertas`, `catalogo`, `feedback` ou `previa`
- **THEN** a resposta inclui o cabeçalho `X-Robots-Tag: noindex, nofollow`.
