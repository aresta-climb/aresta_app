# Serviços de Mídia (`lib/services/midia/`)

Camada de infraestrutura responsável pela resolução determinística, verificação criptográfica (`SHA-256`) e cache em disco das imagens de croquis, mapas e miniaturas do ecossistema Aresta.

## Módulos

- `provedor_imagem_aresta.dart`: Orquestra a resolução de imagens em 3 camadas (`downloads/` offline permanente -> `temp_cache/` volátil -> streaming remoto HTTP Keep-Alive com gravação atômica, validação `SHA-256` em `Isolate.run` e deduplicação de downloads concorrentes), além de pré-carregamento em disco sem decodificar texturas em GPU.
- `imagem_arquivo_aresta.dart`: Implementação especializada de `ImageProvider` local cuja chave de cache incorpora o hash `SHA-256` do arquivo para invalidação cirúrgica no `ImageCache` do Flutter durante sincronizações ou sessões de *Live Reload*.
