# Avaliação Não Invasiva nas Lojas (`lib/services/avaliacao_loja/`)

Implementa a fundação de domínio, persistência local, resolução unificada de URLs das lojas e canal nativo próprio da **PMA-0056**.

## Módulos

| Arquivo | Responsabilidade |
|---|---|
| `armazenamento_avaliacao_loja.dart` | Persistência local em `SharedPreferences` das 7 chaves de elegibilidade e proteção (datas calendário locais `AAAA-MM-DD` deduplicadas e limitadas a 30 dias para resistir ao `moveTaskToBack` no Android). |
| `formatador_trilha_breadcrumbs.dart` | Formata de forma determinística os últimos eventos de `GravadorBreadcrumbs` em `trilha_acoes` (`<= 100` caracteres, separador `>`, excluindo `acao_avaliacao_loja`). |
| `resolvedor_url_loja.dart` | Fonte única das URLs canônicas da Google Play (`market://` + fallback HTTPS) e App Store (`https://apps.apple.com/app/id6776467893`, validação de hosts Apple HTTPS e `action=write-review`), compartilhada com `VerificadorVersaoAppViewModel`. |
| `canal_avaliacao_loja.dart` | Interface `CanalAvaliacaoLoja` e ponte `MethodChannel('app.escalada.croquis/avaliacao_loja')` (`estaEmAmbienteTeste` e `solicitarAvaliacaoNativa`) ligada a Google Play Review KTX (Android) e StoreKit (iOS 16+ / fallback iOS 15). |
| `orquestrador_avaliacao_loja.dart` | Avalia a regra `OU` (`2+` dias de app e (`2+` cadenas ou `3+` dias de croqui)), executa as 9 guardas determinísticas em ordem fixa, coordena abertura manual com silêncio de 365 dias e emite telemetria GA4 + `AppLogger`/Sentry *Fail-Fast*. |
