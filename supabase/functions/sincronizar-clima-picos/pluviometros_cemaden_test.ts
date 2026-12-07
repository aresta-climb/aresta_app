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

test(
  "Franja externa do radar (~215–250 km, feixe alto acima de BH): permite chuva confirmada quando o feixe passa por cima das nuvens rasas",
  async () => {
    // Cria máscara z=5 onde BH (-19.92) tem alpha=0 (coberto), mas 0.34° ao sul (-20.26) já é zona cega (alpha=255)
    const escalaZ5 = 256 * (1 << 5);
    const pyLimite =
      ((1 -
        Math.log(
          Math.tan((-20.12 * Math.PI) / 180) +
            1 / Math.cos((-20.12 * Math.PI) / 180),
        ) /
          Math.PI) *
        0.5) *
      escalaZ5;
    const tyAlvo = Math.floor(pyLimite / 256);
    const lyLimite = Math.floor(pyLimite) % 256;

    const { CompressionStream: CS } = globalThis;
    async function pngMascara(alfaFn: (x: number, y: number, ty: number) => number, ty: number) {
      const bruto = new Uint8Array(256 * (1 + 256 * 4));
      let p = 0;
      for (let y = 0; y < 256; y++) {
        bruto[p++] = 0;
        for (let x = 0; x < 256; x++) {
          bruto[p++] = 0;
          bruto[p++] = 0;
          bruto[p++] = 0;
          bruto[p++] = alfaFn(x, y, ty);
        }
      }
      const idat = new Uint8Array(
        await new Response(new Blob([bruto]).stream().pipeThrough(new CS("deflate"))).arrayBuffer(),
      );
      const crc = (b: Uint8Array) => {
        let c = 0xffffffff;
        for (let i = 0; i < b.length; i++) {
          c ^= b[i];
          for (let k = 0; k < 8; k++) c = (c >>> 1) ^ (c & 1 ? 0xedb88320 : 0);
        }
        return (c ^ 0xffffffff) >>> 0;
      };
      const mk = (t: string, d: Uint8Array) => {
        const o = new Uint8Array(12 + d.length);
        const dv = new DataView(o.buffer);
        dv.setUint32(0, d.length, false);
        for (let i = 0; i < 4; i++) o[4 + i] = t.charCodeAt(i);
        o.set(d, 8);
        dv.setUint32(8 + d.length, crc(o.subarray(4, 8 + d.length)), false);
        return o;
      };
      const sig = new Uint8Array([137, 80, 78, 71, 13, 10, 26, 10]);
      const ihdr = new Uint8Array(13);
      new DataView(ihdr.buffer).setUint32(0, 256, false);
      new DataView(ihdr.buffer).setUint32(4, 256, false);
      ihdr[8] = 8;
      ihdr[9] = 6;
      const c1 = mk("IHDR", ihdr), c2 = mk("IDAT", idat), c3 = mk("IEND", new Uint8Array(0));
      const out = new Uint8Array(sig.length + c1.length + c2.length + c3.length);
      out.set(sig, 0);
      out.set(c1, sig.length);
      out.set(c2, sig.length + c1.length);
      out.set(c3, sig.length + c1.length + c2.length);
      return out;
    }

    const pngRadarZero = await pngMascara(() => 0, 0);
    const cacheCov = new Map<number, Uint8Array>();

    const servidor = http.createServer(async (req, res) => {
      const u = new URL(req.url ?? "/", "http://127.0.0.1");
      const base = `http://127.0.0.1:${(servidor.address() as { port: number }).port}`;
      if (u.pathname === "/public/weather-maps.json") {
        res.writeHead(200, { "content-type": "application/json" });
        res.end(JSON.stringify({ host: base, radar: { past: [{ time: 1796513400, path: "/v2/radar/q" }] } }));
        return;
      }
      if (u.pathname.startsWith("/v2/coverage/")) {
        const ty = Number(u.pathname.split("/")[7]);
        if (!cacheCov.has(ty)) {
          cacheCov.set(
            ty,
            await pngMascara(
              (_x, y, t) => (t < tyAlvo || (t === tyAlvo && y <= lyLimite) ? 0 : 255),
              ty,
            ),
          );
        }
        res.writeHead(200, { "content-type": "image/png" });
        res.end(cacheCov.get(ty));
        return;
      }
      if (u.pathname.startsWith("/v2/radar/q/")) {
        res.writeHead(200, { "content-type": "image/png" });
        res.end(pngRadarZero);
        return;
      }
      if (u.pathname === "/v1/forecast") {
        const lats = (u.searchParams.get("latitude") ?? "").split(",").map(Number);
        const lons = (u.searchParams.get("longitude") ?? "").split(",").map(Number);
        const payload = lats.map((lat, i) => {
          const emBh = Math.hypot(lat - -19.92, lons[i] - -43.94) < 0.35;
          return {
            current: {
              interval: 900,
              precipitation: emBh ? 0.35 : 0, // 1,4 mm/h reais
              rain: emBh ? 0.35 : 0,
              showers: 0,
              weather_code: emBh ? 61 : 1,
              cloud_cover: emBh ? 100 : 15,
              wind_speed_10m: 11,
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
        [{ id: "bh_curral", latitude: -19.92, longitude: -43.94 }],
        {
          urlRainViewerMapas: `${base}/public/weather-maps.json`,
          urlOpenMeteoForecast: `${base}/v1/forecast`,
        },
      );
      assert.equal(bolhas.length, 1);
      assert.equal(pontoEmPoligono(-43.94, -19.92, bolhas[0].contorno_externo), true);
    } finally {
      servidor.close();
    }
  },
);

test(
  "Resiliência 10 min contra HTTP 429 do Open-Meteo e relógio RTC +25 min: preserva polígonos físicos do CEMADEN com vento zero (sem inventar dados) e registra falha em saude_fontes",
  async () => {
    const cadastroJsonp =
      "estacoes(" +
      JSON.stringify([
        {
          estacao: [
            {
              idestacao: 3168,
              uf: "MG",
              cidade: "BELO HORIZONTE",
              nomeestacao: "AC Jaragua",
              latitude: -19.866,
              longitude: -43.938,
              status: 0,
            },
          ],
        },
      ]) +
      ");";

    const leiturasMg = [
      {
        idestacao: 3168,
        uf: "MG",
        cidade: "BELO HORIZONTE",
        nomeestacao: "AC Jaragua",
        ultimovalor: 0.6, // 3,6 mm/h reais
        acc1hr: 3.6,
        acc24hr: 18.0,
        // Relógio interno da PCD 25 min adiantado em relação ao UTC real (comum em campo!)
        datahoraUltimovalor: "06/12/26 20:55",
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
        res.writeHead(200, { "content-type": "application/json" });
        res.end(JSON.stringify(leiturasMg));
        return;
      }
      if (u.pathname === "/public/weather-maps.json") {
        res.writeHead(500).end();
        return;
      }
      if (u.pathname === "/v1/forecast") {
        res.writeHead(429, { "content-type": "application/json" });
        res.end(JSON.stringify({ error: true, reason: "Too Many Requests" }));
        return;
      }
      res.writeHead(404).end();
    });

    await new Promise<void>((r) => servidor.listen(0, "127.0.0.1", r));
    const base = `http://127.0.0.1:${(servidor.address() as { port: number }).port}`;

    try {
      const picos: PicoCoordenada[] = [
        { id: "bh_jaragua", latitude: -19.866, longitude: -43.938 },
      ];
      const saude = new RegistroSaudeFontes();
      const estacoes = await coletarPluviometrosCemadenAoVivo(picos, {
        urlCadastroJsonp: `${base}/dados/311_24.json`,
        urlLeiturasUfBase: `${base}/graficos/interativo/getJson2.php`,
        agoraUtc: new Date("2026-12-06T20:30:00Z"),
        saude,
      });
      assert.equal(estacoes.length, 1);

      const bolhas = await coletarContornosChuvaAoVivo(picos, {
        urlRainViewerMapas: `${base}/public/weather-maps.json`,
        urlOpenMeteoForecast: `${base}/v1/forecast`,
        estacoesCemaden: estacoes,
        atrasoRetentativa429Ms: 5,
        saude,
      });

      assert.equal(bolhas.length, 1);
      assert.equal(
        pontoEmPoligono(-43.938, -19.866, bolhas[0].contorno_externo),
        true,
      );
      // Princípio XI: vento indisponível DEVE ser 0 (jamais 6 km/h ou 45° inventados!)
      assert.equal(bolhas[0].vento_kmh, 0);
      assert.equal(bolhas[0].vento_rumo_graus, 0);
      // Princípio VIII: falha de cota do Open-Meteo fica explicitamente auditável em saude_fontes
      assert.equal(saude.paraJson()["open_meteo_malha"]?.status, "falha");
    } finally {
      servidor.close();
    }
  },
);
