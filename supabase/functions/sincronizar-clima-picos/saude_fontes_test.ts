// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import assert from "node:assert/strict";
import test from "node:test";
import { RegistroSaudeFontes } from "./saude_fontes.ts";

test(
  "RegistroSaudeFontes registra sucesso, falha e degradação parcial com horário e mensagem, sem perder a primeira falha",
  () => {
    const agora = new Date("2026-12-02T04:00:00Z");
    const registro = new RegistroSaudeFontes(() => agora);

    registro.registrarSucesso("radar_rainviewer", "13 tiles z=7");
    registro.registrarParcial("cobertura_radar", "2 de 6 tiles falharam");
    registro.registrarFalha("nasa_firms", new Error("HTTP 503"));
    registro.registrarSucesso("inpe_bdqueimadas", "fallback de nasa_firms");
    // Um sucesso posterior na mesma fonte não apaga a falha já registrada na execução
    registro.registrarSucesso("nasa_firms", "ignorado");
    registro.registrarSucessoPreservado(
      "open_meteo_historico",
      "2026-12-02T03:30:00.000Z",
      "reutilizado (30 min < 55 min)",
    );
    registro.registrarSucessoPreservado(
      "nasa_firms",
      "2026-12-02T03:30:00.000Z",
      "ignorado por falha prévia",
    );

    const json = registro.paraJson();
    assert.deepEqual(json["radar_rainviewer"], {
      status: "ok",
      verificado_em: "2026-12-02T04:00:00.000Z",
      detalhe: "13 tiles z=7",
    });
    assert.equal(json["cobertura_radar"].status, "parcial");
    assert.equal(json["nasa_firms"].status, "falha");
    assert.equal(json["nasa_firms"].detalhe, "HTTP 503");
    assert.deepEqual(json["open_meteo_historico"], {
      status: "ok",
      verificado_em: "2026-12-02T03:30:00.000Z",
      detalhe: "reutilizado (30 min < 55 min)",
    });
    assert.equal(json["inpe_bdqueimadas"].detalhe, "fallback de nasa_firms");

    assert.equal(registro.possuiFalha("nasa_firms"), true);
    assert.equal(registro.possuiFalha("radar_rainviewer"), false);
    assert.deepEqual(registro.fontesDegradadas().sort(), [
      "cobertura_radar",
      "nasa_firms",
    ]);
  },
);
