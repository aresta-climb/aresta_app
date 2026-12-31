# Modelos de Dados (`lib/data/`)

Este diretório contém os modelos de domínio que não vêm dos arquivos Protobuf gerados em `lib/aresta_api/`. Não possui dependências de `services/`, `view/`, `widgets/` ou `pages/`.

---

## Estrutura

```text
lib/data/
└── modelos/
    ├── cadena.dart                  - Registro individual de ascensão ou tentativa
    ├── estatisticas_caderneta.dart  - Agregado de métricas e pirâmides de grau da caderneta
    ├── interacao_via.dart           - Modelos de alertas de segurança, consenso de grau e comentários
    ├── item_fila_interacao.dart     - Item da tabela `public.interacoes_comunidade` (`pico_id` obrigatório, sem `status`)
    ├── consolidador_interacoes_fila.dart - Redutores puros de consolidação de votos, comentários e episódios de alerta
    ├── mutacao_fila_interacao.dart  - Mutação pendente/otimista de edição ou exclusão (`PATCH`/`DELETE`) vinculada a `pico_id`
    ├── metadados_feedback.dart          - Metadados de dispositivo, navegação e hashes para feedback
    ├── modelos_clima_pico.dart          - Chuva 24 h e histórico diário medido (CEMADEN), cotas altimétricas DEM 30m, estado de umidade observado (`Possivelmente úmido`, `Seco`, `Sem medição`) e snapshot consolidado
    ├── modelos_estatisticas_clima.dart  - Catálogo das 6 fontes observadas da camada de clima e fogo (3 meteorológicas/satélite + 3 missões NASA, sem modelos de previsão)
    ├── modelos_fenomenos_clima.dart     - Isoietas de tempestades (4 níveis) com deslocamento medido pelo radar, rastros passados e perímetros orbitais de incêndios florestais (4 níveis)
    ├── modelos_rede_viaria_aresta.dart  - Polígonos geográficos, localidades IBGE, rodovias hierárquicas OSM (3 níveis), snapshot viário offline e modelo imutável da rede viária Aresta
    ├── modelos_relevo_topografico.dart  - Grade offline DEM com interpolação bicúbica Catmull-Rom (C¹), fusão com malhas locais 30m do Supabase e isolinhas diádicas aditivas do mundo (400/200/100/50m)
    ├── perfil_escalador.dart        - Dados do perfil, identificador público e tokens de sessão
    ├── tipo_ascensao.dart           - Enum de estilos (À Vista, Flash, Trabalhado, Tentativa)
    └── tipo_escalada.dart           - Enum de modalidades (Guiado, Top Rope, Boulder, Solo)
```

---

## Modelos

### `Cadena` (`modelos/cadena.dart`)
Registro de ascensão ou tentativa em uma via ou boulder:
- Chave primária UUID v4 (`id`) e referência à via por `escaladaUid` (NanoID 14c).
- Campos: `tipoAscensao`, `tipoEscalada`, `tentativas` ($\ge 1$), `dataAscensao`, `grauSugerido` (opcional) e `notasPrivadas` (até 200 caracteres).
- Métodos de serialização `toMap`/`fromMap` e `toJson`/`fromJson`.

### `PerfilEscalador` (`modelos/perfil_escalador.dart`)
Dados de identificação e sessão do usuário:
- `autorIdPublico`: NanoID de 14 caracteres atribuído exclusivamente a contas autenticadas (`''` enquanto deslogado).
- `autorNomePublico`: Nome exibido nas interações públicas, sincronizado com `public.perfis`.
- `userId`: UUID da conta no Supabase Auth (`auth.users`), quando autenticado.
- `fotoUrl`: URL no bucket `avatars` ou Data URI WebP em base64 (`data:image/webp;base64,...`).
- `accessToken` e `refreshToken`: Credenciais da sessão Supabase Auth.
- `estaAutenticado`: Retorna `true` quando `userId` não está vazio. `copyWith(limparUserId: true)` limpa `userId`, `autorIdPublico`, `accessToken`, `refreshToken`, `perfilRemotoConfirmado` e `exclusaoAgendadaEm`.

### `TipoAscensao` e `TipoEscalada` (`modelos/tipo_ascensao.dart`, `modelos/tipo_escalada.dart`)
- `TipoAscensao`: Indica se houve cadena (`isCadena`) e define a ordem de prioridade (`prioridadeVisual`: À Vista > Flash > Trabalhado > Tentativa).
- `TipoEscalada`: Rótulos em português e conversão para códigos persistidos.

### Comunidade e Segurança (`modelos/interacao_via.dart`, `modelos/item_fila_interacao.dart` e `modelos/mutacao_fila_interacao.dart`)
- `CategoriaAlertaSeguranca`: Enum alinhado à constraint de categoria de alerta do Supabase:
  - `fauna` (`FAUNA`, `🐝`, `"Fauna"`)
  - `rochaAgarraInstavel` (`ROCHA_AGARRA_INSTAVEL`, `🪨`, `"Rocha ou Agarra Instável"`)
  - `protecaoPrecaria` (`PROTECAO_PRECARIA`, `🔩`, `"Proteção Precária"`)
  - `exposicaoE4Mais` (`EXPOSICAO_E4_MAIS`, `⚠️`, `"Exposição E4+"`)
- `AlertaSegurancaVia`: Alerta identificado por NanoID 14c (`uid`), associado a `escaladaUid` e opcionalmente ao `picoId` (`id_slug`), com detalhe opcional de até 100 caracteres, contagem `confirmacoesAtivas` e conjunto `confirmadoresUids` (máximo de 1 confirmação positiva por `autorIdPublico`).
- `AlertaContribuidoCaderneta` e `PapelContribuicaoAlerta`: Representam alertas criados (`CRIADO POR VOCÊ`) ou confirmados (`CONFIRMADO (+1)`) pelo usuário para listagem na `CadernetaPage`.
- `ConsensoGrauVia`: Agregado de votos de grau (`grauSugerido`, `totalVotos`, `distribuicaoDeltas` de `-2` a `+2` e `resumoTendencia`).
- `ComentarioComunidadeVia`: Comentário público de até 280 caracteres com `autorIdPublico`, `autorNomePublico` e `estiloAscensao` opcional.
- `DadosComunidadeVia`: Agrupa `consensoGrau`, `alertasAtivos` e `comentarios` de uma via.
- `ItemFilaInteracao`: Representa eventos de `public.interacoes_comunidade` (`VOTO_GRAU`, `COMENTARIO`, `ALERTA_SEGURANCA`, `CONFIRMACAO_ALERTA`) com `picoId` obrigatório validado Fail-Fast (`^[A-Za-z0-9_-]{1,128}$`), sem coluna `status`, usando `LinhaInteracaoComunidadePostgrest`, e expõe `consolidarItensFilaEmDadosComunidade` e `consolidarAlertasContribuidosPeloAutor`.
- `MutacaoFilaInteracao`: Representa edições e exclusões (`editarComentario`, `excluirComentario`, `editarAlerta`, `excluirAlerta`) com `picoId` obrigatório, aplicadas no *outbox* e no *overlay* otimista até o próximo snapshot em borda.

### `FeedbackMetadata` (`modelos/metadados_feedback.dart`)
Dados anexados a envios de feedback in-app:
- Modelo do aparelho, sistema operacional, dimensões de tela, conectividade e tema.
- `feedbackId`, `appInstanceId`, versão do app e caminho atual da árvore de navegação (`navigationTree`).
- Hashes SHA-256 e status (`INTEGRO`, `DIVERGENTE`, `NAO_BAIXADO`) de `indice.binarypb`, do croqui aberto e da miniatura.
