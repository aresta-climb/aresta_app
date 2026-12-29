# Spec: Internacionalização Global da UI (PEA-0023 — Fase 1)

## Purpose

Define a arquitetura tipada de internacionalização global da interface do aplicativo nos nove idiomas oficiais em BCP 47, incluindo detecção de idioma no arranque, suporte integral a direcionalidade RTL e carregamento localizado dos documentos legais.

## Requirements

### Requirement: Motor tipado slang em BCP 47 nos 9 idiomas oficiais
O aplicativo MUST utilizar `slang` + `slang_flutter` (`base_locale: pt-BR`) para toda a interface nos 9 idiomas (`pt-BR`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar`), com paridade estrutural 100% verificada em CI e sem dicionário legado `ChaveTexto`.

#### Scenario: Paridade total e plurais CLDR
- **WHEN** `dart run slang` compila os 19 namespaces nos 9 locales
- **THEN** todas as chaves e parâmetros interpolados são idênticos em todos os locales, com suporte às 6 formas plurais CLDR do árabe e resolvedor cardinal em português.

### Requirement: Detecção Cold Start por lista completa do SO com negociação BCP 47
O aplicativo MUST resolver o idioma inicial na ordem: preferência salva (`SharedPreferences`, aceitando BCP 47 ou código legado `'pt'`) → lista ordenada completa `PlatformDispatcher.instance.locales` com negociação hierárquica BCP 47 (`pt-PT` → `pt-BR`, `en-GB` → `en`) → fallback global `en`.

#### Scenario: Usuário com idioma secundário suportado
- **WHEN** o dispositivo lista `[ko-KR, pt-PT]` e não há preferência salva
- **THEN** `ControladorIdiomaApp` seleciona `IdiomaApp.portugues` (`pt-BR`).

### Requirement: Suporte real a RTL, tipografia híbrida e ausência de letterSpacing
O aplicativo MUST suportar espelhamento RTL automático no idioma árabe (`android:supportsRtl="true"`, `EdgeInsetsDirectional`, `AlignmentDirectional`, `Directionality.ltr` em canvas técnicos), carregar `NotoSansArabic` + fallback CJK nativo do SO e proibir `letterSpacing` em toda `frontend/lib/`.

#### Scenario: Renderização sem overflow em 360×800
- **WHEN** as telas principais (`HomePage`, `ExplorarPage`, `MapaGlobalPage` clássico, `PicoDetailsPage`, `ViaPage`, `SettingsPage`, `TermsOfUsePage`, `LoginPage` em iOS e etapa OTP, `HubPerfilCadernetaPage`, `CadernetaPage` com *Meus Alertas* e histórico, `PaginaExcluirConta` e `PaginaContaExclusaoAgendada`) são renderizadas em `ar` (RTL), `de` e `ja` na viewport `360×800`
- **THEN** nenhuma exceção de overflow ou layout é emitida e `Directionality.of` reflete `TextDirection.rtl` em árabe.

### Requirement: Seletor sem bandeiras em Configurações e Termos de Uso nos 9 idiomas
O aplicativo MUST remover o botão de bandeiras da Home e expor o seletor `ISO · Nome Autônimo` exclusivamente em Configurações e na `AppBar` de `TermsOfUsePage`, carregando Termos de Uso e Política de Privacidade de `legal/repo/public/docs/<codigoIso>/`.

#### Scenario: Troca de idioma no primeiro acesso nos Termos de Uso
- **WHEN** o usuário altera o idioma no seletor compacto de `TermsOfUsePage`
- **THEN** o app atualiza imediatamente os textos da interface e recarrega os documentos legais correspondentes ao idioma escolhido.

### Requirement: Resumos do time gerenciados pelo slang
Os resumos descritivos dos membros do time na tela Sobre o Time MUST residir em `comunidade.i18n.yaml` (`timeResumos`) sob o `slang`, sem duplicação multilíngue no JSON embarcado `contribuicoes_time.json`.

#### Scenario: Exibição localizada da biografia do time
- **WHEN** o usuário abre o perfil de qualquer membro do time em qualquer um dos 9 idiomas
- **THEN** o texto descritivo é obtido diretamente de `Translations.comunidade.timeResumos`.
