## MODIFIED Requirements

### Requirement: Suporte real a RTL, tipografia híbrida e ausência de letterSpacing
O aplicativo MUST suportar espelhamento RTL automático no idioma árabe (`android:supportsRtl="true"`, `EdgeInsetsDirectional`, `AlignmentDirectional`, `Directionality.ltr` em canvas técnicos), carregar `NotoSansArabic` + fallback CJK nativo do SO e proibir `letterSpacing` em toda `frontend/lib/`.

#### Scenario: Renderização sem overflow em 360×800
- **WHEN** as telas principais (`HomePage`, `ExplorarPage`, `MapaGlobalPage` clássico, `PicoDetailsPage`, `ViaPage`, `SettingsPage`, `TermsOfUsePage`, `LoginPage` em iOS e etapa OTP, `HubPerfilCadernetaPage`, `CadernetaPage` com *Meus Alertas* e histórico, `PaginaExcluirConta` e `PaginaContaExclusaoAgendada`) são renderizadas em `ar` (RTL), `de` e `ja` na viewport `360×800`
- **THEN** nenhuma exceção de overflow ou layout é emitida e `Directionality.of` reflete `TextDirection.rtl` em árabe.
