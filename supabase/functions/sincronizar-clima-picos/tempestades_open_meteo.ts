// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import {
  agruparRegioesSinoticas,
  arredondar,
  calcularAreaAssinada,
  calcularCentroideAnel,
  extrairContornosMarchingSquares,
  pontoEmPoligono,
  simplificarAnelUniforme,
  suavizarChaikin,
} from "./geometria_contornos.ts";
import {
  amostrarRadarComCobertura,
  carregarMetadadosRadarRainViewer,
  carregarMosaicoRadarRegiao,
} from "./radar_chuva_rainviewer.ts";
import {
  type BolhaChuvaJson,
  type EventoChuvaJson,
  LIMIAR_FRENTE_AO_VIVO_MM_H,
  LIMIAR_NUCLEO_EXTREMO_MM_H,
  LIMIAR_NUCLEO_FORTE_MM_H,
  type ParLonLat,
  type PicoCoordenada,
  URL_OPEN_METEO_FORECAST,
  URL_RAINVIEWER_MAPAS,
} from "./tipos_clima.ts";
import type { RegistroSaudeFontes } from "./saude_fontes.ts";

interface AmostraGradeClima {
  mmHora: number;
  tempestadeSeveraMmHora: number;
  ventoWx: number;
  ventoWy: number;
}

export interface OpcoesColetaTempestades {
  urlRainViewerMapas?: string;
  urlOpenMeteoForecast?: string;
  /** Registro de saúde das fontes; falhas de radar e de malha ficam gravadas no snapshot. */
  saude?: RegistroSaudeFontes;
}

/**
 * Consulta o histórico horário observado dos últimos 5 dias até o instante civil local atual
 * (`timezone=auto`) de cada pico, descartando horas futuras e filtrando condensação de modelo NWP
 * em céu nublado sem código WMO de precipitação real (`weather_code < 51`).
 */
export async function coletarHistoricoChuvaPicosOpenMeteo(
  picos: PicoCoordenada[],
  urlOpenMeteo: string = URL_OPEN_METEO_FORECAST,
): Promise<Record<string, EventoChuvaJson[]>> {
  const tamanhoLote = 40;
  const chuvaPorPico: Record<string, EventoChuvaJson[]> = {};

  for (let ini = 0; ini < picos.length; ini += tamanhoLote) {
    const lote = picos.slice(ini, ini + tamanhoLote);
    const lats = lote.map((p) => p.latitude.toFixed(5)).join(",");
    const lons = lote.map((p) => p.longitude.toFixed(5)).join(",");
    const url = `${urlOpenMeteo}?latitude=${lats}&longitude=${lons}&hourly=precipitation,weather_code&current=precipitation&past_days=5&forecast_days=1&timezone=auto`;

    const resp = await fetch(url, {
      headers: { "User-Agent": "ArestaSupabaseClimaSync/2.3" },
    });
    if (!resp.ok) {
      throw new Error(`Open-Meteo (histórico) retornou HTTP ${resp.status}`);
    }
    const json = await resp.json();
    const entradas = Array.isArray(json) ? json : [json];
    if (entradas.length !== lote.length) {
      throw new Error(
        `Contagem Open-Meteo inesperada (${entradas.length} != ${lote.length}).`,
      );
    }

    for (let k = 0; k < lote.length; k++) {
      const entrada = entradas[k];
      const horaAtualLocal = String(entrada?.current?.time ?? "");
      const horas: string[] = entrada?.hourly?.time ?? [];
      const precipitacoes: Array<number | null> =
        entrada?.hourly?.precipitation ?? [];
      const codigosWmo: Array<number | null> =
        entrada?.hourly?.weather_code ?? [];

      const acumuladoPorDiaLocal = new Map<string, number>();
      const picoHoraPorDiaLocal = new Map<string, number>();
      for (let h = 0; h < horas.length; h++) {
        const carimboHora = horas[h];
        if (!carimboHora || carimboHora.length < 10) continue;
        if (horaAtualLocal.length >= 13 && carimboHora > horaAtualLocal) {
          continue;
        }
        const mm = Number(precipitacoes[h] ?? 0);
        if (!Number.isFinite(mm) || mm < 0.12) continue;
        const wmoBruto = codigosWmo[h];
        if (wmoBruto !== undefined && wmoBruto !== null) {
          const codigoWmo = Number(wmoBruto);
          if (Number.isFinite(codigoWmo) && codigoWmo < 51 && mm < 0.40) {
            continue;
          }
        }
        const diaLocal = carimboHora.slice(0, 10);
        acumuladoPorDiaLocal.set(
          diaLocal,
          (acumuladoPorDiaLocal.get(diaLocal) ?? 0) + mm,
        );
        const picoAnt = picoHoraPorDiaLocal.get(diaLocal) ?? 0;
        if (mm > picoAnt) picoHoraPorDiaLocal.set(diaLocal, mm);
      }

      const eventosValidos: EventoChuvaJson[] = [];
      for (const [dataLocal, somaMm] of acumuladoPorDiaLocal.entries()) {
        const picoHora = picoHoraPorDiaLocal.get(dataLocal) ?? 0;
        if (somaMm >= 1.6 || (somaMm >= 1.0 && picoHora >= 0.55)) {
          eventosValidos.push({
            data: dataLocal,
            mm: Math.round(somaMm * 10) / 10,
          });
        }
      }

      if (eventosValidos.length > 0) {
        chuvaPorPico[lote[k].id] = eventosValidos;
      }
    }
  }

  return chuvaPorPico;
}

/**
 * Extrai contornos precisos de chuva ao vivo priorizando o radar Doppler físico (`Radar-First`):
 * - Onde há alcance de radar terrestre (`DECEA/REDEMET` + `CEMADEN` via máscara `v2/coverage`),
 *   usa exclusivamente a refletividade real do radar (zeros do radar jamais são sobrescritos por garoa de modelo NWP).
 * - Apenas em zonas cegas sem cobertura de radar recorre ao `Open-Meteo`, exigindo precipitação
 *   convectiva confirmada (`weather_code >= 51`, `cloud_cover >= 65%` e `>= 0,65 mm/h`).
 */
export async function coletarTempestadesAoVivoContornosOpenMeteo(
  picos: PicoCoordenada[],
  opcoes: OpcoesColetaTempestades = {},
): Promise<BolhaChuvaJson[]> {
  const urlMapasRadar = opcoes.urlRainViewerMapas ?? URL_RAINVIEWER_MAPAS;
  const urlOpenMeteo = opcoes.urlOpenMeteoForecast ?? URL_OPEN_METEO_FORECAST;

  const regioes = agruparRegioesSinoticas(picos);
  const saude = opcoes.saude;
  const metadadosRadar = await carregarMetadadosRadarRainViewer(
    urlMapasRadar,
    saude,
  );
  const cacheTilesRadar = new Map<string, Float32Array>();
  const cacheCoberturaRadar = new Map<string, Uint8Array>();
  const candidatosGlobais: Array<{
    bolha: Omit<BolhaChuvaJson, "id">;
    relevancia: number;
  }> = [];

  for (const regiao of regioes) {
    const spanLat = regiao.maxLat - regiao.minLat;
    const spanLon = regiao.maxLon - regiao.minLon;

    // 1. Malha mesoescala Open-Meteo (~0,40° ≈ 44 km, até 24x24) para vento real 10m + fallback em zonas cegas
    const rowsMeteo = Math.max(10, Math.min(24, Math.round(spanLat / 0.40) + 1));
    const colsMeteo = Math.max(10, Math.min(24, Math.round(spanLon / 0.40) + 1));
    const passoLatMeteo = spanLat / (rowsMeteo - 1);
    const passoLonMeteo = spanLon / (colsMeteo - 1);

    const pontosMeteo: Array<{
      r: number;
      c: number;
      lat: number;
      lon: number;
    }> = [];
    for (let r = 0; r < rowsMeteo; r++) {
      const lat = regiao.minLat + r * passoLatMeteo;
      for (let c = 0; c < colsMeteo; c++) {
        pontosMeteo.push({
          r,
          c,
          lat,
          lon: regiao.minLon + c * passoLonMeteo,
        });
      }
    }

    const gradeMeteo: AmostraGradeClima[][] = Array.from(
      { length: rowsMeteo },
      () =>
        Array.from({ length: colsMeteo }, () => ({
          mmHora: 0,
          tempestadeSeveraMmHora: 0,
          ventoWx: 0,
          ventoWy: 0,
        })),
    );

    const tamanhoLote = 90;
    const lotesMeteo: Array<typeof pontosMeteo> = [];
    for (let ini = 0; ini < pontosMeteo.length; ini += tamanhoLote) {
      lotesMeteo.push(pontosMeteo.slice(ini, ini + tamanhoLote));
    }

    const mosaicoRadarPromessa = metadadosRadar
      ? carregarMosaicoRadarRegiao(
          metadadosRadar,
          regiao,
          cacheTilesRadar,
          cacheCoberturaRadar,
          saude,
        )
      : Promise.resolve(null);

    const [, mosaicoRadar] = await Promise.all([
      executarEmConcorrenciaLimitada(lotesMeteo, 3, async (lote) => {
        const latsStr = lote.map((p) => p.lat.toFixed(3)).join(",");
        const lonsStr = lote.map((p) => p.lon.toFixed(3)).join(",");
        const url = `${urlOpenMeteo}?latitude=${latsStr}&longitude=${lonsStr}&current=precipitation,rain,showers,weather_code,cloud_cover,wind_speed_10m,wind_direction_10m&timezone=UTC`;

        const resp = await fetch(url, {
          headers: { "User-Agent": "ArestaSupabaseClimaSync/2.2" },
        });
        if (!resp.ok) {
          throw new Error(
            `Open-Meteo (malha ao vivo) retornou HTTP ${resp.status}`,
          );
        }
        const json = await resp.json();
        const entradas = Array.isArray(json) ? json : [json];
        if (entradas.length !== lote.length) {
          throw new Error(
            `Contagem da malha Open-Meteo inesperada (${entradas.length} != ${lote.length}).`,
          );
        }

        for (let k = 0; k < lote.length; k++) {
          const cur = entradas[k]?.current ?? {};
          const precip = Number(cur.precipitation ?? 0);
          const chuva = Number(cur.rain ?? 0) + Number(cur.showers ?? 0);
          const codigoWmo = Number(cur.weather_code ?? 0);
          const coberturaNuvens = Number(cur.cloud_cover ?? 100);
          const taxaBruta = Math.max(
            0,
            Number.isFinite(precip) ? precip : 0,
            Number.isFinite(chuva) ? chuva : 0,
          );
          // Filtra garoa convectiva parametrizada de modelo quando não há código WMO de chuva real (>= 51)
          const chuvaConfirmadaModelo =
            codigoWmo >= 51 && coberturaNuvens >= 65 && taxaBruta >= 0.65;
          const tempestadeSevera =
            codigoWmo >= 63 && coberturaNuvens >= 85 && taxaBruta >= 2.5;
          const taxaMmH = chuvaConfirmadaModelo ? taxaBruta : 0;

          const velKmh = Math.max(0, Number(cur.wind_speed_10m ?? 12));
          const dirDe = Number(cur.wind_direction_10m ?? 225);
          const rumoParaRad = (((dirDe + 180) % 360) * Math.PI) / 180;

          const pt = lote[k];
          gradeMeteo[pt.r][pt.c] = {
            mmHora: taxaMmH,
            tempestadeSeveraMmHora: tempestadeSevera ? taxaBruta : 0,
            ventoWx: Math.sin(rumoParaRad) * velKmh,
            ventoWy: Math.cos(rumoParaRad) * velKmh,
          };
        }
      }),
      mosaicoRadarPromessa,
    ]);
    saude?.registrarSucesso(
      "open_meteo_malha",
      `${pontosMeteo.length} pontos (vento e zonas cegas)`,
    );

    // 2. Malha fina (~0,075° ≈ 8,3 km, até 136x136) sem dilatação externa de células secas
    const rowsInt = Math.max(32, Math.min(136, Math.round(spanLat / 0.075) + 1));
    const colsInt = Math.max(32, Math.min(136, Math.round(spanLon / 0.075) + 1));
    const passoLat = spanLat / (rowsInt - 1);
    const passoLon = spanLon / (colsInt - 1);

    const R = rowsInt + 2;
    const C = colsInt + 2;
    const latsGrade: number[] = [];
    const lonsGrade: number[] = [];
    for (let r = 0; r < R; r++) latsGrade.push(regiao.minLat + (r - 1) * passoLat);
    for (let c = 0; c < C; c++) lonsGrade.push(regiao.minLon + (c - 1) * passoLon);

    const campoFino: AmostraGradeClima[][] = Array.from({ length: R }, () =>
      Array.from({ length: C }, () => ({
        mmHora: 0,
        tempestadeSeveraMmHora: 0,
        ventoWx: 0,
        ventoWy: 0,
      })),
    );

    for (let r = 1; r <= rowsInt; r++) {
      const lat = latsGrade[r];
      for (let c = 1; c <= colsInt; c++) {
        const lon = lonsGrade[c];
        const interp = interpolarGradeMeteo(
          gradeMeteo,
          regiao.minLat,
          regiao.minLon,
          passoLatMeteo,
          passoLonMeteo,
          lat,
          lon,
        );
        if (mosaicoRadar) {
          const amostraRadar = amostrarRadarComCobertura(
            mosaicoRadar,
            lat,
            lon,
            passoLat * 0.5,
            passoLon * 0.5,
          );
          // Radar-First: dentro da cobertura ativa (alfa < 90), o radar Doppler é soberano (0 = seco!),
          // com válvula de segurança apenas para tempestade severa confirmada (WMO >= 63, >= 2,5 mm/h) caso radar esteja em manutenção/bloqueado por serra.
          const mmFinal = amostraRadar.cobertoPorRadar
            ? amostraRadar.mmHora > 0
              ? amostraRadar.mmHora
              : interp.tempestadeSeveraMmHora >= 2.2
                ? interp.tempestadeSeveraMmHora * 0.80
                : 0
            : Math.max(amostraRadar.mmHora, interp.mmHora * 0.85);
          campoFino[r][c] = {
            mmHora: mmFinal,
            tempestadeSeveraMmHora: interp.tempestadeSeveraMmHora,
            ventoWx: interp.ventoWx,
            ventoWy: interp.ventoWy,
          };
        } else {
          campoFino[r][c] = interp;
        }
      }
    }

    // Suavização anti-serrilhado contida (jamais espalha chuva para células onde campoFino é seco!)
    const matrizSuave: number[][] = Array.from({ length: R }, () =>
      new Array<number>(C).fill(0),
    );
    for (let r = 1; r < R - 1; r++) {
      for (let c = 1; c < C - 1; c++) {
        const centro = campoFino[r][c].mmHora;
        if (centro <= 0.05) {
          matrizSuave[r][c] = 0;
          continue;
        }
        const mediaCardinais =
          (campoFino[r - 1][c].mmHora +
            campoFino[r + 1][c].mmHora +
            campoFino[r][c - 1].mmHora +
            campoFino[r][c + 1].mmHora) *
          0.25;
        matrizSuave[r][c] = Math.max(
          centro * 0.92,
          centro * 0.75 + mediaCardinais * 0.25,
        );
      }
    }

    const contornosExternos = extrairContornosMarchingSquares(
      matrizSuave,
      latsGrade,
      lonsGrade,
      LIMIAR_FRENTE_AO_VIVO_MM_H,
    );
    const contornosNucleos = [
      ...extrairContornosMarchingSquares(
        matrizSuave,
        latsGrade,
        lonsGrade,
        LIMIAR_NUCLEO_FORTE_MM_H,
      ),
      ...extrairContornosMarchingSquares(
        matrizSuave,
        latsGrade,
        lonsGrade,
        LIMIAR_NUCLEO_EXTREMO_MM_H,
      ),
    ];

    for (const anelBruto of contornosExternos) {
      const areaAbs = Math.abs(calcularAreaAssinada(anelBruto));
      if (areaAbs < 0.0012) continue;

      const iteracoesChaikin = areaAbs < 0.08 || areaAbs >= 0.75 ? 1 : 2;
      const orcamentoVertices =
        areaAbs >= 0.75 ? 72 : areaAbs >= 0.08 ? 38 : 20;
      const contornoSuave = simplificarAnelUniforme(
        suavizarChaikin(anelBruto, iteracoesChaikin),
        orcamentoVertices,
      );
      if (contornoSuave.length < 3) continue;

      let minLonAnel = Infinity,
        maxLonAnel = -Infinity,
        minLatAnel = Infinity,
        maxLatAnel = -Infinity;
      for (const pt of contornoSuave) {
        if (pt[0] < minLonAnel) minLonAnel = pt[0];
        if (pt[0] > maxLonAnel) maxLonAnel = pt[0];
        if (pt[1] < minLatAnel) minLatAnel = pt[1];
        if (pt[1] > maxLatAnel) maxLatAnel = pt[1];
      }

      const rIni = Math.max(
        1,
        Math.floor((minLatAnel - regiao.minLat) / passoLat),
      );
      const rFim = Math.min(
        rowsInt,
        Math.ceil((maxLatAnel - regiao.minLat) / passoLat) + 2,
      );
      const cIni = Math.max(
        1,
        Math.floor((minLonAnel - regiao.minLon) / passoLon),
      );
      const cFim = Math.min(
        colsInt,
        Math.ceil((maxLonAnel - regiao.minLon) / passoLon) + 2,
      );

      let picoMmH = 0;
      let somaPeso = 0;
      let somaLat = 0;
      let somaLon = 0;
      let somaWx = 0;
      let somaWy = 0;

      for (let r = rIni; r <= rFim; r++) {
        for (let c = cIni; c <= cFim; c++) {
          const lon = lonsGrade[c];
          const lat = latsGrade[r];
          if (!pontoEmPoligono(lon, lat, contornoSuave)) continue;
          const val = Math.max(matrizSuave[r][c], campoFino[r][c].mmHora);
          if (val > picoMmH) picoMmH = val;
          const peso = Math.max(0.1, val);
          somaPeso += peso;
          somaLat += lat * peso;
          somaLon += lon * peso;
          somaWx += campoFino[r][c].ventoWx * peso;
          somaWy += campoFino[r][c].ventoWy * peso;
        }
      }

      if (somaPeso <= 0) {
        const centroide = calcularCentroideAnel(contornoSuave);
        const interpCentro = interpolarGradeMeteo(
          gradeMeteo,
          regiao.minLat,
          regiao.minLon,
          passoLatMeteo,
          passoLonMeteo,
          centroide[1],
          centroide[0],
        );
        somaLon = centroide[0];
        somaLat = centroide[1];
        somaWx = interpCentro.ventoWx;
        somaWy = interpCentro.ventoWy;
        somaPeso = 1;
        picoMmH = Math.max(picoMmH, LIMIAR_FRENTE_AO_VIVO_MM_H + 0.08);
      }

      const latCentro = arredondar(somaLat / somaPeso, 4);
      const lonCentro = arredondar(somaLon / somaPeso, 4);
      const mediaWx = somaWx / somaPeso;
      const mediaWy = somaWy / somaPeso;
      const velMedia = Math.hypot(mediaWx, mediaWy);
      const rumoGraus =
        velMedia > 0.2
          ? (((Math.atan2(mediaWx, mediaWy) * 180) / Math.PI) + 360) % 360
          : 45;

      const nucleosInternos: ParLonLat[][] = [];
      for (const nucBruto of contornosNucleos) {
        const areaNuc = Math.abs(calcularAreaAssinada(nucBruto));
        if (areaNuc < 0.001) continue;
        const cNuc = calcularCentroideAnel(nucBruto);
        if (
          cNuc[0] < minLonAnel ||
          cNuc[0] > maxLonAnel ||
          cNuc[1] < minLatAnel ||
          cNuc[1] > maxLatAnel
        ) {
          continue;
        }
        if (!pontoEmPoligono(cNuc[0], cNuc[1], contornoSuave)) continue;
        const nucSuave = simplificarAnelUniforme(
          suavizarChaikin(nucBruto, 1),
          areaNuc >= 0.15 ? 36 : 18,
        );
        if (nucSuave.length >= 3) {
          nucleosInternos.push(nucSuave);
        }
      }

      const bolhaSemId: Omit<BolhaChuvaJson, "id"> = {
        lat: latCentro,
        lon: lonCentro,
        intensidade_mm_h: arredondar(picoMmH, 2),
        vento_rumo_graus: arredondar(rumoGraus, 1),
        vento_kmh: arredondar(Math.max(6, velMedia), 1),
        contorno_externo: contornoSuave,
      };
      if (nucleosInternos.length > 0) {
        bolhaSemId.nucleos_intensos = nucleosInternos;
      }
      candidatosGlobais.push({
        bolha: bolhaSemId,
        relevancia: areaAbs * (0.5 + picoMmH),
      });
    }
  }

  candidatosGlobais.sort((a, b) => b.relevancia - a.relevancia);
  return candidatosGlobais.slice(0, 85).map((item, idx) => ({
    id: `tempestade_${idx + 1}`,
    ...item.bolha,
  }));
}

/**
 * Vincula eventos recentes de precipitação ao ID da tempestade ao vivo que cobre a coordenada do pico,
 * registrando também pancadas convectivas locais detectadas pelo radar Doppler `z=7` mesmo quando
 * a grade sinótica de `25 km` do Open-Meteo não tiver acusado chuva no ponto.
 */
export function associarPicosAsTempestadesAtivas(
  picos: PicoCoordenada[],
  chuvaPorPico: Record<string, EventoChuvaJson[]>,
  bolhas: BolhaChuvaJson[],
  dataReferenciaIso: string,
): Record<string, EventoChuvaJson[]> {
  if (bolhas.length === 0) return chuvaPorPico;

  const resultado: Record<string, EventoChuvaJson[]> = { ...chuvaPorPico };
  for (const pico of picos) {
    const encontrada = bolhas.find((b) =>
      pontoEmPoligono(pico.longitude, pico.latitude, b.contorno_externo),
    );
    if (!encontrada) continue;

    const existentes = resultado[pico.id] ? [...resultado[pico.id]] : [];
    const mmRadarEstimado = arredondar(
      Math.max(1.5, encontrada.intensidade_mm_h * 0.5),
      1,
    );
    let atualizouHoje = false;
    for (let i = 0; i < existentes.length; i++) {
      if (existentes[i].data === dataReferenciaIso) {
        existentes[i] = {
          ...existentes[i],
          mm: Math.max(existentes[i].mm, mmRadarEstimado),
          bolha_id: encontrada.id,
        };
        atualizouHoje = true;
      } else if (!existentes[i].bolha_id) {
        existentes[i] = { ...existentes[i], bolha_id: encontrada.id };
      }
    }
    if (!atualizouHoje) {
      existentes.push({
        data: dataReferenciaIso,
        mm: mmRadarEstimado,
        bolha_id: encontrada.id,
      });
    }
    resultado[pico.id] = existentes;
  }
  return resultado;
}

function interpolarGradeMeteo(
  grade: AmostraGradeClima[][],
  minLat: number,
  minLon: number,
  passoLat: number,
  passoLon: number,
  lat: number,
  lon: number,
): AmostraGradeClima {
  const rows = grade.length;
  const cols = grade[0].length;
  const rf = Math.max(0, Math.min(rows - 1.0001, (lat - minLat) / passoLat));
  const cf = Math.max(0, Math.min(cols - 1.0001, (lon - minLon) / passoLon));
  const r0 = Math.floor(rf);
  const c0 = Math.floor(cf);
  const r1 = Math.min(rows - 1, r0 + 1);
  const c1 = Math.min(cols - 1, c0 + 1);
  const tr = rf - r0;
  const tc = cf - c0;

  const a00 = grade[r0][c0];
  const a01 = grade[r0][c1];
  const a10 = grade[r1][c0];
  const a11 = grade[r1][c1];
  const bilerp = (
    v00: number,
    v01: number,
    v10: number,
    v11: number,
  ): number => {
    const topo = v00 + (v01 - v00) * tc;
    const base = v10 + (v11 - v10) * tc;
    return topo + (base - topo) * tr;
  };

  return {
    mmHora: bilerp(a00.mmHora, a01.mmHora, a10.mmHora, a11.mmHora),
    tempestadeSeveraMmHora: bilerp(
      a00.tempestadeSeveraMmHora,
      a01.tempestadeSeveraMmHora,
      a10.tempestadeSeveraMmHora,
      a11.tempestadeSeveraMmHora,
    ),
    ventoWx: bilerp(a00.ventoWx, a01.ventoWx, a10.ventoWx, a11.ventoWx),
    ventoWy: bilerp(a00.ventoWy, a01.ventoWy, a10.ventoWy, a11.ventoWy),
  };
}

async function executarEmConcorrenciaLimitada<T>(
  itens: T[],
  limite: number,
  tarefa: (item: T) => Promise<void>,
): Promise<void> {
  let proximoIndice = 0;
  const trabalhadores = Array.from(
    { length: Math.min(limite, itens.length) },
    async () => {
      while (proximoIndice < itens.length) {
        const atual = itens[proximoIndice++];
        await tarefa(atual);
      }
    },
  );
  await Promise.all(trabalhadores);
}
