# Tasks

## 1. Contrato e Modelos

- [x] 1.1 Atualizar o submódulo `frontend/lib/aresta_api` para `0f5d2b1` e migrar via TDD os modelos de domínio (`Chuva24hPico`, `RegistroHistoricoChuvaPico`, `StatusMedicaoChuva`, deslocamento nas bolhas de chuva, remoção do vento nas bolhas de incêndio e de `EventoChuvaPico`, novo `NivelUmidadePico.semMedicao`)
- [x] 1.2 Adicionar teste de arquitetura que impede `frontend/lib/` (fora de `aresta_api/`) de ler campos depreciados (`chuva_por_pico`, `EventoChuvaJson`, `vento_*`)

## 2. Sincronização, Cache e Regras

- [x] 2.1 Adicionar via TDD `buscarHistoricoChuva` ao cliente Supabase e persistência do histórico em `ArmazenamentoClimaLocal`
- [x] 2.2 Sincronizar via TDD o histórico com TTL de 6 h em `ServicoClimaAltimetria` e reportar falhas ao `AppLogger`
- [x] 2.3 Reescrever via TDD o selo de umidade com dados observados (`CalculadoraUmidadePico.avaliarUmidadeObservada`) e criar `ProjetorHistoricoChuvaPico` com espelhamento 1:1

## 3. Interface (MVVM / Dumb UI)

- [x] 3.1 Expor o resumo do histórico em `PicoViewModel` e criar o widget `GraficoHistoricoChuvaPico` integrado ao cartão de condição hídrica, com estado `Sem medição` no selo e resumo compacto na gaveta do `Explorar`
- [x] 3.2 Aplicar deslocamento medido às bolhas de chuva e balanço suave e simétrico à fumaça dos incêndios
- [x] 3.3 Remover o Open-Meteo das fontes e adicionar as chaves novas nos 5 dicionários

## 4. Verificação

- [x] 4.1 Executar `flutter analyze --fatal-infos --fatal-warnings` e a suíte completa `flutter test --coverage`, com 100% de cobertura nos arquivos alterados
