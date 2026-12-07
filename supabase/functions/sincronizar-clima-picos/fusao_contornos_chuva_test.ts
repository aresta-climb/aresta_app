// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import assert from "node:assert/strict";
import http from "node:http";
import test from "node:test";
import {
  associarPicosAsTempestadesAtivas,
  coletarContornosChuvaAoVivo,
} from "./fusao_contornos_chuva.ts";
import { pontoEmPoligono } from "./geometria_contornos.ts";
import type { EstacaoPluviometricaCemaden } from "./pluviometros_cemaden.ts";

test(
  "fusao_contornos_chuva: funde pluviômetros físicos em solo e associa o polígono resultante ao pico coberto",
  async () => {
    const servidor = http.createServer((req, res) => {
      const u = new URL(req.url ?? "/", "http://127.0.0.1");
      if (u.pathname === "/public/weather-maps.json") {
        res.writeHead(500).end();
        return;
      }
      if (u.pathname === "/v1/forecast") {
        const lats = (u.searchParams.get("latitude") ?? "").split(",");
        const payload = lats.map(() => ({
          current: {
            interval: 900,
            precipitation: 0,
            rain: 0,
            showers: 0,
            weather_code: 2,
            cloud_cover: 40,
            wind_speed_10m: 14,
            wind_direction_10m: 180,
          },
        }));
        res.writeHead(200, { "content-type": "application/json" });
        res.end(JSON.stringify(lats.length === 1 ? payload[0] : payload));
        return;
      }
      res.writeHead(404).end();
    });

    await new Promise<void>((r) => servidor.listen(0, "127.0.0.1", r));
    const base = `http://127.0.0.1:${(servidor.address() as { port: number }).port}`;

    try {
      const picos = [{ id: "bh_curral", latitude: -19.92, longitude: -43.94 }];
      const estacoes: EstacaoPluviometricaCemaden[] = [
        {
          idEstacao: 3064,
          uf: "MG",
          cidade: "BELO HORIZONTE",
          nomeEstacao: "Curral",
          latitude: -19.92,
          longitude: -43.94,
          mmHoraAoVivo: 4.2,
          acumulado1hMm: 4.2,
          acumulado24hMm: 18.0,
          idadeMinutos: 4,
        },
      ];
      const bolhas = await coletarContornosChuvaAoVivo(picos, {
        urlRainViewerMapas: `${base}/public/weather-maps.json`,
        urlOpenMeteoForecast: `${base}/v1/forecast`,
        estacoesCemaden: estacoes,
      });

      assert.equal(bolhas.length, 1);
      assert.equal(
        pontoEmPoligono(-43.94, -19.92, bolhas[0].contorno_externo),
        true,
      );
      assert.ok(bolhas[0].vento_kmh > 10);

      const associado = associarPicosAsTempestadesAtivas(
        picos,
        {},
        bolhas,
        "2026-12-06",
      );
      assert.equal(associado["bh_curral"]?.[0]?.bolha_id, bolhas[0].id);
    } finally {
      servidor.close();
    }
  },
);
