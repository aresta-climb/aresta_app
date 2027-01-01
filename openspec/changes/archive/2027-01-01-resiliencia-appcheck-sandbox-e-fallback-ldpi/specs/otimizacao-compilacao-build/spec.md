# Spec Delta — otimizacao-compilacao-build

## ADDED Requirements

### Requirement: Fallbacks Base de Drawables Android para Split APKs e Densidade ldpi
Os recursos nativos Android SHALL manter cópias base em `res/drawable/` para todos os drawables de ícone adaptativo e splash referenciados pelos XMLs de inicialização (`mipmap-anydpi-v26/`, `drawable/`, `drawable-v21/` e `values*/styles.xml`), preservando `isShrinkResources = true` e assegurando validação contínua por teste arquitetural automatizado.

#### Scenario: Drawables referenciados em ícone adaptativo e temas de splash possuem fallback padrão em res/drawable
- **WHEN** a suíte de testes arquiteturais inspeciona as referências `@drawable/...` nos arquivos XML de `mipmap-anydpi-v26/`, `drawable/`, `drawable-v21/` e `values*/styles.xml`
- **THEN** cada drawable referenciado (incluindo `ic_launcher_background`, `ic_launcher_foreground`, `splash` e `android12splash`) DEVE existir em `frontend/android/app/src/main/res/drawable/` garantindo resolução segura em Split APKs sob densidade `ldpi` (`<= 120 dpi`) sem desabilitar `isShrinkResources`.
