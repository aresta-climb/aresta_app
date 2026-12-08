// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import assert from "node:assert/strict";
import http from "node:http";
import test from "node:test";
import {
  lerAltimetriaExistenteSupabase,
  lerEstadoClimaExistenteSupabase,
  lerVersaoMalhaViariaSupabase,
} from "./cliente_supabase_slots.ts";

test(
  "Leituras de slots falham explicitamente em erro HTTP (ex.: 403 sem GRANT) em vez de fingir que não há dados",
  async () => {
    let modo: "negado" | "vazio" | "com_dados" = "negado";
    const servidor = http.createServer((req, res) => {
      if (modo === "negado") {
        res.writeHead(403, { "content-type": "application/json" });
        res.end(JSON.stringify({ code: "42501", message: "permission denied for table" }));
        return;
      }
      res.writeHead(200, { "content-type": "application/json" });
      if (modo === "vazio") {
        res.end("[]");
        return;
      }
      const url = req.url ?? "";
      res.end(
        JSON.stringify(
          url.includes("snapshots_altimetria_picos")
            ? [{ altimetria_por_pico: { cipo: { grade_dem_m: [1, 2, 3] } } }]
            : url.includes("estado_clima_picos")
              ? [
                  {
                    chuva_por_pico: {
                      cipo: [{ data: "2026-12-06", mm: 14.2 }],
                    },
                    saude_fontes: {
                      open_meteo_historico: {
                        status: "ok",
                        verificado_em: "2026-12-06T20:00:00.000Z",
                        detalhe: "31 picos",
                      },
                    },
                  },
                ]
              : [{ versao_hash: "abc123" }],
        ),
      );
    });
    await new Promise<void>((resolve) => servidor.listen(0, "127.0.0.1", resolve));
    const base = `http://127.0.0.1:${(servidor.address() as { port: number }).port}`;

    try {
      await assert.rejects(
        lerAltimetriaExistenteSupabase(base, "chave"),
        /snapshots_altimetria_picos.*403/,
      );
      await assert.rejects(
        lerVersaoMalhaViariaSupabase(base, "chave"),
        /snapshots_malha_viaria_picos.*403/,
      );
      await assert.rejects(
        lerEstadoClimaExistenteSupabase(base, "chave"),
        /estado_clima_picos.*403/,
      );

      // Tabela legitimamente vazia continua sendo "sem dados", não erro
      modo = "vazio";
      assert.deepEqual(await lerAltimetriaExistenteSupabase(base, "chave"), {});
      assert.equal(await lerVersaoMalhaViariaSupabase(base, "chave"), null);
      assert.deepEqual(await lerEstadoClimaExistenteSupabase(base, "chave"), {
        chuvaPorPico: {},
        ultimoHistoricoMeteoEm: null,
      });

      modo = "com_dados";
      const alt = await lerAltimetriaExistenteSupabase(base, "chave");
      assert.deepEqual(Object.keys(alt), ["cipo"]);
      assert.equal(await lerVersaoMalhaViariaSupabase(base, "chave"), "abc123");
      assert.deepEqual(await lerEstadoClimaExistenteSupabase(base, "chave"), {
        chuvaPorPico: { cipo: [{ data: "2026-12-06", mm: 14.2 }] },
        ultimoHistoricoMeteoEm: "2026-12-06T20:00:00.000Z",
      });
    } finally {
      servidor.close();
    }
  },
);
