# Testes Arquiteturais (`test/architecture/`)

Este diretório contém testes estáticos sobre o código-fonte de `lib/` e configurações nativas para verificar regras de isolamento e estrutura.

## Arquivos

### 1. `isolamento_logs_arquitetura_test.dart`
Proíbe chamadas a `print()` ou `debugPrint()` em `lib/` fora de `lib/services/firebase/app_logger.dart`. Todo registro deve passar por `AppLogger.instance`.

### 2. `firebase_isolation_test.dart`
Proíbe importações de pacotes `firebase_*` fora de `lib/services/firebase/`.

### 3. `path_drawing_isolation_test.dart`
Restringe a importação de `package:path_drawing/` exclusivamente a `lib/utils/construtor_caminho_trajeto.dart`.

### 4. `android_manifest_test.dart`
Verifica permissões, intent-filters e declarações exigidas em `AndroidManifest.xml`.

### 5. `isolamento_cliente_http_test.dart`
Garante que apenas `lib/services/http/cliente_http_aresta.dart` importe `package:http/...` ou instancie clientes HTTP em `lib/`, proibindo `ClienteHttpAresta.paraTestes` e chamadas `.close()` no código de produção.

### 6. `isolamento_smoke_ci_test.dart`
Verifica que `lib/main.dart` e o restante do código de produção não importem `lib/services/smoke_ci/`.

### 7. `isolamento_mvvm_modulos_test.dart`
Verifica nos módulos migrados:
- Ausência de importações de `services/` em páginas e widgets declarativos (`login`, `caderneta`, `hub_perfil_caderneta`, `via`, `widgets/autenticacao`, `widgets/caderneta`, `widgets/navegacao`, `widgets/perfil`, `widgets/via` e funções visuais associadas).
- Ausência de dependências de `services/`, `view/`, `widgets/` ou `pages/` em `lib/data/modelos/`.
- Espelhamento 1:1 de arquivos `_test.dart` e limite de até 650 linhas por arquivo.

### 8. `fronteiras_contratos_aresta_api_test.dart`
Garante o cumprimento do Princípio XIII:
- Proíbe diretórios `supabase/`, `cloudflare/` ou `docs/arquitetura/sql/` em `aresta_app` (restritos ao `aresta_backend`).
- Proíbe arquivos `.proto` fora do submódulo `lib/aresta_api/`.
- Proíbe hosts e rotas REST próprios do ecossistema (`*.supabase.co`, `catalogo.arestaclimb.com`, `previa.arestaclimb.com`, `feedback.arestaclimb.com`, `dinamico.arestaclimb.com`, `perfil.arestaclimb.com`, `serving.arestaclimb.com/perfil/`, `/rest/v1/`, `/functions/v1/`, `/auth/v1/`, `/storage/v1/`, `/api/v1/perfil/`, `/v1/indice.binarypb`, `/v1/picos/`) hardcoded fora de `lib/aresta_api/openapi/generated/dart/`.

### 9. `build_android_gradle_arquitetura_test.dart`
Garante que `android/build.gradle.kts` registre o caminho do diretório do plugin externo (`diretorioProjetoPlugin`) como propriedade de entrada não-incremental das tasks `KotlinCompile`, forçando reconstrução limpa do módulo Kotlin quando um plugin muda de versão no Pub Cache após `flutter pub upgrade` e evitando falhas de `Unresolved reference` por cache incremental corrompido.

### 10. `campos_clima_depreciados_test.dart`
Garante o corte limpo exigido pelas `PEA-0015` e `PEA-0017`: nenhum arquivo em `lib/` (fora dos bindings gerados em `lib/aresta_api/`) pode ler os campos depreciados de Etapa 1 (`chuva_por_pico`, `EventoChuvaJson` ou `vento_*`) nem o transporte legado `estado_clima_picos` (`rotaConsultarEstadoClimaPicos` / `LinhaEstadoClimaPicos`).

### 11. `seguranca_configuracao_nativa_test.dart`
Verifica os invariantes nativos de segurança exigidos pela `PEA-0018` (Onda 1): `android:allowBackup="false"` e `android:fullBackupContent="false"` em `AndroidManifest.xml`, `namespace = "app.escalada.croquis"` (com classes Kotlin realocadas para `app.escalada.croquis`) e falha explícita `GradleException` sem assinatura oficial em `build.gradle.kts`, e ausência de permissões ociosas de microfone e localização contínua em `ios/Runner/Info.plist`.
