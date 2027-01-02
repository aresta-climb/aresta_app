# Serviços (`lib/services/`)

Este diretório concentra os repositórios, clientes de rede, persistência local e integrações nativas do aplicativo.

---

## Estrutura

| Arquivo / Pasta | Responsabilidade |
|---|---|
| `repositorio_dataset.dart` e `dataset/` | Estado dos croquis baixados e online, armazenamento em disco, prioridade de acesso, resolução hierárquica unificada (`ResolvedorHierarquicoCroqui`) e normalização Protobuf v5 |
| `editor_croqui.dart` e `editor_croqui/` | Alternância entre modo oficial e modo experimental (Editor Desktop via WebSocket), validação de código de sessão e sondagem LAN RFC-1918 (`ValidadorCodigoELanEditor`) |
| `http/` | `ClienteHttpAresta`, primitivas compartilhadas por composição (`BuscadorIndiceEtag` e `ArmazemArtefatoSha256`), `SyncService` e seus colaboradores coesos (`SincronizadorCatalogoSqlite`, `ExecutorIsolateDownloadCroqui` e `ReconciliadorMidiasSegundoPlanoSync`, com coalescência atômica por `picoId`, monitoramento `onError`/`onExit` do `Isolate` de download e gancho *best-effort* de artefatos dinâmicos), `SyncDinamicoService`, `GerenciadorArtefatosDinamicosPico`, `GerenciadorShardsConsenso` e contrato `LeitorComunidadeDinamica` (índice dinâmico, shards compartilhados de consenso ONNX em `<docs>/dinamico/shards/sXX.binarypb` e artefatos `COMUNIDADE` em `<docs>/dinamico/picos/` e `<temp>/temp_cache/dinamico/`, com deduplicação de shards, limpeza atômica de `comunidade.binarypb` quando omitido no índice, cooldown diferenciado pós-falha de `30 s` para conectividade e `5 min` para erros definitivos do servidor, e `fingerprint` determinístico no Sentry), `SyncIsolate`, `SyncNetwork`, `SyncStorage`, `ServicoCroquiOnline` e `ServicoDownloadSegundoPlano`, confinados por `ValidadorCaminhoConfinado` |
| `catalogo/` | Banco SQLite local (`catalogo.db` / `RepositorioCatalogo` e `ConsultasRelacionaisCatalogo`) com validação estrutural em background (`"SQLite format 3\x00"` + `PRAGMA quick_check` sobre `.tmp`), sincronização incremental, busca textual, resolução em lote fatiada por UIDs (`obterItensPorUids`, lotes `<= 500`) e agregação offline de perfis de grau por croqui (`PerfilGrauPico`) |
| `clima/` | Condição hídrica observada em janela conservadora de 4 dias (`CalculadoraUmidadePico.avaliarUmidadeObservada`, combinando histórico diário medido por pluviômetros CEMADEN, acumulado de 24 h e célula de radar sobre o pico, com estado explícito `Sem medição` quando ausente), projeção pura de 14 dias de chuva medida (`ProjetorHistoricoChuvaPico`), carregamento cacheado dos ativos vetoriais do globo (`CarregadorAtivosGlobo`), malha regional SRTM offline de alta resolução + fusão com grades locais `30m` dos picos sincronizadas via Supabase (`ServicoElevacaoOffline`, com sincronização em lote silenciosa fora do `build` e zero chamadas HTTP do celular a provedores externos de relevo), contornos reais de tempestade ao vivo com deslocamento medido entre quadros do radar (`BolhaChuvaRegional`), zonas ativas de incêndio florestal detectadas por satélite (`NASA FIRMS VIIRS 375m` / `INPE BDQueimadas NASA MODIS-VIIRS`, `BolhaIncendioRegional`), leitura reativa do índice dinâmico Protobuf em borda no Cloudflare R2 (`dinamico.arestaclimb.com/v1/indice.binarypb`, PEA-0017, PEA-0037 e PMA-0068) coordenada pelo `SyncDinamicoService` com validação Fail-Fast de `IndiceDinamico`, `ShardConsensoClima` / `ConsensoClimaPico` (em `DecodificadorConsensoClimatico`, incluindo faixas físicas, datas civis reais, monotonicidade temporal e diagnóstico contextual `[shard=..., pico=..., campo=..., valor=...]` em `FormatException`) e `ComunidadePico` em `Isolate.run` (`DecodificadorIndiceDinamico`, sem duplicar o clima em JSON no disco), altimetria externa (`snapshots_altimetria_picos`) e histórico diário (`historico_chuva_picos`, TTL `6 h`) no Supabase coordenados por `ServicoClimaAltimetria` (com curto-circuito antes do Supabase quando o R2 falhar por ausência de conectividade, cooldown diferenciado pós-falha de `30 s`/`5 min`, `fingerprint` determinístico no Sentry e independência em erros HTTP do servidor R2 como `HTTP 500`), localização GPS (`LocalizadorGpsUsuario`) e cache local atômico (`ArmazenamentoClimaLocal`) |
| `autenticacao/` | Autenticação sem senha (`ServicoAutenticacaoLocal`), cofre criptografado por hardware (`ArmazenamentoSeguroSessao`), contrato/exceções (`contrato_servico_autenticacao.dart`), coordenador de carência de 7 dias/logout/idioma (`CoordenadorExclusaoConta`), listener de idioma (`SincronizadorIdiomaPerfil`), canal nativo (`AutenticadorNativoCanal`), cliente GoTrue (`ClienteSupabaseAutenticacao`), perfil/R2 (`SincronizadorPerfilSupabase`) e tradução de erros (`tradutor_erros_autenticacao.dart`) |
| `midia/` | Resolução de imagens em 4 camadas com verificação SHA-256 (`ProvedorImagemAresta`, `ImagemArquivoAresta`) e seleção nativa de foto de perfil (`SeletorFotoPerfilNativo`, correção EXIF, corte `512x512` e compressão WebP) |
| `caderneta/` | Persistência local de ascensões (`RepositorioCadernetaLocal`), sincronização com `public.cadenas` (`ClienteCadenasSupabase`), estatísticas e hidratação de vias e `picoId` (`CatalogoViasCaderneta`) |
| `comunidade/` | Leitura pública 100% em borda via `LeitorComunidadeDinamica` (`comunidade.binarypb`, ODbL 1.0) e escrita/consulta autenticada de votos de grau, comentários e alertas de segurança em `public.interacoes_comunidade` (`ClienteInteracoesComunidadeSupabase`, `RepositorioInteracoesViaMemoria`, `EstadoLocalInteracoes`, `SincronizadorLeituraInteracoes`, `ProjetorComunidadeBorda`, `DespachanteFilaInteracoes`, `ArmazenamentoFilaInteracoes`) |
| `compartilhamento/` | Formatação e compartilhamento de links curtos `aresta.cc` (`ServicoCompartilhamento`) e montagem de dados de cartão visual (`ConstrutorCartaoCompartilhamento`) |
| `time/` | Leitura validada do histórico embarcado de contribuições e créditos de croquis (`RepositorioContribuicoesTime`) |
| `notificacoes/` | Notificações nativas de progresso e conclusão de download (`GerenciadorNotificacaoDownload`) |
| `feedback/` | Coleta de diagnóstico, auditoria SHA-256 e fila local de envio para a Edge Function `app-feedback` |
| `avaliacao_loja/` | Fundação da avaliação não invasiva nas lojas (`PMA-0056`): `ArmazenamentoAvaliacaoLoja` (datas locais resistentes a `moveTaskToBack`), `FormatadorTrilhaBreadcrumbs` (`<= 100` chars), `ResolvedorUrlLoja` (URLs canônicas Android/iOS e fallback HTTPS), `CanalAvaliacaoLoja` (`MethodChannel` Play Review KTX / StoreKit) e `OrquestradorAvaliacaoLoja` |
| `firebase/` | Isolamento de Firebase e Sentry (`AppLogger` com `supervisionar` para `Future`s em segundo plano, `TelemetryService`, `ConstrutorParametrosTelemetria`, `ServicoPerformance`, `RemoteConfigService`, `ValidadorApp`) |
| `smoke_ci/` | Utilitários de validação pós-build em emuladores de CI (`ExecutorJornadaSmoke` e `VerificadorInvariantesServidorSmoke`, não importados por `lib/main.dart`) |
| `gerenciador_filtros_croqui.dart` | Estado compartilhado de filtros e ordenação durante a navegação em um croqui |
| `inicializacao_app.dart` | Configuração de memória, modo edge-to-edge, bootstrap de serviços locais (com bloqueio de I/O remoto e retenção de prévia até o aceite vigente dos Termos de Uso), resolução de metadados de commit (`git_sha` / `git_commit_data`) e configuração do Sentry, listeners de Live Reload e migração de termos |

---

## Autenticação Sem Senha e Sincronização de Perfil (`autenticacao/` e `midia/`)

1. **`ServicoAutenticacaoLocal`, `ArmazenamentoSeguroSessao` e `CoordenadorExclusaoConta`**:
   - Confina `access_token` e `refresh_token` exclusivamente no cofre criptografado por hardware (`flutter_secure_storage` — Android Keystore AES-GCM / iOS Keychain `first_unlock_this_device`), omitindo ambos de `SharedPreferences`.
   - Valida formato de e-mail e código OTP numérico de 6 a 8 dígitos.
   - Deduplica renovações concorrentes de `refresh_token` em um único `_renovacaoEmAndamento` compartilhado (sem disparar sincronização recursiva da caderneta) e mantém `perfilRemotoConfirmado: false` caso o upsert remoto em `public.perfis` falhe.
   - Executa `solicitarCodigoOtpEmail`, `verificarCodigoOtpEmail`, `entrarComGoogle`, `entrarComApple`, `atualizarPerfilRemoto`, `encerrarSessao` (`POST /auth/v1/logout?scope=local` + expurgo seletivo da fila comunitária e overlay do autor), `agendarExclusaoConta` (carência de 7 dias + `logout?scope=global`, preservando croquis offline), `cancelarExclusaoConta` e `sincronizarIdiomaPreferido`.
   - Mantém o `autorIdPublico` (NanoID 14c) ao encerrar sessão e limpa apenas dados locais da conta ao agendar exclusão.
2. **`ClienteSupabaseAutenticacao`**:
   - Envia e verifica códigos OTP (`/auth/v1/otp` com `data.idioma_preferido` validado em modo Fail-Fast via `DadosOtpEmailAuth` de `aresta_api` e `/auth/v1/verify`), revoga sessões (`/auth/v1/logout?scope=local|global`), aciona RPCs `agendar_exclusao_minha_conta` e `cancelar_exclusao_minha_conta`, e autentica sessões OIDC sociais exclusivamente via `grant_type=id_token` com geração e verificação criptográfica de `nonce` SHA-256.
   - No Android, usa `CredentialManager` (`GetGoogleIdOption.setNonce`) sem fallback de navegador externo (tratando `NoCredentialException` como aviso amigável sem poluir o Sentry); no iOS, usa `ASWebAuthenticationSession` direto em `accounts.google.com` + `oauth2.googleapis.com/token` (Google) e `ASAuthorizationAppleIDProvider` (Apple).
   - Suporta chaves públicas Supabase nos formatos JWT (`eyJ...`) e opaco (`sb_publishable_...`), omitindo `Authorization: Bearer` quando a chave não é um JWT de sessão.
3. **`SincronizadorPerfilSupabase` e `SincronizadorIdiomaPerfil`**:
   - Lê e grava `public.perfis` (`/rest/v1/perfis?on_conflict=user_id`, incluindo `exclusao_agendada_em` UTC e `idioma_preferido`), envia avatares WebP para o Cloudflare R2 e atualiza metadados em `/auth/v1/user`.
   - `SincronizadorIdiomaPerfil` observa `ControladorIdiomaApp` fora da árvore de widgets com debounce de 300ms (*last-write-wins*).

---

## Interações Comunitárias e Alertas (`comunidade/`)

- **`RepositorioInteracoesViaMemoria` e `SincronizadorLeituraInteracoes`**: Leem 100% da comunidade pública via `LeitorComunidadeDinamica.obterComunidadePico(picoId)` (`dinamico.arestaclimb.com/v1/picos/{pico_id}/comunidade.binarypb`, ODbL 1.0), exigindo `picoId` (`id_slug`) em todas as operações e aplicando precedência estrutural imune a *clock skew* (`outbox > overlayOtimista > base ComunidadePico`). Re-projetam automaticamente as vias consultadas quando o índice dinâmico é atualizado e limpam dados antigos quando um pico zera no índice carregado.
- **Coalescência Offline, Mutex, Overlay Otimista e Isolamento Multiusuário (`DespachanteFilaInteracoes` e `ArmazenamentoFilaInteracoes`)**: Inicialização atômica em disco (`_carregamentoInicial`), drenagem serializada sob exclusão mútua, conversão de edições/exclusões concorrentes sobre `POST` em voo em `PATCH`/`DELETE` subsequentes, remoção pontual por `id` e expurgo seletivo por `autorIdPublico` (fila, mutações e overlay otimista) em `encerrarSessao`/`agendarExclusaoConta` (sem jamais reatribuir rascunhos entre contas). Ações confirmadas com HTTP `2xx` em `public.interacoes_comunidade` são promovidas ao *overlay* otimista (`itensOtimistasConfirmados` / `mutacoesOtimistasConfirmadas`) e expurgadas por `picoId` assim que `ComunidadePico.geradoEm >= enviadoEm`. Todas as queries PostgREST usam `Uri.replace(queryParameters: ...)`.
- ***Meus Alertas* Autenticados (`ClienteInteracoesComunidadeSupabase`)**: `buscarInteracoesRelacionadasAoAutor` exige Bearer JWT (abortando sem rede em carência de exclusão) e hidrata metadados e `confirmadoresUids` de alertas criados por terceiros confirmados (`+1`) diretamente via `LeitorComunidadeDinamica`, sem nenhuma leitura pública no PostgREST.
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
