// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import assert from "node:assert/strict";
import http from "node:http";
import test from "node:test";
import { calcularAreaAssinada, pontoEmPoligono } from "./geometria_contornos.ts";
import { extrairFocosDeCsv } from "./incendios_satelite.ts";
import {
  associarPicosAsTempestadesAtivas,
  coletarHistoricoChuvaPicosOpenMeteo,
  coletarTempestadesAoVivoContornosOpenMeteo,
} from "./tempestades_open_meteo.ts";
import { type PicoCoordenada, ZOOM_RADAR_RAINVIEWER } from "./tipos_clima.ts";
import { RegistroSaudeFontes } from "./saude_fontes.ts";

test(
  "Saúde das fontes: catálogo RainViewer fora do ar e tiles com falha ficam registrados em vez de engolidos",
  async () => {
    let modo: "catalogo_fora" | "tiles_falhando" = "catalogo_fora";
    const pngVazio = await gerarPngRgba256(() => [0, 0, 0, 0]);
    const servidor = http.createServer((req, res) => {
      const u = new URL(req.url ?? "/", "http://127.0.0.1");
      const base = `http://127.0.0.1:${(servidor.address() as { port: number }).port}`;
      if (u.pathname === "/public/weather-maps.json") {
        if (modo === "catalogo_fora") {
          res.writeHead(500).end();
          return;
        }
        res.writeHead(200, { "content-type": "application/json" });
        res.end(
          JSON.stringify({
            host: base,
            radar: { past: [{ time: 1795900000, path: "/v2/radar/agora" }] },
          }),
        );
        return;
      }
      if (u.pathname.startsWith("/v2/coverage/")) {
        res.writeHead(500).end();
        return;
      }
      if (u.pathname.startsWith("/v2/radar/agora/")) {
        const partes = u.pathname.split("/");
        // Falha determinística em metade dos tiles (tx par)
        if (Number(partes[6]) % 2 === 0) {
          res.writeHead(502).end();
          return;
        }
        res.writeHead(200, { "content-type": "image/png" });
        res.end(pngVazio);
        return;
      }
      if (u.pathname === "/v1/forecast") {
        const lats = (u.searchParams.get("latitude") ?? "").split(",");
        const payload = lats.map(() => ({
          current: {
            precipitation: 0,
            rain: 0,
            showers: 0,
            weather_code: 1,
            cloud_cover: 10,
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
    await new Promise<void>((resolve) => servidor.listen(0, "127.0.0.1", resolve));
    const base = `http://127.0.0.1:${(servidor.address() as { port: number }).port}`;
    const picos: PicoCoordenada[] = [
      { id: "cipo", latitude: -19.32, longitude: -43.61 },
    ];

    try {
      const saudeCatalogo = new RegistroSaudeFontes();
      await coletarTempestadesAoVivoContornosOpenMeteo(picos, {
        urlRainViewerMapas: `${base}/public/weather-maps.json`,
        urlOpenMeteoForecast: `${base}/v1/forecast`,
        saude: saudeCatalogo,
      });
      assert.equal(saudeCatalogo.possuiFalha("radar_rainviewer"), true);
      assert.equal(saudeCatalogo.paraJson()["open_meteo_malha"].status, "ok");

      modo = "tiles_falhando";
      const saudeTiles = new RegistroSaudeFontes();
      await coletarTempestadesAoVivoContornosOpenMeteo(picos, {
        urlRainViewerMapas: `${base}/public/weather-maps.json`,
        urlOpenMeteoForecast: `${base}/v1/forecast`,
        saude: saudeTiles,
      });
      const json = saudeTiles.paraJson();
      assert.equal(json["radar_rainviewer"].status, "parcial");
      assert.match(json["radar_rainviewer"].detalhe, /tiles de radar falharam/);
      assert.equal(json["cobertura_radar"].status, "falha");
    } finally {
      servidor.close();
    }
  },
);

function crc32(buf: Uint8Array): number {
  let c = 0xffffffff;
  for (let i = 0; i < buf.length; i++) {
    c ^= buf[i];
    for (let k = 0; k < 8; k++) {
      c = (c >>> 1) ^ (c & 1 ? 0xedb88320 : 0);
    }
  }
  return (c ^ 0xffffffff) >>> 0;
}

function chunkPng(tipo: string, dados: Uint8Array): Uint8Array {
  const out = new Uint8Array(12 + dados.length);
  const dv = new DataView(out.buffer);
  dv.setUint32(0, dados.length, false);
  for (let i = 0; i < 4; i++) out[4 + i] = tipo.charCodeAt(i);
  out.set(dados, 8);
  dv.setUint32(8 + dados.length, crc32(out.subarray(4, 8 + dados.length)), false);
  return out;
}

async function gerarPngRgba256(
  pintarPixel: (x: number, y: number) => [number, number, number, number],
): Promise<Uint8Array> {
  const bruto = new Uint8Array(256 * (1 + 256 * 4));
  let ptr = 0;
  for (let y = 0; y < 256; y++) {
    bruto[ptr++] = 0; // filtro None
    for (let x = 0; x < 256; x++) {
      const [r, g, b, a] = pintarPixel(x, y);
      bruto[ptr++] = r;
      bruto[ptr++] = g;
      bruto[ptr++] = b;
      bruto[ptr++] = a;
    }
  }
  const comprimido = new Uint8Array(
    await new Response(
      new Blob([bruto]).stream().pipeThrough(new CompressionStream("deflate")),
    ).arrayBuffer(),
  );
  const assinatura = new Uint8Array([137, 80, 78, 71, 13, 10, 26, 10]);
  const ihdr = new Uint8Array(13);
  const dv = new DataView(ihdr.buffer);
  dv.setUint32(0, 256, false);
  dv.setUint32(4, 256, false);
  ihdr[8] = 8;
  ihdr[9] = 6; // RGBA
  const cIhdr = chunkPng("IHDR", ihdr);
  const cIdat = chunkPng("IDAT", comprimido);
  const cIend = chunkPng("IEND", new Uint8Array(0));

  const total = assinatura.length + cIhdr.length + cIdat.length + cIend.length;
  const png = new Uint8Array(total);
  let off = 0;
  for (const parte of [assinatura, cIhdr, cIdat, cIend]) {
    png.set(parte, off);
    off += parte.length;
  }
  return png;
}

function lonLatParaPixelTile(lon: number, lat: number, zoom: number) {
  const escala = 256 * (1 << zoom);
  const px = ((lon + 180) / 360) * escala;
  const rad = (lat * Math.PI) / 180;
  const py =
    ((1 - Math.log(Math.tan(rad) + 1 / Math.cos(rad)) / Math.PI) * 0.5) *
    escala;
  return {
    tx: Math.floor(px / 256),
    ty: Math.floor(py / 256),
    lx: Math.floor(px) % 256,
    ly: Math.floor(py) % 256,
  };
}

test(
  "Radar-first z=7 (~1,1 km/px): célula real em Juiz de Fora permanece nítida e compacta sem inventar chuva em SP/BH/RJ",
  async () => {
    assert.equal(ZOOM_RADAR_RAINVIEWER, 7);
    const jfZ7 = lonLatParaPixelTile(-43.35, -21.76, 7);
    // No RainViewer /v2/coverage, alpha == 0 (transparente) = COBERTO por radar Doppler!
    const pngCoberto = await gerarPngRgba256(() => [0, 0, 0, 0]);
    const pngRadarVazio = await gerarPngRgba256(() => [0, 0, 0, 0]);
    const pngRadarJuizDeFora = await gerarPngRgba256((x, y) => {
      const dist = Math.hypot(x - jfZ7.lx, y - jfZ7.ly);
      // Célula localizada real apenas em Juiz de Fora (~10 km em z=7)
      if (dist <= 5.0) return [30, 90, 235, 235];
      return [0, 0, 0, 0];
    });

    const servidor = http.createServer((req, res) => {
      const u = new URL(req.url ?? "/", "http://127.0.0.1");
      if (u.pathname === "/public/weather-maps.json") {
        const base = `http://127.0.0.1:${(servidor.address() as { port: number }).port}`;
        res.writeHead(200, { "content-type": "application/json" });
        res.end(
          JSON.stringify({
            host: base,
            radar: { past: [{ time: 1795900000, path: "/v2/radar/agora" }] },
          }),
        );
        return;
      }
      if (u.pathname.startsWith("/v2/coverage/")) {
        res.writeHead(200, { "content-type": "image/png" });
        res.end(pngCoberto);
        return;
      }
      if (u.pathname.startsWith("/v2/radar/agora/")) {
        const partes = u.pathname.split("/");
        const z = Number(partes[5]);
        const tx = Number(partes[6]);
        const ty = Number(partes[7]);
        res.writeHead(200, { "content-type": "image/png" });
        res.end(
          z === 7 && tx === jfZ7.tx && ty === jfZ7.ty
            ? pngRadarJuizDeFora
            : pngRadarVazio,
        );
        return;
      }
      if (u.pathname === "/v1/forecast") {
        const lats = (u.searchParams.get("latitude") ?? "").split(",");
        // Simula o viés clássico de garoa convectiva NWP (0.9 mm/h espalhado em toda a região SE!)
        const payload = lats.map(() => ({
          current: {
            precipitation: 0.9,
            rain: 0.9,
            showers: 0.4,
            weather_code: 61,
            cloud_cover: 90,
            wind_speed_10m: 18,
            wind_direction_10m: 220,
          },
        }));
        res.writeHead(200, { "content-type": "application/json" });
        res.end(JSON.stringify(lats.length === 1 ? payload[0] : payload));
        return;
      }
      res.writeHead(404).end();
    });

    await new Promise<void>((resolve) => servidor.listen(0, "127.0.0.1", resolve));
    const porta = (servidor.address() as { port: number }).port;
    const base = `http://127.0.0.1:${porta}`;

    try {
      const picos: PicoCoordenada[] = [
        { id: "bh_cipo", latitude: -19.92, longitude: -43.94 },
        { id: "jf_mantiqueira", latitude: -21.76, longitude: -43.35 },
      ];
      const bolhas = await coletarTempestadesAoVivoContornosOpenMeteo(picos, {
        urlRainViewerMapas: `${base}/public/weather-maps.json`,
        urlOpenMeteoForecast: `${base}/v1/forecast`,
      });

      assert.equal(
        bolhas.length,
        1,
        `Esperava apenas a célula real de Juiz de Fora, mas recebeu ${bolhas.length} bolhas`,
      );
      assert.ok(Math.abs(bolhas[0].lat - -21.76) < 0.25);
      assert.ok(Math.abs(bolhas[0].lon - -43.35) < 0.25);
      const areaCelulaJf = Math.abs(
        calcularAreaAssinada(bolhas[0].contorno_externo),
      );
      assert.ok(
        areaCelulaJf < 0.055,
        `Célula de Juiz de Fora ficou inflada (${areaCelulaJf.toFixed(4)} deg²); malha precisa ser fina!`,
      );

      // São Paulo (-46.63, -23.55) e Belo Horizonte (-43.94, -19.92) NÃO podem estar cobertos pela bolha!
      assert.equal(
        pontoEmPoligono(-46.63, -23.55, bolhas[0].contorno_externo),
        false,
      );
      assert.equal(
        pontoEmPoligono(-43.94, -19.92, bolhas[0].contorno_externo),
        false,
      );
    } finally {
      servidor.close();
    }
  },
);

test(
  "Zona cega sem cobertura de radar (alpha == 255): rejeita garoa/nublado NWP e só aceita chuva convectiva confirmada por weather_code >= 51",
  async () => {
    // No RainViewer /v2/coverage, alpha == 255 (máscara escura) = ZONA CEGA / OCEANO sem radar!
    const pngSemCobertura = await gerarPngRgba256(() => [0, 0, 0, 255]);
    const pngRadarVazio = await gerarPngRgba256(() => [0, 0, 0, 0]);
    let modoMeteo: "nublado_garoa_falsa" | "tempestade_real_zona_cega" =
      "nublado_garoa_falsa";

    const servidor = http.createServer((req, res) => {
      const u = new URL(req.url ?? "/", "http://127.0.0.1");
      const base = `http://127.0.0.1:${(servidor.address() as { port: number }).port}`;
      if (u.pathname === "/public/weather-maps.json") {
        res.writeHead(200, { "content-type": "application/json" });
        res.end(
          JSON.stringify({
            host: base,
            radar: { past: [{ time: 1795900000, path: "/v2/radar/agora" }] },
          }),
        );
        return;
      }
      if (u.pathname.startsWith("/v2/coverage/")) {
        res.writeHead(200, { "content-type": "image/png" });
        res.end(pngSemCobertura);
        return;
      }
      if (u.pathname.startsWith("/v2/radar/agora/")) {
        res.writeHead(200, { "content-type": "image/png" });
        res.end(pngRadarVazio);
        return;
      }
      if (u.pathname === "/v1/forecast") {
        const lats = (u.searchParams.get("latitude") ?? "").split(",").map(Number);
        const lons = (u.searchParams.get("longitude") ?? "").split(",").map(Number);
        const payload = lats.map((lat, idx) => {
          const lon = lons[idx];
          if (modoMeteo === "nublado_garoa_falsa") {
            return {
              current: {
                precipitation: 0.45,
                rain: 0.45,
                showers: 0,
                weather_code: 3, // encoberto sem chuva real
                cloud_cover: 85,
                wind_speed_10m: 14,
                wind_direction_10m: 90,
              },
            };
          }
          const pertoDiamantina = Math.hypot(lat - -18.24, lon - -43.6) < 0.45;
          return {
            current: {
              precipitation: pertoDiamantina ? 3.4 : 0,
              rain: pertoDiamantina ? 3.4 : 0,
              showers: 0,
              weather_code: pertoDiamantina ? 95 : 1,
              cloud_cover: pertoDiamantina ? 92 : 20,
              wind_speed_10m: 22,
              wind_direction_10m: 180,
            },
          };
        });
        res.writeHead(200, { "content-type": "application/json" });
        res.end(JSON.stringify(lats.length === 1 ? payload[0] : payload));
        return;
      }
      res.writeHead(404).end();
    });

    await new Promise<void>((resolve) => servidor.listen(0, "127.0.0.1", resolve));
    const porta = (servidor.address() as { port: number }).port;
    const base = `http://127.0.0.1:${porta}`;

    try {
      const picos: PicoCoordenada[] = [
        { id: "diamantina", latitude: -18.24, longitude: -43.6 },
      ];
      const bolhasFalsas = await coletarTempestadesAoVivoContornosOpenMeteo(
        picos,
        {
          urlRainViewerMapas: `${base}/public/weather-maps.json`,
          urlOpenMeteoForecast: `${base}/v1/forecast`,
        },
      );
      assert.equal(bolhasFalsas.length, 0);

      modoMeteo = "tempestade_real_zona_cega";
      const bolhasReais = await coletarTempestadesAoVivoContornosOpenMeteo(
        picos,
        {
          urlRainViewerMapas: `${base}/public/weather-maps.json`,
          urlOpenMeteoForecast: `${base}/v1/forecast`,
        },
      );
      assert.equal(bolhasReais.length, 1);
      assert.ok(bolhasReais[0].intensidade_mm_h >= 2.0);
    } finally {
      servidor.close();
    }
  },
);

test(
  "Histórico 5 dias por pico: descarta condensação NWP sem código WMO de chuva (6x 0,25 mm em céu nublado) e registra chuva real",
  async () => {
    const servidor = http.createServer((req, res) => {
      const u = new URL(req.url ?? "/", "http://127.0.0.1");
      if (u.pathname === "/v1/forecast") {
        res.writeHead(200, { "content-type": "application/json" });
        res.end(
          JSON.stringify([
            {
              current: { time: "2026-11-30T18:00" },
              hourly: {
                time: [
                  "2026-11-29T12:00",
                  "2026-11-29T13:00",
                  "2026-11-29T14:00",
                  "2026-11-29T15:00",
                  "2026-11-29T16:00",
                  "2026-11-29T17:00",
                ],
                // 6 horas de 0,25 mm/h = 1,5 mm de viés de condensação NWP em tarde nublada (weather_code = 3)
                precipitation: [0.25, 0.25, 0.25, 0.25, 0.25, 0.25],
                weather_code: [3, 3, 3, 3, 3, 3],
              },
            },
            {
              current: { time: "2026-11-30T18:00" },
              hourly: {
                time: [
                  "2026-11-29T15:00",
                  "2026-11-29T16:00",
                ],
                precipitation: [2.4, 1.8],
                weather_code: [61, 80],
              },
            },
          ]),
        );
        return;
      }
      res.writeHead(404).end();
    });

    await new Promise<void>((resolve) => servidor.listen(0, "127.0.0.1", resolve));
    const porta = (servidor.address() as { port: number }).port;

    try {
      const chuvaPorPico = await coletarHistoricoChuvaPicosOpenMeteo(
        [
          { id: "ferros_seco_nublado", latitude: -19.23, longitude: -43.02 },
          { id: "cipo_chuva_real", latitude: -19.34, longitude: -43.62 },
        ],
        `http://127.0.0.1:${porta}/v1/forecast`,
      );
      assert.equal(
        chuvaPorPico["ferros_seco_nublado"],
        undefined,
        "Não deve marcar pico como molhado por 6x 0,25 mm de condensação NWP em céu nublado (WMO 3)",
      );
      assert.equal(chuvaPorPico["cipo_chuva_real"]?.length, 1);
      assert.equal(chuvaPorPico["cipo_chuva_real"]?.[0].mm, 4.2);
    } finally {
      servidor.close();
    }
  },
);

test(
  "Fusão radar -> pico e deduplicação de incêndios GOES/VIIRS: grava chuva de radar local no pico e elimina inflação de FRP por varreduras repetidas",
  () => {
    const picos: PicoCoordenada[] = [
      { id: "cipo_local", latitude: -19.32, longitude: -43.61 },
    ];
    const associado = associarPicosAsTempestadesAtivas(
      picos,
      {},
      [
        {
          id: "tempestade_1",
          lat: -19.32,
          lon: -43.61,
          intensidade_mm_h: 4.8,
          vento_rumo_graus: 180,
          vento_kmh: 20,
          contorno_externo: [
            [-43.75, -19.45],
            [-43.45, -19.45],
            [-43.45, -19.20],
            [-43.75, -19.20],
          ],
        },
      ],
      "2026-12-01",
    );
    assert.equal(associado["cipo_local"]?.length, 1);
    assert.equal(associado["cipo_local"]?.[0].bolha_id, "tempestade_1");
    assert.ok((associado["cipo_local"]?.[0].mm ?? 0) >= 2.0);

    const csvInpe = [
      "lat,lon,frp,satelite,confidence,id_area_industrial,precipitacao,risco_fogo",
      // Reflexo solar fraco isolado do GOES-19 (4km, < 8 MW) -> deve ser descartado
      "-19.5000,-43.8000,4.2,GOES-19,80,0,0.0,0.8",
      // 3 varreduras repetidas de 10 min do GOES-19 sobre o MESMO incêndio intenso -> não pode somar 3x 80 = 240 MW!
      "-19.3100,-43.6000,78.0,GOES-19,90,0,0.0,0.9",
      "-19.3108,-43.6005,84.0,GOES-19,90,0,0.0,0.9",
      "-19.3102,-43.5998,81.0,GOES-19,90,0,0.0,0.9",
      // Foco polar de alta resolução NASA VIIRS 375m (NPP-375) de 5.5 MW -> preservado!
      "-19.4200,-43.7100,5.5,NPP-375,nominal,0,0.0,0.9",
    ].join("\n");

    const focos = extrairFocosDeCsv(
      csvInpe,
      "lat",
      "lon",
      "frp",
      "INPE_NASA_VIIRS",
    );
    assert.equal(focos.length, 2, "Deve restar apenas 1 célula deduplicada GOES + 1 foco polar VIIRS");
    const somaFrp = focos.reduce((acc, f) => acc + f.frpMw, 0);
    assert.equal(somaFrp, 89.5);
  },
);
