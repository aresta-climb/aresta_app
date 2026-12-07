// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import {
  type RegiaoSinotica,
  URL_RAINVIEWER_MAPAS,
  ZOOM_MASCARA_COBERTURA_RADAR,
  ZOOM_RADAR_RAINVIEWER,
} from "./tipos_clima.ts";
import type { RegistroSaudeFontes } from "./saude_fontes.ts";

/** Metadados do mosaico global de radar meteorológico em tempo real (`RainViewer`). */
export interface MetadadosRadarAoVivo {
  host: string;
  caminhoQuadroAtual: string;
}

/** Mosaico regional decodificado de refletividade (`mm/h`) e máscara física de alcance de radares Doppler. */
export interface MosaicoRadarRegiao {
  zoom: number;
  zoomCobertura: number;
  tilesMmHora: Map<string, Float32Array>;
  tilesCoberturaAlfa: Map<string, Uint8Array>;
}

/** Amostra pontual combinando a taxa real de radar (`mm/h`) e se o ponto está sob alcance físico de radar Doppler. */
export interface AmostraRadarComCobertura {
  mmHora: number;
  cobertoPorRadar: boolean;
  /**
   * Verdadeiro quando o ponto está bem no interior do alcance do radar (`>= 38 km` longe da borda cega),
   * onde o feixe passa baixo e enxerga chuva rasa; falso na franja externa (`~215–250 km`, como BH em relação a Três Marias),
   * onde a curvatura da Terra eleva o feixe acima de `~4,8 km` de altitude.
   */
  coberturaBaixaAltitude: boolean;
}

/**
 * Consulta o catálogo público `weather-maps.json` do RainViewer para obter o quadro mais recente
 * do composto global de radares meteorológicos (atualizado a cada 10 min).
 */
export async function carregarMetadadosRadarRainViewer(
  urlMapas: string = URL_RAINVIEWER_MAPAS,
  saude?: RegistroSaudeFontes,
): Promise<MetadadosRadarAoVivo | null> {
  try {
    const resp = await fetch(urlMapas, {
      headers: { "User-Agent": "ArestaSupabaseClimaSync/2.4" },
    });
    if (!resp.ok) throw new Error(`Catálogo RainViewer HTTP ${resp.status}`);
    const json = await resp.json();
    const host = String(json?.host ?? "").replace(/\/+$/, "");
    const quadrosPassados = Array.isArray(json?.radar?.past)
      ? json.radar.past
      : [];
    if (!host || quadrosPassados.length === 0) {
      throw new Error("Catálogo RainViewer sem quadros de radar");
    }
    const ultimo = quadrosPassados[quadrosPassados.length - 1];
    const caminho = String(ultimo?.path ?? "");
    if (!caminho) throw new Error("Quadro de radar sem caminho");
    return { host, caminhoQuadroAtual: caminho };
  } catch (erro) {
    saude?.registrarFalha("radar_rainviewer", erro);
    console.warn(
      `[sincronizar-clima-picos] Radar RainViewer indisponível (${erro}); falha registrada em saude_fontes.`,
    );
    return null;
  }
}

/**
 * Baixa e decodifica com concorrência controlada os tiles de refletividade `z=7` (`~1,1 km/px`)
 * e a máscara leve `z=5` de cobertura física das estações de radar (`DECEA/REDEMET` + `CEMADEN`).
 */
export async function carregarMosaicoRadarRegiao(
  meta: MetadadosRadarAoVivo,
  regiao: RegiaoSinotica,
  cacheCompartilhado: Map<string, Float32Array>,
  cacheCoberturaCompartilhado: Map<string, Uint8Array> = new Map(),
  saude?: RegistroSaudeFontes,
): Promise<MosaicoRadarRegiao | null> {
  const z = ZOOM_RADAR_RAINVIEWER;
  const maxTile = (1 << z) - 1;
  const txMin = Math.max(0, Math.min(maxTile, lonParaTileX(regiao.minLon, z)));
  const txMax = Math.max(0, Math.min(maxTile, lonParaTileX(regiao.maxLon, z)));
  const tyMin = Math.max(0, Math.min(maxTile, latParaTileY(regiao.maxLat, z)));
  const tyMax = Math.max(0, Math.min(maxTile, latParaTileY(regiao.minLat, z)));

  const chavesRadarPendentes: Array<{ chave: string; tx: number; ty: number }> =
    [];
  for (let ty = tyMin; ty <= tyMax; ty++) {
    for (let tx = txMin; tx <= txMax; tx++) {
      const chave = `${z}/${tx}/${ty}`;
      if (!cacheCompartilhado.has(chave)) {
        chavesRadarPendentes.push({ chave, tx, ty });
      }
    }
  }

  const zCov = ZOOM_MASCARA_COBERTURA_RADAR;
  const maxCov = (1 << zCov) - 1;
  const cxMin = Math.max(0, Math.min(maxCov, lonParaTileX(regiao.minLon, zCov)));
  const cxMax = Math.max(0, Math.min(maxCov, lonParaTileX(regiao.maxLon, zCov)));
  const cyMin = Math.max(0, Math.min(maxCov, latParaTileY(regiao.maxLat, zCov)));
  const cyMax = Math.max(0, Math.min(maxCov, latParaTileY(regiao.minLat, zCov)));

  const chavesCovPendentes: Array<{ chave: string; tx: number; ty: number }> = [];
  for (let ty = cyMin; ty <= cyMax; ty++) {
    for (let tx = cxMin; tx <= cxMax; tx++) {
      const chave = `${zCov}/${tx}/${ty}`;
      if (!cacheCoberturaCompartilhado.has(chave)) {
        chavesCovPendentes.push({ chave, tx, ty });
      }
    }
  }

  let falhasRadar = 0;
  let falhasCobertura = 0;
  const tarefasDownload: Array<() => Promise<void>> = [
    ...chavesRadarPendentes.map(({ chave, tx, ty }) => async () => {
      try {
        const url = `${meta.host}${meta.caminhoQuadroAtual}/256/${z}/${tx}/${ty}/2/1_0.png`;
        const resp = await fetch(url, {
          headers: { "User-Agent": "ArestaSupabaseClimaSync/2.4" },
        });
        if (!resp.ok) throw new Error(`HTTP ${resp.status}`);
        const bytes = new Uint8Array(await resp.arrayBuffer());
        const gradeMm = await decodificarPngRadarParaMmHora(bytes);
        cacheCompartilhado.set(chave, gradeMm);
      } catch (_) {
        // Tile ausente vira "sem dado" (não "seco") na amostragem; a falha é contabilizada abaixo
        falhasRadar++;
      }
    }),
    ...chavesCovPendentes.map(({ chave, tx, ty }) => async () => {
      try {
        const url = `${meta.host}/v2/coverage/0/256/${zCov}/${tx}/${ty}/0/0_0.png`;
        const resp = await fetch(url, {
          headers: { "User-Agent": "ArestaSupabaseClimaSync/2.4" },
        });
        if (!resp.ok) throw new Error(`HTTP ${resp.status}`);
        const bytes = new Uint8Array(await resp.arrayBuffer());
        const alfa = await decodificarPngMascaraAlfa256(bytes);
        if (!alfa) throw new Error("PNG de cobertura inválido");
        cacheCoberturaCompartilhado.set(chave, alfa);
      } catch (_) {
        falhasCobertura++;
      }
    }),
  ];

  let idxTarefa = 0;
  await Promise.all(
    Array.from({ length: Math.min(12, tarefasDownload.length) }, async () => {
      while (idxTarefa < tarefasDownload.length) {
        const executar = tarefasDownload[idxTarefa++];
        await executar();
      }
    }),
  );

  const totalRadar = chavesRadarPendentes.length;
  if (totalRadar > 0) {
    if (falhasRadar === 0) {
      saude?.registrarSucesso("radar_rainviewer", `${totalRadar} tiles z=${z}`);
    } else if (falhasRadar < totalRadar) {
      saude?.registrarParcial(
        "radar_rainviewer",
        `${falhasRadar} de ${totalRadar} tiles de radar falharam`,
      );
    } else {
      saude?.registrarFalha(
        "radar_rainviewer",
        `todos os ${totalRadar} tiles de radar falharam`,
      );
    }
  }
  const totalCobertura = chavesCovPendentes.length;
  if (totalCobertura > 0) {
    if (falhasCobertura === 0) {
      saude?.registrarSucesso("cobertura_radar", `${totalCobertura} tiles z=${zCov}`);
    } else if (falhasCobertura < totalCobertura) {
      saude?.registrarParcial(
        "cobertura_radar",
        `${falhasCobertura} de ${totalCobertura} tiles de cobertura falharam`,
      );
    } else {
      saude?.registrarFalha(
        "cobertura_radar",
        `todos os ${totalCobertura} tiles de cobertura falharam`,
      );
    }
  }

  if (cacheCompartilhado.size === 0) return null;
  return {
    zoom: z,
    zoomCobertura: zCov,
    tilesMmHora: cacheCompartilhado,
    tilesCoberturaAlfa: cacheCoberturaCompartilhado,
  };
}

/**
 * Amostra a refletividade real (`mm/h`) sem dilatar bordas secas e informa se `(latCentro, lonCentro)`
 * está coberto por radar Doppler terrestre (`alfa < 90` transparente na máscara `v2/coverage`;
 * `alfa >= 90` representa a máscara escura pintada sobre zonas cegas e oceanos sem radar).
 */
export function amostrarRadarComCobertura(
  mosaico: MosaicoRadarRegiao,
  latCentro: number,
  lonCentro: number,
  meioPassoLat: number,
  meioPassoLon: number,
): AmostraRadarComCobertura {
  const cobertoPorRadar =
    lerCoberturaRadar(mosaico, latCentro, lonCentro) &&
    possuiTileRadar(mosaico, latCentro, lonCentro);
  const deltaBorda = 0.34;
  const coberturaBaixaAltitude =
    cobertoPorRadar &&
    lerCoberturaRadar(mosaico, latCentro + deltaBorda, lonCentro) &&
    lerCoberturaRadar(mosaico, latCentro - deltaBorda, lonCentro) &&
    lerCoberturaRadar(mosaico, latCentro, lonCentro + deltaBorda) &&
    lerCoberturaRadar(mosaico, latCentro, lonCentro - deltaBorda);

  let pico = 0;
  let soma = 0;
  let totalAmostras = 0;

  for (let sy = -1; sy <= 1; sy++) {
    const lat = Math.max(-85, Math.min(85, latCentro + sy * meioPassoLat * 0.42));
    for (let sx = -1; sx <= 1; sx++) {
      const lon = lonCentro + sx * meioPassoLon * 0.42;
      const val = lerPixelRadarMmHora(mosaico, lat, lon);
      if (val > pico) pico = val;
      soma += val;
      totalAmostras++;
    }
  }

  if (pico < 0.35) {
    return { mmHora: 0, cobertoPorRadar, coberturaBaixaAltitude };
  }
  const media = soma / Math.max(1, totalAmostras);
  return {
    mmHora: pico * 0.55 + media * 0.45,
    cobertoPorRadar,
    coberturaBaixaAltitude,
  };
}

function lerCoberturaRadar(
  mosaico: MosaicoRadarRegiao,
  lat: number,
  lon: number,
): boolean {
  if (mosaico.tilesCoberturaAlfa.size === 0) return false;
  const z = mosaico.zoomCobertura;
  const escalaMundo = 256 * (1 << z);
  const pxGlobal = ((lon + 180) / 360) * escalaMundo;
  const latRad = (lat * Math.PI) / 180;
  const pyGlobal =
    ((1 - Math.log(Math.tan(latRad) + 1 / Math.cos(latRad)) / Math.PI) * 0.5) *
    escalaMundo;

  const maxTile = (1 << z) - 1;
  const tx = Math.max(0, Math.min(maxTile, Math.floor(pxGlobal / 256)));
  const ty = Math.max(0, Math.min(maxTile, Math.floor(pyGlobal / 256)));
  const tile = mosaico.tilesCoberturaAlfa.get(`${z}/${tx}/${ty}`);
  if (!tile) return false;

  const lx = Math.max(0, Math.min(255, Math.floor(pxGlobal - tx * 256)));
  const ly = Math.max(0, Math.min(255, Math.floor(pyGlobal - ty * 256)));
  return tile[ly * 256 + lx] < 90;
}

/**
 * Indica se o tile de radar que contém o ponto foi baixado com sucesso. Sem ele, o ponto não pode
 * ser declarado "seco pelo radar" — ausência de dado não é ausência de chuva.
 */
function possuiTileRadar(
  mosaico: MosaicoRadarRegiao,
  lat: number,
  lon: number,
): boolean {
  const escalaMundo = 256 * (1 << mosaico.zoom);
  const pxGlobal = ((lon + 180) / 360) * escalaMundo;
  const latRad = (lat * Math.PI) / 180;
  const pyGlobal =
    ((1 - Math.log(Math.tan(latRad) + 1 / Math.cos(latRad)) / Math.PI) * 0.5) *
    escalaMundo;
  const maxTile = (1 << mosaico.zoom) - 1;
  const tx = Math.max(0, Math.min(maxTile, Math.floor(pxGlobal / 256)));
  const ty = Math.max(0, Math.min(maxTile, Math.floor(pyGlobal / 256)));
  return mosaico.tilesMmHora.has(`${mosaico.zoom}/${tx}/${ty}`);
}

function lerPixelRadarMmHora(
  mosaico: MosaicoRadarRegiao,
  lat: number,
  lon: number,
): number {
  const escalaMundo = 256 * (1 << mosaico.zoom);
  const pxGlobal = ((lon + 180) / 360) * escalaMundo;
  const latRad = (lat * Math.PI) / 180;
  const pyGlobal =
    ((1 - Math.log(Math.tan(latRad) + 1 / Math.cos(latRad)) / Math.PI) * 0.5) *
    escalaMundo;

  const maxTile = (1 << mosaico.zoom) - 1;
  const tx = Math.max(0, Math.min(maxTile, Math.floor(pxGlobal / 256)));
  const ty = Math.max(0, Math.min(maxTile, Math.floor(pyGlobal / 256)));
  const tile = mosaico.tilesMmHora.get(`${mosaico.zoom}/${tx}/${ty}`);
  if (!tile) return 0;

  const lx = Math.max(0, Math.min(255, Math.floor(pxGlobal - tx * 256)));
  const ly = Math.max(0, Math.min(255, Math.floor(pyGlobal - ty * 256)));
  return tile[ly * 256 + lx];
}

function lonParaTileX(lon: number, zoom: number): number {
  return Math.floor(((lon + 180) / 360) * (1 << zoom));
}

function latParaTileY(lat: number, zoom: number): number {
  const rad = (Math.max(-85, Math.min(85, lat)) * Math.PI) / 180;
  return Math.floor(
    ((1 - Math.log(Math.tan(rad) + 1 / Math.cos(rad)) / Math.PI) * 0.5) *
      (1 << zoom),
  );
}

interface ImagemPngRgba256 {
  rgba: Uint8Array;
}

async function decodificarPngBrutoRgba256(
  bytesPng: Uint8Array,
): Promise<ImagemPngRgba256 | null> {
  if (
    bytesPng.length < 33 ||
    bytesPng[0] !== 0x89 ||
    bytesPng[1] !== 0x50 ||
    bytesPng[2] !== 0x4e ||
    bytesPng[3] !== 0x47
  ) {
    return null;
  }

  const view = new DataView(
    bytesPng.buffer,
    bytesPng.byteOffset,
    bytesPng.byteLength,
  );
  let offset = 8;
  let largura = 0;
  let altura = 0;
  let bits = 8;
  let tipoCor = 6;
  let paletaRgb: Uint8Array | null = null;
  let paletaAlfa: Uint8Array | null = null;
  const pedacosIdat: Uint8Array[] = [];
  let totalIdat = 0;

  while (offset + 8 <= bytesPng.length) {
    const tam = view.getUint32(offset, false);
    const tipo = String.fromCharCode(
      bytesPng[offset + 4],
      bytesPng[offset + 5],
      bytesPng[offset + 6],
      bytesPng[offset + 7],
    );
    const dadosIni = offset + 8;
    if (dadosIni + tam + 4 > bytesPng.length) break;

    if (tipo === "IHDR") {
      largura = view.getUint32(dadosIni, false);
      altura = view.getUint32(dadosIni + 4, false);
      bits = bytesPng[dadosIni + 8];
      tipoCor = bytesPng[dadosIni + 9];
    } else if (tipo === "PLTE") {
      paletaRgb = bytesPng.subarray(dadosIni, dadosIni + tam);
    } else if (tipo === "tRNS") {
      paletaAlfa = bytesPng.subarray(dadosIni, dadosIni + tam);
    } else if (tipo === "IDAT") {
      const fatia = bytesPng.subarray(dadosIni, dadosIni + tam);
      pedacosIdat.push(fatia);
      totalIdat += fatia.length;
    } else if (tipo === "IEND") {
      break;
    }
    offset = dadosIni + tam + 4;
  }

  if (largura !== 256 || altura !== 256 || totalIdat === 0) {
    return null;
  }

  const idatUnido = new Uint8Array(totalIdat);
  let cursor = 0;
  for (const p of pedacosIdat) {
    idatUnido.set(p, cursor);
    cursor += p.length;
  }

  const descomprimido = new Uint8Array(
    await new Response(
      new Blob([idatUnido])
        .stream()
        .pipeThrough(new DecompressionStream("deflate")),
    ).arrayBuffer(),
  );

  const canaisPorPixel =
    tipoCor === 6 ? 4 : tipoCor === 2 ? 3 : tipoCor === 4 ? 2 : 1;
  const bitsPorPixel = canaisPorPixel * bits;
  const bppFiltro = Math.max(1, Math.ceil(bitsPorPixel / 8));
  const stride = Math.ceil((largura * bitsPorPixel) / 8);
  const linhaAtual = new Uint8Array(stride);
  const linhaAnterior = new Uint8Array(stride);
  const rgba = new Uint8Array(largura * altura * 4);

  const paeth = (a: number, b: number, c: number): number => {
    const p = a + b - c;
    const pa = Math.abs(p - a);
    const pb = Math.abs(p - b);
    const pc = Math.abs(p - c);
    if (pa <= pb && pa <= pc) return a;
    if (pb <= pc) return b;
    return c;
  };

  let src = 0;
  for (let y = 0; y < altura; y++) {
    if (src >= descomprimido.length) break;
    const filtro = descomprimido[src++];
    for (let i = 0; i < stride; i++) {
      const bruto = descomprimido[src++] ?? 0;
      const esq = i >= bppFiltro ? linhaAtual[i - bppFiltro] : 0;
      const cima = linhaAnterior[i];
      const diag = i >= bppFiltro ? linhaAnterior[i - bppFiltro] : 0;
      let rec = bruto;
      if (filtro === 1) rec = (bruto + esq) & 0xff;
      else if (filtro === 2) rec = (bruto + cima) & 0xff;
      else if (filtro === 3) rec = (bruto + ((esq + cima) >> 1)) & 0xff;
      else if (filtro === 4) rec = (bruto + paeth(esq, cima, diag)) & 0xff;
      linhaAtual[i] = rec;
    }

    for (let x = 0; x < largura; x++) {
      let r = 0,
        g = 0,
        b = 0,
        a = 255;
      if (tipoCor === 6 && bits === 8) {
        const idx = x * 4;
        r = linhaAtual[idx];
        g = linhaAtual[idx + 1];
        b = linhaAtual[idx + 2];
        a = linhaAtual[idx + 3];
      } else if (tipoCor === 2 && bits === 8) {
        const idx = x * 3;
        r = linhaAtual[idx];
        g = linhaAtual[idx + 1];
        b = linhaAtual[idx + 2];
      } else if (tipoCor === 4 && bits === 8) {
        const idx = x * 2;
        r = g = b = linhaAtual[idx];
        a = linhaAtual[idx + 1];
      } else if (tipoCor === 3 && paletaRgb) {
        const pixelsPorByte = 8 / bits;
        const byteIdx = Math.floor(x / pixelsPorByte);
        const shift = (pixelsPorByte - 1 - (x % pixelsPorByte)) * bits;
        const mascara = (1 << bits) - 1;
        const indicePaleta = (linhaAtual[byteIdx] >> shift) & mascara;
        r = paletaRgb[indicePaleta * 3] ?? 0;
        g = paletaRgb[indicePaleta * 3 + 1] ?? 0;
        b = paletaRgb[indicePaleta * 3 + 2] ?? 0;
        a =
          paletaAlfa && indicePaleta < paletaAlfa.length
            ? paletaAlfa[indicePaleta]
            : 255;
      } else if (tipoCor === 0 && bits === 8) {
        r = g = b = linhaAtual[x];
      }
      const dst = (y * largura + x) * 4;
      rgba[dst] = r;
      rgba[dst + 1] = g;
      rgba[dst + 2] = b;
      rgba[dst + 3] = a;
    }
    linhaAnterior.set(linhaAtual);
  }
  return { rgba };
}

/** Decodifica o canal alfa `256x256` da máscara `v2/coverage` (`>= 90` = coberto por radar). */
export async function decodificarPngMascaraAlfa256(
  bytesPng: Uint8Array,
): Promise<Uint8Array | null> {
  const img = await decodificarPngBrutoRgba256(bytesPng);
  if (!img) return null;
  const alfa = new Uint8Array(256 * 256);
  for (let i = 0; i < 256 * 256; i++) {
    alfa[i] = img.rgba[i * 4 + 3];
  }
  return alfa;
}

/** Decodifica PNG `256x256` convertendo a escala cromática Universal Blue (`color=2`) em `mm/h`. */
export async function decodificarPngRadarParaMmHora(
  bytesPng: Uint8Array,
): Promise<Float32Array> {
  const resultadoVazio = new Float32Array(256 * 256);
  const img = await decodificarPngBrutoRgba256(bytesPng);
  if (!img) return resultadoVazio;

  for (let i = 0; i < 256 * 256; i++) {
    const idx = i * 4;
    resultadoVazio[i] = converterUniversalBlueParaMmHora(
      img.rgba[idx],
      img.rgba[idx + 1],
      img.rgba[idx + 2],
      img.rgba[idx + 3],
    );
  }
  return resultadoVazio;
}

/** Converte um pixel RGBA da paleta Universal Blue (`RainViewer color=2`) em taxa `mm/h`, descartando névoa fraca (`a < 52`). */
function converterUniversalBlueParaMmHora(
  r: number,
  g: number,
  b: number,
  a: number,
): number {
  if (a < 52) return 0;
  const sat = Math.max(r, g, b) - Math.min(r, g, b);
  if (sat < 14 && r > 185 && g > 185 && b > 185) return 0;

  // Núcleos severos convectivos (amarelo, laranja, vermelho, magenta: dBZ >= 40)
  if (r > b + 16 && r >= 150) {
    return 5.5 + Math.min(9.0, ((r - b) / 140) * 6.5);
  }

  // Chuva moderada a forte em azul royal / cobalto profundo (dBZ 26..39)
  const dominanciaAzul = b - Math.min(r, g);
  if (b >= 135 && dominanciaAzul >= 48) {
    const tForte = Math.min(1, (dominanciaAzul - 48) / 140);
    return 1.65 + tForte * 3.4;
  }

  // Chuva leve real (dBZ 18..25)
  const pesoAlfa = Math.min(1, (a - 52) / 180);
  return 0.45 + pesoAlfa * 1.1;
}
