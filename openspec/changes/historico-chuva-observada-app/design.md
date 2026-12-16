# Design: Histórico de 14 Dias de Chuva Observada no App

## Contexto

O backend publica (contrato `clima.yaml` `1.1.0`): `historico_chuva_picos` (um registro por pico e dia civil, `status` `medido` | `sem_medicao` | `sem_pluviometro`), `chuva_24h_por_pico`, `picos_sob_radar` e, nas bolhas de chuva, `deslocamento_rumo_graus`, `deslocamento_kmh` e `fonte_deslocamento`. Os campos `chuva_por_pico` e `vento_*` estão depreciados e só existem para versões antigas.

## Decisões

### 1. Modelos de domínio
- `EventoChuvaPico` é removido. Entram `StatusMedicaoChuva`, `Chuva24hPico` e `RegistroHistoricoChuvaPico`.
- `SnapshotClimaAltimetria` troca `chuvaPorPico` por `chuva24hPorPico` e `picosSobRadar`.
- `BolhaChuvaRegional` troca o vento por `deslocamentoRumoGraus`, `deslocamentoKmh` e `deslocamentoMedido`. Sem deslocamento medido, `obterPegadasTrajetoria()` só devolve rastros publicados (nunca retroprojeta).
- `BolhaIncendioRegional` deixa de ter vento.
- `NivelUmidadePico` ganha `semMedicao`.
- Caches antigos em disco deixam de ser válidos (formato novo exige os campos da Etapa 1) e são descartados até a próxima sincronização, como já ocorre com arquivos corrompidos.

### 2. Sincronização e cache
- `FonteRemotaClimaAltimetria` ganha `buscarHistoricoChuva(dataMinima)`, consumindo `rotaConsultarHistoricoChuvaPicos` e `LinhaHistoricoChuvaPico` gerados.
- `ServicoClimaAltimetria` sincroniza o histórico com TTL de 6 h (independente do TTL de 10 min do snapshot) e persiste em `ArmazenamentoClimaLocal` (arquivo próprio). Falhas HTTP ou de contrato são reportadas via `AppLogger.logError` com `StackTrace`, mantendo o cache anterior.

### 3. Selo de umidade observado
`CalculadoraUmidadePico.avaliarUmidadeObservada` recebe os registros do pico, o acumulado de 24 h e se o pico está sob radar:
- sob célula de radar → `possivelmenteUmido` com janela completa (hoje);
- dias `medido` com `mm >= 0,2` nos últimos 4 dias e/ou 24 h `medido` `>= 0,2` (contado como hoje) → janela de 4 dias existente;
- caso contrário, `seco` somente se houver alguma medição (24 h `medido` ou algum dia `medido` na janela); sem nenhuma medição → `semMedicao`.

### 4. Projeção do gráfico (Dumb UI)
`ProjetorHistoricoChuvaPico.projetar` (função pura em `services/clima/`) gera `ResumoHistoricoChuvaPico`: 14 `BarraDiaChuva` (`data`, `status`, `mm?`), total, dias medidos, maior dia, estação/distância mais recente, primeira data registrada (histórico em formação) e `semPluviometro`. O `PicoViewModel` expõe o resumo; `GraficoHistoricoChuvaPico` apenas desenha, com textos formatados no próprio resumo/tradutor.

### 5. Animação decorativa da fumaça
`EfeitosParticulasIncendioGlobo.balancoSuaveFumaca(faseSegundos, idIncendio)` devolve um vetor lateral `sin(ω·t + φ(id)) · 0,32` (período ~9 s, fase por incêndio). A média em um período é zero, então a pluma não aponta para nenhuma direção — é animação, não dado.

## Riscos
- Usuários verão `Sem medição` em picos sem pluviômetro próximo, onde antes havia selo derivado de modelo. É o comportamento correto (Princípio XI).
- O histórico começa vazio até a primeira meia-noite após a implantação do backend; a UI mostra `Histórico em formação`.
