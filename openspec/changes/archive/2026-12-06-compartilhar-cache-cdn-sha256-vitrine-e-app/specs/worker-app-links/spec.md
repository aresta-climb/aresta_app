# Spec Delta

## ADDED Requirements

### Requirement: Proxy de Miniatura OpenGraph Versionado por Checksum SHA-256
O Worker DEVE (MUST) buscar as miniaturas de `GET /og/<id_slug>.webp` na CDN (`serving.arestaclimb.com/v4/thumbnails/<id_slug>.webp?v=<checksum_sha256_thumbnail>`) com cache imutável de 1 ano compartilhado com o `aresta_app`, além de anexar `?v=<hash_curto>` em `og:image` nas páginas SSR quando o checksum constar em `v4/indice.binarypb`.

#### Scenario: Compartilhamento no WhatsApp após troca da foto de capa de um croqui
- **WHEN** a capa de um croqui é atualizada no `aresta_db` gerando novo `checksum_sha256_thumbnail` em `indice.binarypb` e a `Cache-Tag: croqui-<id_slug>` é purgada
- **THEN** a página SSR da entidade passa a emitir `og:image` com `?v=<novo_hash_curto>` e a rota `/og/<id_slug>.webp` busca `thumbnails/<id_slug>.webp?v=<checksum_sha256_thumbnail>` na CDN, entregando a nova miniatura sem aguardar expiração de TTL antigo.
