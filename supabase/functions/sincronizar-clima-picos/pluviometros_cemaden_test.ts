// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import assert from "node:assert/strict";
import http from "node:http";
import test from "node:test";
import { pontoEmPoligono } from "./geometria_contornos.ts";
import {
  coletarPluviometrosCemadenAoVivo,
  interpolarChuvaPluviometrosCemaden,
  mesclarPluviometrosCemadenNosPicos,
} from "./pluviometros_cemaden.ts";
import { RegistroSaudeFontes } from "./saude_fontes.ts";
import { coletarContornosChuvaAoVivo } from "./fusao_contornos_chuva.ts";
import type { PicoCoordenada } from "./tipos_clima.ts";

test(
  "Pluviômetros CEMADEN: casa coordenadas JSONP com leituras de 10 min, descarta estações defasadas/ruído e gera polígono real em BH mesmo quando o feixe de radar passa alto",
  async () => {
    const cadastroJsonp =
      "estacoes(" +
      JSON.stringify([
        {
          estacao: [
            // Pampulha (BH) - chovendo agora
            {
              idestacao: 3064,
              uf: "MG",
              cidade: "BELO HORIZONTE",
              nomeestacao: "Pampulha",
              latitude: -19.852,
              longitude: -43.97,
              status: 0,
            },
            // Contagem - chovendo forte agora
            {
              idestacao: 3101,
              uf: "MG",
              cidade: "CONTAGEM",
              nomeestacao: "Retiro",
              latitude: -19.894,
              longitude: -44.065,
              status: 0,
            },
            // Nova Lima (ao sul, seca agora — deve conter a expansão da mancha!)
            {
              idestacao: 3202,
              uf: "MG",
              cidade: "NOVA LIMA",
              nomeestacao: "Centro",
              latitude: -20.08,
              longitude: -43.84,
              status: 0,
            },
            // Betim Angola (travada há semanas — deve ser descartada por idade > 75 min!)
            {
              idestacao: 3303,
              uf: "MG",
              cidade: "BETIM",
              nomeestacao: "Angola",
              latitude: -19.95,
              longitude: -44.20,
              status: 0,
            },
            // Pico de ruído elétrico de reed-switch (> 50 mm em 10 min) — deve ser descartado!
            {
              idestacao: 3404,
              uf: "MG",
              cidade: "SABARA",
              nomeestacao: "Ruido",
              latitude: -19.88,
              longitude: -43.80,
              status: 0,
            },
          ],
        },
      ]) +
      ");";

    const leiturasMg = [
      {
        idestacao: 3064,
        uf: "MG",
        cidade: "BELO HORIZONTE",
        nomeestacao: "Pampulha",
        ultimovalor: 0.4, // 0,4 mm em 10 min = 2,4 mm/h reais!
        acc1hr: 2.8,
        acc24hr: 26.15,
        datahoraUltimovalor: "05/12/26 23:25",
      },
      {
        idestacao: 3101,
        uf: "MG",
        cidade: "CONTAGEM",
        nomeestacao: "Retiro",
        ultimovalor: 0.6, // 0,6 mm em 10 min = 3,6 mm/h reais!
        acc1hr: 3.53,
        acc24hr: 15.74,
        datahoraUltimovalor: "05/12/26 23:30",
      },
      {
        idestacao: 3202,
        uf: "MG",
        cidade: "NOVA LIMA",
        nomeestacao: "Centro",
        ultimovalor: 0,
        acc1hr: 0,
        acc24hr: 0,
        datahoraUltimovalor: "05/12/26 23:30",
      },
      {
        idestacao: 3303,
        uf: "MG",
        cidade: "BETIM",
        nomeestacao: "Angola",
        ultimovalor: 0.8,
        acc1hr: 4.0,
        acc24hr: 12.0,
        datahoraUltimovalor: "02/11/26 11:50", // 33 dias atrás!
      },
      {
        idestacao: 3404,
        uf: "MG",
        cidade: "SABARA",
        nomeestacao: "Ruido",
        ultimovalor: 95.0, // spike irreal!
        acc1hr: 250.0,
        acc24hr: 250.0,
        datahoraUltimovalor: "05/12/26 23:30",
      },
    ];

    const servidor = http.createServer((req, res) => {
      const u = new URL(req.url ?? "/", "http://127.0.0.1");
      if (u.pathname === "/dados/311_24.json") {
        res.writeHead(200, { "content-type": "application/javascript" });
        res.end(cadastroJsonp);
        return;
      }
      if (u.pathname === "/graficos/interativo/getJson2.php") {
        const uf = u.searchParams.get("uf");
        res.writeHead(200, { "content-type": "application/json" });
        res.end(JSON.stringify(uf === "MG" ? leiturasMg : []));
        return;
      }
      if (u.pathname === "/public/weather-maps.json") {
        // Simula RainViewer sem eco em BH (feixe a 5,8 km acima da chuva quente!)
        res.writeHead(500).end();
        return;
      }
      if (u.pathname === "/v1/forecast") {
        const lats = (u.searchParams.get("latitude") ?? "").split(",");
        const payload = lats.map(() => ({
          current: {
            interval: 900,
            precipitation: 0.08, // 0,08 mm / 15 min = 0,32 mm/h
            rain: 0.08,
            showers: 0,
            weather_code: 51,
            cloud_cover: 100,
            wind_speed_10m: 10,
            wind_direction_10m: 90,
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
    const agoraUtc = new Date("2026-12-05T23:32:00Z");

    try {
      const picos: PicoCoordenada[] = [
        { id: "br_mg_bh_pampulha", latitude: -19.86, longitude: -43.97 },
        { id: "br_mg_cipo", latitude: -19.34, longitude: -43.62 },
      ];
      const saude = new RegistroSaudeFontes();
      const estacoes = await coletarPluviometrosCemadenAoVivo(picos, {
        urlCadastroJsonp: `${base}/dados/311_24.json`,
        urlLeiturasUfBase: `${base}/graficos/interativo/getJson2.php`,
        agoraUtc,
        saude,
      });

      // Apenas as 3 estações válidas e frescas permanecem (Angola defasada e Sabará com spike descartadas!)
      assert.equal(estacoes.length, 3);
      assert.equal(saude.paraJson()["cemaden_pluviometros"]?.status, "ok");

      // Interpolação IDW sobre Pampulha acusa chuva real (> 1,5 mm/h), mas sobre Nova Lima (estação seca) cai perto de zero
      const mmPampulha = interpolarChuvaPluviometrosCemaden(
        estacoes,
        -19.855,
        -43.97,
      );
      const mmNovaLima = interpolarChuvaPluviometrosCemaden(
        estacoes,
        -20.08,
        -43.84,
      );
      const mmCipoLonge = interpolarChuvaPluviometrosCemaden(
        estacoes,
        -19.34,
        -43.62,
      );
      assert.ok(mmPampulha >= 2.0, `Esperava >= 2 mm/h em Pampulha, obteve ${mmPampulha}`);
      assert.ok(mmNovaLima < 0.25, `Estação seca em Nova Lima deve conter a chuva, obteve ${mmNovaLima}`);
      assert.equal(mmCipoLonge, 0);

      // Fusão nos picos registra os 26,2 mm reais medidos pelo pluviômetro da Pampulha hoje
      const chuvaPicos = mesclarPluviometrosCemadenNosPicos(
        picos,
        {},
        estacoes,
        "2026-12-05",
      );
      assert.ok((chuvaPicos["br_mg_bh_pampulha"]?.[0]?.mm ?? 0) >= 26.0);
      assert.equal(chuvaPicos["br_mg_cipo"], undefined);

      // Polígono ao vivo no mapa cobre BH/Pampulha e NÃO cobre Serra do Cipó
      const bolhas = await coletarContornosChuvaAoVivo(picos, {
        urlRainViewerMapas: `${base}/public/weather-maps.json`,
        urlOpenMeteoForecast: `${base}/v1/forecast`,
        estacoesCemaden: estacoes,
      });
      assert.ok(bolhas.length >= 1, "Deve gerar polígono real de chuva sobre BH/Contagem");
      const cobrePampulha = bolhas.some((b) =>
        pontoEmPoligono(-43.97, -19.86, b.contorno_externo),
      );
      const cobreCipo = bolhas.some((b) =>
        pontoEmPoligono(-43.62, -19.34, b.contorno_externo),
      );
      assert.equal(cobrePampulha, true);
      assert.equal(cobreCipo, false);
    } finally {
      servidor.close();
    }
  },
);

test(
  "Conversão física Open-Meteo current.interval=900s: 0,25 mm em 15 min equivale a 1,0 mm/h reais em borda de alcance de radar",
  async () => {
    const servidor = http.createServer((req, res) => {
      const u = new URL(req.url ?? "/", "http://127.0.0.1");
      if (u.pathname === "/public/weather-maps.json") {
        res.writeHead(500).end();
        return;
      }
      if (u.pathname === "/v1/forecast") {
        const lats = (u.searchParams.get("latitude") ?? "").split(",").map(Number);
        const lons = (u.searchParams.get("longitude") ?? "").split(",").map(Number);
        const payload = lats.map((lat, idx) => {
          const emBh = Math.hypot(lat - -19.92, lons[idx] - -43.94) < 0.42;
          return {
            current: {
              interval: 900, // 15 minutos!
              // 0,30 mm em 15 min = 1,20 mm/h reais (antes era lido erroneamente como 0,30 < 0,65 e descartado!)
              precipitation: emBh ? 0.30 : 0,
              rain: emBh ? 0.30 : 0,
              showers: 0,
              weather_code: emBh ? 53 : 2,
              cloud_cover: emBh ? 98 : 30,
              wind_speed_10m: 12,
              wind_direction_10m: 90,
            },
          };
        });
        res.writeHead(200, { "content-type": "application/json" });
        res.end(JSON.stringify(lats.length === 1 ? payload[0] : payload));
        return;
      }
      res.writeHead(404).end();
    });

    await new Promise<void>((r) => servidor.listen(0, "127.0.0.1", r));
    const base = `http://127.0.0.1:${(servidor.address() as { port: number }).port}`;

    try {
      const bolhas = await coletarContornosChuvaAoVivo(
        [{ id: "bh", latitude: -19.92, longitude: -43.94 }],
        {
          urlRainViewerMapas: `${base}/public/weather-maps.json`,
          urlOpenMeteoForecast: `${base}/v1/forecast`,
        },
      );
      assert.equal(bolhas.length, 1);
      assert.ok(bolhas[0].intensidade_mm_h >= 0.9);
    } finally {
      servidor.close();
    }
  },
);
