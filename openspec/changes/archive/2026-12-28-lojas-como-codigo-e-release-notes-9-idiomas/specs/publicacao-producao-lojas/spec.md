# Especificação Delta: Publicação e Fichas de Produção nas Lojas (`publicacao-producao-lojas`)

## MODIFIED Requirements

### Requirement: Validação Precoce das Notas de Lançamento
O workflow unificado de release MUST exigir `release_notes` em JSON estrito mapeando as 9 tags BCP 47 de `catalogoIdiomasOficiaisAresta`, validando fail-early antes de compilações ou commits e rejeitando texto não-JSON, idioma ausente, chave desconhecida, texto vazio ou qualquer idioma acima de 500 caracteres.

#### Scenario: Notas de lançamento com tamanho válido
- **WHEN** o operador informar um objeto JSON válido contendo exatamente as 9 chaves BCP 47 oficiais com textos não vazios de até 500 caracteres cada no campo `release_notes`
- **THEN** o pipeline aprova a validação precoce e prossegue com a preparação da release e compilação dos artefatos

#### Scenario: Notas de lançamento ausentes ou vazias
- **WHEN** o operador acionar o workflow deixando o campo `release_notes` em branco, fora do formato JSON ou com algum dos 9 idiomas vazio ou ausente
- **THEN** o pipeline MUST falhar imediatamente no primeiro job com mensagem de erro informativa em português indicando o motivo e o(s) idioma(s) inválido(s)

#### Scenario: Notas de lançamento excedendo o limite de 500 caracteres
- **WHEN** o operador informar um JSON válido em que qualquer um dos 9 idiomas ultrapasse 500 caracteres
- **THEN** o pipeline MUST abortar a execução no primeiro job sem realizar commits ou tags, indicando qual idioma excedeu o limite e a quantidade de caracteres

### Requirement: Injeção de Notas de Versão no Google Play
O pipeline de deploy do Android MUST gerar dinamicamente todos os 9 arquivos `whatsnew-<locale_google_play>` a partir do JSON estrito `release_notes` mapeado por `catalogoIdiomasOficiaisAresta` e anexá-los ao upload da release no Google Play Console.

#### Scenario: Envio de notas de versão em português para a Google Play Store
- **WHEN** o job de deploy do Android for executado com `release_notes` JSON nos 9 idiomas
- **THEN** o sistema gera dinamicamente os 9 arquivos `whatsnew-<locale_google_play>` (`pt-BR`, `en-US`, `es-ES`, `fr-FR`, `de-DE`, `it-IT`, `nl-NL`, `ja-JP`, `ar`) em `frontend/build/whatsnew/` via `validador_lojas_e_release_notes.dart gerar-whatsnew` e os vincula ao envio via action de publicação

### Requirement: Submissão Automatizada para Revisão da Apple App Store
O pipeline de release MUST fornecer um job desacoplado em Linux que recebe `release_notes` via variável de ambiente segura (`NOTAS_LANCAMENTO_JSON`), gera o mapa `{ '<locale_app_store>' => texto, 'default' => notas['pt-BR'] }` via `validador_lojas_e_release_notes.dart` e submete à revisão quando `enviar_para_producao` for `true`.

#### Scenario: Execução de submissão pós-upload
- **WHEN** o build e upload do IPA forem concluídos com sucesso e `enviar_para_producao` for `true`
- **THEN** o job em Linux autentica via API REST da Apple, aguarda a conclusão do processamento da build, anexa a build à respectiva versão, preenche `release_notes` para todos os 9 `locale_app_store` (`pt-BR`, `en-US`, `es-ES`, `fr-FR`, `de-DE`, `it`, `nl-NL`, `ja`, `ar-SA`) mais `'default'` e submete para revisão da App Store

#### Scenario: Supressão da submissão para revisão
- **WHEN** `enviar_para_producao` for `false` ou o deploy de iOS estiver desativado
- **THEN** o job de submissão para revisão da App Store NÃO é executado

#### Scenario: Configuração de liberação sem fases
- **WHEN** a submissão para revisão na App Store for enviada
- **THEN** a opção de liberação em fases (`phased_release`) MUST ser explicitamente desativada (`false`) e a liberação automática após aprovação (`automatic_release`) MUST ser ativada (`true`)

## ADDED Requirements

### Requirement: Fichas de Loja Versionadas como Código nos 9 Idiomas Oficiais
O repositório MUST versionar `lojas/metadados/fichas/<bcp47>.yaml` nos 9 idiomas de `catalogoIdiomasOficiaisAresta` e `lojas/metadados/screenshots/roteiro.yaml` apenas em texto puro (sem binários de imagem sob `lojas/`), validados em todo PR quanto à paridade 1:1, limites de caracteres e URLs localizadas.

#### Scenario: Validação das 9 fichas e roteiro de screenshots em CI
- **WHEN** `validador_lojas_e_release_notes.dart validar-fichas` e `pipeline_release_arquitetura_test.dart` são executados
- **THEN** confirmam paridade 1:1 com `catalogoIdiomasOficiaisAresta`, zero arquivos binários de imagem sob `lojas/`, limites de Google Play (`30`/`80`/`4000`) e App Store (`30`/`30`/`100`/`170`/`4000`), `urls.privacidade` localizada em `arestaclimb.com` (raiz para `pt-BR` e `/<lang>/politica-de-privacidade` para os demais) e paridade das 5 telas no `roteiro.yaml` nos 9 idiomas

### Requirement: Workflow Manual de Sincronização de Fichas e Screenshots das Lojas
O repositório MUST disponibilizar `.github/workflows/sincronizar_fichas_lojas.yml` (`workflow_dispatch`, `dry_run: true` padrão, Actions em SHA-40) que gera metadados e screenshots nas resoluções das lojas publicando `preview-fichas-lojas`, e publica nas lojas apenas quando `dry_run == false`.

#### Scenario: Execução em modo dry_run padrão gera pré-visualização sem publicar
- **WHEN** `.github/workflows/sincronizar_fichas_lojas.yml` é disparado com `dry_run: true`
- **THEN** valida as 9 fichas, compõe metadados e screenshots em `1080×1920` (Google Play) e `1320×2868` (App Store 6.9"), sobe o artifact `preview-fichas-lojas` e NÃO executa escrita no Google Play (`androidpublisher v3`) nem no App Store Connect (`fastlane sincronizar_fichas` com `submit_for_review: false`)
