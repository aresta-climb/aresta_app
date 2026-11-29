// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import assert from "node:assert/strict";
import http from "node:http";
import test from "node:test";
import { pontoEmPoligono } from "./geometria_contornos.ts";
import { coletarTempestadesAoVivoContornosOpenMeteo } from "./tempestades_open_meteo.ts";
import type { PicoCoordenada } from "./tipos_clima.ts";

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
  "Radar-first: dentro da cobertura de radar, Open-Meteo não inventa chuva sobre SP/BH/RJ quando só Juiz de Fora tem eco real",
  async () => {
    const jfZ6 = lonLatParaPixelTile(-43.35, -21.76, 6);
    const pngCoberto = await gerarPngRgba256(() => [0, 0, 0, 255]);
    const pngRadarVazio = await gerarPngRgba256(() => [0, 0, 0, 0]);
    const pngRadarJuizDeFora = await gerarPngRgba256((x, y) => {
      const dist = Math.hypot(x - jfZ6.lx, y - jfZ6.ly);
      // Célula localizada real apenas em Juiz de Fora (~15 km)
      if (dist <= 3.2) return [30, 90, 235, 235];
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
        const tx = Number(partes[6]);
        const ty = Number(partes[7]);
        res.writeHead(200, { "content-type": "image/png" });
        res.end(
          tx === jfZ6.tx && ty === jfZ6.ty ? pngRadarJuizDeFora : pngRadarVazio,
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
      assert.ok(Math.abs(bolhas[0].lat - -21.76) < 0.45);
      assert.ok(Math.abs(bolhas[0].lon - -43.35) < 0.45);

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
  "Zona cega sem cobertura de radar: rejeita garoa/nublado NWP e só aceita chuva convectiva confirmada por weather_code >= 51",
  async () => {
    const pngSemCobertura = await gerarPngRgba256(() => [255, 255, 255, 0]);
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
