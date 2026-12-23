# Serviços (`lib/services/`)

Este diretório concentra os repositórios, clientes de rede, persistência local e integrações nativas do aplicativo.

---

## Estrutura

| Arquivo / Pasta | Responsabilidade |
|---|---|
| `repositorio_dataset.dart` e `dataset/` | Estado dos croquis baixados e online, armazenamento em disco, prioridade de acesso e normalização Protobuf v5 |
| `editor_croqui.dart` e `editor_croqui/` | Alternância entre modo oficial e modo experimental (Editor Desktop via WebSocket) |
| `http/` | `ClienteHttpAresta`, primitivas compartilhadas por composição (`BuscadorIndiceEtag` e `ArmazemArtefatoSha256`), `SyncService` (com coalescência atômica por `picoId`, monitoramento `onError`/`onExit` do `Isolate` de download e gancho *best-effort* de artefatos dinâmicos), `SyncDinamicoService` (índice dinâmico e artefatos tipados em `<docs>/dinamico/` e `<temp>/temp_cache/dinamico/`), `SyncIsolate`, `SyncNetwork`, `SyncStorage`, `ServicoCroquiOnline` e `ServicoDownloadSegundoPlano`, confinados por `ValidadorCaminhoConfinado` |
| `catalogo/` | Banco SQLite local (`catalogo.db` / `RepositorioCatalogo`) com validação estrutural em background (`"SQLite format 3\x00"` + `PRAGMA quick_check` sobre `.tmp`), sincronização incremental, busca textual, resolução em lote fatiada por UIDs (`obterItensPorUids`, lotes `<= 500`) e agregação offline de perfis de grau por croqui (`PerfilGrauPico`) |
| `clima/` | Condição hídrica observada em janela conservadora de 4 dias (`CalculadoraUmidadePico.avaliarUmidadeObservada`, combinando histórico diário medido por pluviômetros CEMADEN, acumulado de 24 h e célula de radar sobre o pico, com estado explícito `Sem medição` quando ausente), projeção pura de 14 dias de chuva medida (`ProjetorHistoricoChuvaPico`), malha regional SRTM offline de alta resolução + fusão com grades locais `30m` dos picos sincronizadas via Supabase (`ServicoElevacaoOffline`, com sincronização em lote silenciosa fora do `build` e zero chamadas HTTP do celular a provedores externos de relevo), contornos reais de tempestade ao vivo com deslocamento medido entre quadros do radar (`BolhaChuvaRegional`), zonas ativas de incêndio florestal detectadas por satélite (`NASA FIRMS VIIRS 375m` / `INPE BDQueimadas NASA MODIS-VIIRS`, `BolhaIncendioRegional`), leitura reativa do índice dinâmico Protobuf em borda no Cloudflare R2 (`dinamico.arestaclimb.com/v1/indice.binarypb`, PEA-0017) coordenada pelo `SyncDinamicoService` com validação direta de `IndiceDinamico` e `PrevisaoPicoDetalhada` em `Isolate.run` (`DecodificadorIndiceDinamico`, sem duplicar o clima em JSON no disco), altimetria externa (`snapshots_altimetria_picos`) e histórico diário (`historico_chuva_picos`, TTL `6 h`) no Supabase coordenados por `ServicoClimaAltimetria` (com curto-circuito antes do Supabase quando o R2 falhar por ausência de conectividade, mantendo independência em erros HTTP do servidor R2 como `HTTP 500`), localização GPS (`LocalizadorGpsUsuario`) e cache local atômico (`ArmazenamentoClimaLocal`) |
| `autenticacao/` | Autenticação sem senha (`ServicoAutenticacaoLocal`), canal nativo (`AutenticadorNativoCanal`), cliente GoTrue (`ClienteSupabaseAutenticacao`), perfil/Storage (`SincronizadorPerfilSupabase`) e tradução de erros (`tradutor_erros_autenticacao.dart`) |
| `midia/` | Seleção nativa de foto de perfil (`SeletorFotoPerfilNativo`), correção EXIF, corte `256x256` e compressão WebP |
| `caderneta/` | Persistência local de ascensões (`RepositorioCadernetaLocal`), sincronização com `public.cadenas` (`ClienteCadenasSupabase`), estatísticas e hidratação de vias |
| `comunidade/` | Sincronização de votos de grau, comentários e alertas de segurança com `public.fila_interacoes` (`ClienteFilaInteracoesSupabase`, `RepositorioInteracoesViaMemoria`, `ArmazenamentoFilaInteracoes`) |
| `compartilhamento/` | Formatação e compartilhamento de links curtos `aresta.cc` (`ServicoCompartilhamento`) |
| `time/` | Leitura validada do histórico embarcado de contribuições e créditos de croquis (`RepositorioContribuicoesTime`) |
| `notificacoes/` | Notificações nativas de progresso e conclusão de download (`GerenciadorNotificacaoDownload`) |
| `feedback/` | Coleta de diagnóstico, auditoria SHA-256 e fila local de envio para a Edge Function `app-feedback` |
| `firebase/` | Isolamento de Firebase e Sentry (`AppLogger` com `supervisionar` para `Future`s em segundo plano, `TelemetryService`, `ServicoPerformance`, `RemoteConfigService`, `ValidadorApp`) |
| `smoke_ci/` | Utilitários de validação pós-build em emuladores de CI (não importados por `lib/main.dart`) |
| `gerenciador_filtros_croqui.dart` | Estado compartilhado de filtros e ordenação durante a navegação em um croqui |
| `inicializacao_app.dart` | Configuração de memória, modo edge-to-edge, bootstrap de serviços locais (com bloqueio de I/O remoto e retenção de prévia até o aceite vigente dos Termos de Uso), listeners de Live Reload e migração de termos |

---

## Autenticação Sem Senha e Sincronização de Perfil (`autenticacao/` e `midia/`)

1. **`ServicoAutenticacaoLocal` e `ArmazenamentoSeguroSessao`**:
   - Confina `access_token` e `refresh_token` exclusivamente no cofre criptografado por hardware (`flutter_secure_storage` — Android Keystore AES-GCM / iOS Keychain `first_unlock_this_device`), omitindo ambos de `SharedPreferences`.
   - Valida formato de e-mail e código OTP numérico de 6 a 8 dígitos.
   - Deduplica renovações concorrentes de `refresh_token` em um único `_renovacaoEmAndamento` compartilhado (sem disparar sincronização recursiva da caderneta), revoga a sessão remota via `POST /auth/v1/logout?scope=local` (`rotaEncerrarSessaoAuth`) em `encerrarSessao` e mantém `perfilRemotoConfirmado: false` caso o upsert remoto em `public.perfis` falhe.
2. **`ClienteSupabaseAutenticacao`**:
   - Envia e verifica códigos OTP (`/auth/v1/otp` e `/auth/v1/verify`) e autentica sessões OIDC sociais exclusivamente via `grant_type=id_token` com geração e verificação criptográfica de `nonce` SHA-256.
   - No Android, usa `CredentialManager` (`GetGoogleIdOption.setNonce`) sem fallback de navegador externo (tratando `NoCredentialException` como aviso amigável sem poluir o Sentry); no iOS, usa `ASWebAuthenticationSession` direto em `accounts.google.com` + `oauth2.googleapis.com/token` (Google) e `ASAuthorizationAppleIDProvider` (Apple).
   - Suporta chaves públicas Supabase nos formatos JWT (`eyJ...`) e opaco (`sb_publishable_...`), omitindo `Authorization: Bearer` quando a chave não é um JWT de sessão.
3. **`SincronizadorPerfilSupabase`**:
   - Lê e grava `public.perfis` (`/rest/v1/perfis?on_conflict=user_id`), envia avatares WebP para `avatars/<userId>/avatar.webp` e atualiza metadados em `/auth/v1/user`.

---

## Interações Comunitárias e Alertas (`comunidade/`)

- **`RepositorioInteracoesViaMemoria`**: Mantém o cache em memória e em `SharedPreferences` dos dados comunitários por `escaladaUid` e dos alertas contribuídos pelo usuário (`obterMeusAlertasContribuidos`), suportando criação, edição e exclusão de comentários e alertas de segurança pelo próprio autor (`editarComentario`, `excluirComentario`, `editarAlerta`, `excluirAlerta`).
- **Coalescência Offline, Mutex e Isolamento Multiusuário (`DespachanteFilaInteracoes` e `ArmazenamentoFilaInteracoes`)**: Inicialização atômica em disco (`_carregamentoInicial`), drenagem serializada sob exclusão mútua, conversão de edições/exclusões concorrentes sobre `POST` em voo em `PATCH`/`DELETE` subsequentes, remoção pontual por `id` e expurgo por `autorIdPublico` em `encerrarSessao`/`excluirConta` (sem jamais reatribuir rascunhos entre contas). Todas as queries PostgREST usam `Uri.replace(queryParameters: ...)`.
- **Categorias de Alerta (`CategoriaAlertaSeguranca`)**: `FAUNA` (`🐝`), `ROCHA_AGARRA_INSTAVEL` (`🪨`), `PROTECAO_PRECARIA` (`🔩`) e `EXPOSICAO_E4_MAIS` (`⚠️`).
- **Deduplicação e Recuperação de Sessão**: Impede auto-confirmação pelo criador e múltiplos `+1` do mesmo `autorIdPublico` no mesmo alerta. Em escritas, edições e exclusões autenticadas, renova o JWT em respostas `HTTP 401` (`refreshToken`) e ressincroniza `public.perfis` antes de repetir em `HTTP 403`.

---

## Modo Experimental e Live Reload (`editor_croqui.dart`)

Permite testar croquis em edição a partir do Editor Desktop sem misturar arquivos com os dados de produção.

| Contexto | URL base | Índice | Catálogo SQLite | Downloads |
|---|---|---|---|---|
| **Oficial** | `https://aresta-climb.github.io/aresta_serving` | `<docs>/indice.binarypb` | `<docs>/catalogo.db` | `<docs>/downloads/` |
| **Experimental** | URL da sessão do Editor Desktop | `<docs>/editor/experimental/indice.binarypb` | `<docs>/editor/experimental/catalogo.db` | `<docs>/editor/experimental/downloads/` |

- **Ativação**: Desbloqueada tocando 7 vezes no ícone de status em Configurações, seguida da leitura do QR Code ou código de 8 caracteres da sessão. A URL experimental e `editor_config.yaml` são gravados antes de `isExperimentalMode` notificar ouvintes.
- **Descoberta Híbrida LAN Segura (`GET /{codigo}/meta`)**: Consome `rotaObterMetaSessaoPrevia` e `MetadadosSessaoPrevia` de `openapi/generated/dart/previa.dart`. O atalho direto `urlLocal` só é sondado em `/handshake` quando o IPv4 pertence estritamente às faixas privadas RFC-1918 (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`) em porta `1024..65535` e responde JSON `{"status": "conectado"}`; caso contrário, a sessão opera pelo relay `https://previa.arestaclimb.com/{codigo}`.
- **Limpeza na Inicialização e na Saída (`nukeExperimentalData`)**: Os dados experimentais não persistem entre reinicializações completas do app. Ao sair ou receber `HTTP 404` da sessão expirada, o serviço fecha o WebSocket e o `catalogo.db` experimental, apaga `editor/experimental/`, recarrega o índice oficial e notifica a UI (`ModalSessaoExperimentalEncerrada`).
- **Controle de Requisições**: Enquanto o WebSocket de Live Reload está conectado, o polling HTTP de ETag em `ServicoCroquiOnline` permanece desativado.

---

## Resolução de Croquis em `DatasetRepository.getCroqui`

1. **Memória RAM**: Consulta `GerenciadorSessaoOnline` e `activeDataset.value?.picosBaixados`.
2. **Downloads Locais**: Lê `<downloads>/<picoId>/compilado.binarypb` (renomeando `<picoId>.binarypb` antigo se encontrado).
3. **Cache Temporário**: Lê `/temp_cache/<picoId>/compilado.binarypb.<sha256>`.
4. **Rede**: Baixa o arquivo via `ServicoCroquiOnline` com `?v=<sha256>`, valida o SHA-256 em memória, grava via `.tmp` em `/temp_cache` e remove versões anteriores divergentes.
