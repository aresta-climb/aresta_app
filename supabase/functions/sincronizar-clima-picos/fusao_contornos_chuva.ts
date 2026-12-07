// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import {
  type AmostraGradeClima,
  coletarGradeMesoescalaOpenMeteo,
  criarGradeMesoescalaZerada,
  type GradeMesoescalaOpenMeteo,
  interpolarGradeMesoescalaOpenMeteo,
} from "./cliente_open_meteo.ts";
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
  type EstacaoPluviometricaCemaden,
  interpolarChuvaPluviometrosCemaden,
} from "./pluviometros_cemaden.ts";
import {
  amostrarRadarComCobertura,
  carregarMetadadosRadarRainViewer,
  carregarMosaicoRadarRegiao,
} from "./radar_chuva_rainviewer.ts";
import type { RegistroSaudeFontes } from "./saude_fontes.ts";
import {
  type BolhaChuvaJson,
  type EventoChuvaJson,
  LIMIAR_FRENTE_AO_VIVO_MM_H,
  LIMIAR_NUCLEO_EXTREMO_MM_H,
  LIMIAR_NUCLEO_FORTE_MM_H,
  type ParLonLat,
  type PicoCoordenada,
  URL_RAINVIEWER_MAPAS,
} from "./tipos_clima.ts";

export interface OpcoesColetaContornosChuva {
  urlRainViewerMapas?: string;
  urlOpenMeteoForecast?: string;
  /** Leituras físicas recentes de pluviômetros telemétricos CEMADEN para cobrir chuva rasa sob feixe alto. */
  estacoesCemaden?: ReadonlyArray<EstacaoPluviometricaCemaden>;
  /** Atraso antes de 1 retentativa quando o Open-Meteo retorna HTTP 429. */
  atrasoRetentativa429Ms?: number;
  /** Registro de saúde das fontes; falhas de radar e de malha ficam gravadas no snapshot. */
  saude?: RegistroSaudeFontes;
}

/**
 * Extrai contornos vetoriais precisos de chuva ao vivo fundindo observações físicas:
 * 1. Radar Doppler terrestre (`RainViewer z=7`, `~1,1 km/px`) com ciência da altura do feixe (`z=5`),
 * 2. Pluviômetros telemétricos de báscula em solo (`CEMADEN`, leituras de 10 min via IDW contido), e
 * 3. Malha mesoescala `Open-Meteo` exclusivamente para vento a 10 m, zonas cegas e franja de feixe alto.
 */
export async function coletarContornosChuvaAoVivo(
  picos: PicoCoordenada[],
  opcoes: OpcoesColetaContornosChuva = {},
): Promise<BolhaChuvaJson[]> {
  const urlMapasRadar = opcoes.urlRainViewerMapas ?? URL_RAINVIEWER_MAPAS;
  const saude = opcoes.saude;
  const estacoesCemaden = opcoes.estacoesCemaden ?? [];

  const regioes = agruparRegioesSinoticas(picos);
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

    const mosaicoRadar = metadadosRadar
      ? await carregarMosaicoRadarRegiao(
          metadadosRadar,
          regiao,
          cacheTilesRadar,
          cacheCoberturaRadar,
          saude,
        )
      : null;

    let malhaMeteo: GradeMesoescalaOpenMeteo;
    try {
      malhaMeteo = await coletarGradeMesoescalaOpenMeteo(regiao, {
        urlOpenMeteoForecast: opcoes.urlOpenMeteoForecast,
        atrasoRetentativa429Ms: opcoes.atrasoRetentativa429Ms,
        saude,
      });
    } catch (erroMalha) {
      if (mosaicoRadar === null && estacoesCemaden.length === 0) {
        throw erroMalha;
      }
      saude?.registrarFalha("open_meteo_malha", erroMalha);
      console.warn(
        `[sincronizar-clima-picos] Malha Open-Meteo indisponível (${erroMalha}); mantendo observações físicas (radar/CEMADEN) com vento 0.`,
      );
      malhaMeteo = criarGradeMesoescalaZerada(regiao);
    }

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
        const interp = interpolarGradeMesoescalaOpenMeteo(malhaMeteo, lat, lon);
        const mmPluviometroSolo = interpolarChuvaPluviometrosCemaden(
          estacoesCemaden,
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
          const mmRadarOuMeteo = amostraRadar.cobertoPorRadar
            ? amostraRadar.mmHora > 0
              ? amostraRadar.mmHora
              : amostraRadar.coberturaBaixaAltitude
                ? interp.tempestadeSeveraMmHora >= 2.2
                  ? interp.tempestadeSeveraMmHora * 0.80
                  : 0
                : interp.mmHora * 0.85
            : Math.max(amostraRadar.mmHora, interp.mmHora * 0.85);
          campoFino[r][c] = {
            mmHora: Math.max(mmRadarOuMeteo, mmPluviometroSolo),
            tempestadeSeveraMmHora: interp.tempestadeSeveraMmHora,
            ventoWx: interp.ventoWx,
            ventoWy: interp.ventoWy,
          };
        } else {
          campoFino[r][c] = {
            ...interp,
            mmHora: Math.max(interp.mmHora, mmPluviometroSolo),
          };
        }
      }
    }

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
          centro * 0.96,
          centro * 0.78 + mediaCardinais * 0.22,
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
      if (areaAbs < 0.00045) continue;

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

      const rIni = Math.max(1, Math.floor((minLatAnel - regiao.minLat) / passoLat));
      const rFim = Math.min(
        rowsInt,
        Math.ceil((maxLatAnel - regiao.minLat) / passoLat) + 2,
      );
      const cIni = Math.max(1, Math.floor((minLonAnel - regiao.minLon) / passoLon));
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
        const interpCentro = interpolarGradeMesoescalaOpenMeteo(
          malhaMeteo,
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
          : 0;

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
        vento_kmh: velMedia > 0.2 ? arredondar(velMedia, 1) : 0,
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
 * registrando também pancadas convectivas locais detectadas pelo radar Doppler `z=7` ou pluviômetros.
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
