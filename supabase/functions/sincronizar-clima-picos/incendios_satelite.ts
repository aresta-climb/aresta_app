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
  type BolhaChuvaJson,
  type BolhaIncendioJson,
  LIMIAR_NUCLEO_EXTREMO_INCENDIO_FRP,
  LIMIAR_NUCLEO_INTENSO_INCENDIO_FRP,
  LIMIAR_PERIMETRO_INCENDIO_FRP,
  type ParLonLat,
  type PicoCoordenada,
  type RegiaoSinotica,
  URL_INPE_FOCOS_DIARIO_BR,
  URL_NASA_FIRMS_AREA_CSV,
  URL_OPEN_METEO_FORECAST,
} from "./tipos_clima.ts";
import type { RegistroSaudeFontes } from "./saude_fontes.ts";

export const SENSORES_NASA_FIRMS_VIIRS = [
  "VIIRS_SNPP_NRT",
  "VIIRS_NOAA20_NRT",
  "VIIRS_NOAA21_NRT",
] as const;

export interface OpcoesColetaIncendios {
  urlBaseNasaFirms?: string;
  urlBaseInpe?: string;
  urlOpenMeteoForecast?: string;
}

interface FocoCalorSatelite {
  lat: number;
  lon: number;
  frpMw: number;
  fonte: string;
}

/**
 * Coleta focos termais orbitais (`NASA FIRMS VIIRS 375m` em 3 satélites -> `INPE BDQueimadas`),
 * filtra anomalias industriais e zonas chuvosas, agrupa clusters genuínos de incêndio
 * e extrai perímetros suavizados orientados pelo vento de `10m` (ou sem direção se o vento falhar).
 */
export async function coletarIncendiosFlorestaisContornos(
  picos: PicoCoordenada[],
  chaveNasaFirms: string,
  bolhasChuvaAtivas: BolhaChuvaJson[],
  saude?: RegistroSaudeFontes,
  opcoes: OpcoesColetaIncendios = {},
): Promise<BolhaIncendioJson[]> {
  const regioes = agruparRegioesSinoticas(picos);
  let focosBrutos: FocoCalorSatelite[] = [];
  let fontePrimaria = "NASA_FIRMS_VIIRS_375M";
  let usarInpe = true;

  if (chaveNasaFirms.length > 0) {
    try {
      focosBrutos = await buscarFocosNasaFirmsViirs(
        regioes,
        chaveNasaFirms,
        opcoes.urlBaseNasaFirms ?? URL_NASA_FIRMS_AREA_CSV,
        saude,
      );
      usarInpe = false;
    } catch (erroNasa) {
      saude?.registrarFalha("nasa_firms", erroNasa);
      console.warn(
        `[sincronizar-clima-picos] NASA FIRMS indisponível (${erroNasa}); usando INPE BDQueimadas (registrado em saude_fontes).`,
      );
    }
  } else {
    saude?.registrarFalha("nasa_firms", "NASA_FIRMS_MAP_KEY não configurada");
  }

  if (usarInpe) {
    fontePrimaria = "INPE_BDQUEIMADAS_NASA_VIIRS_MODIS";
    focosBrutos = await buscarFocosInpeBdQueimadas(
      regioes,
      saude,
      opcoes.urlBaseInpe ?? URL_INPE_FOCOS_DIARIO_BR,
    );
  }

  const focos = focosBrutos.filter(
    (f) => !pontoSobChuvaAtiva(f.lon, f.lat, bolhasChuvaAtivas),
  );
  if (focos.length === 0) return [];

  const visitados = new Uint8Array(focos.length);
  const clustersValidos: FocoCalorSatelite[][] = [];
  const raioCluster2 = 0.085 * 0.085;

  for (let i = 0; i < focos.length; i++) {
    if (visitados[i]) continue;
    visitados[i] = 1;
    const fila = [focos[i]];
    const grupo: FocoCalorSatelite[] = [];
    let somaFrpGrupo = 0;

    while (fila.length > 0) {
      const atual = fila.pop()!;
      grupo.push(atual);
      somaFrpGrupo += atual.frpMw;
      for (let j = 0; j < focos.length; j++) {
        if (visitados[j]) continue;
        const dLat = focos[j].lat - atual.lat;
        const dLon = focos[j].lon - atual.lon;
        if (dLat * dLat + dLon * dLon <= raioCluster2) {
          visitados[j] = 1;
          fila.push(focos[j]);
        }
      }
    }

    if (grupo.length >= 2 || somaFrpGrupo >= 10.0) {
      clustersValidos.push(grupo);
    }
  }

  if (clustersValidos.length === 0) return [];

  const candidatos: Array<{
    contornoSuave: ParLonLat[];
    nucleosInternos: ParLonLat[][];
    latCentro: number;
    lonCentro: number;
    potenciaTotalMw: number;
    totalFocosInternos: number;
  }> = [];

  const margemGraus = 0.075;
  const passoLocal = 0.02;
  const sigma2 = 0.022 * 0.022;

  for (const grupo of clustersValidos) {
    let minLat = Infinity;
    let maxLat = -Infinity;
    let minLon = Infinity;
    let maxLon = -Infinity;
    for (const f of grupo) {
      if (f.lat < minLat) minLat = f.lat;
      if (f.lat > maxLat) maxLat = f.lat;
      if (f.lon < minLon) minLon = f.lon;
      if (f.lon > maxLon) maxLon = f.lon;
    }
    minLat -= margemGraus;
    maxLat += margemGraus;
    minLon -= margemGraus;
    maxLon += margemGraus;

    const rowsInt = Math.max(
      10,
      Math.min(42, Math.ceil((maxLat - minLat) / passoLocal) + 1),
    );
    const colsInt = Math.max(
      10,
      Math.min(42, Math.ceil((maxLon - minLon) / passoLocal) + 1),
    );
    const pLat = (maxLat - minLat) / (rowsInt - 1);
    const pLon = (maxLon - minLon) / (colsInt - 1);

    const R = rowsInt + 2;
    const C = colsInt + 2;
    const latsGrade: number[] = [];
    const lonsGrade: number[] = [];
    for (let r = 0; r < R; r++) latsGrade.push(minLat + (r - 1) * pLat);
    for (let c = 0; c < C; c++) lonsGrade.push(minLon + (c - 1) * pLon);

    const campoFrp: number[][] = Array.from({ length: R }, () =>
      new Array<number>(C).fill(0),
    );

    for (const foco of grupo) {
      for (let r = 1; r <= rowsInt; r++) {
        const dLat2 = (latsGrade[r] - foco.lat) ** 2;
        if (dLat2 > sigma2 * 6.0) continue;
        for (let c = 1; c <= colsInt; c++) {
          if (pontoSobChuvaAtiva(lonsGrade[c], latsGrade[r], bolhasChuvaAtivas)) {
            continue;
          }
          const dLon2 = (lonsGrade[c] - foco.lon) ** 2;
          const expo = (dLat2 + dLon2) / (2 * sigma2);
          if (expo > 4.5) continue;
          campoFrp[r][c] += foco.frpMw * Math.exp(-expo);
        }
      }
    }

    const contornosExternos = extrairContornosMarchingSquares(
      campoFrp,
      latsGrade,
      lonsGrade,
      LIMIAR_PERIMETRO_INCENDIO_FRP,
    );
    const contornosNucleos = [
      ...extrairContornosMarchingSquares(
        campoFrp,
        latsGrade,
        lonsGrade,
        LIMIAR_NUCLEO_INTENSO_INCENDIO_FRP,
      ),
      ...extrairContornosMarchingSquares(
        campoFrp,
        latsGrade,
        lonsGrade,
        LIMIAR_NUCLEO_EXTREMO_INCENDIO_FRP,
      ),
    ];

    for (const anelBruto of contornosExternos) {
      if (Math.abs(calcularAreaAssinada(anelBruto)) <= 0.00018) continue;
      const contornoSuave = simplificarAnelUniforme(
        suavizarChaikin(anelBruto, 2),
        36,
      );
      if (contornoSuave.length < 3) continue;

      let somaFrp = 0;
      let somaLat = 0;
      let somaLon = 0;
      let contagemFocos = 0;
      for (const f of grupo) {
        if (pontoEmPoligono(f.lon, f.lat, contornoSuave)) {
          contagemFocos++;
          somaFrp += f.frpMw;
          somaLat += f.lat * f.frpMw;
          somaLon += f.lon * f.frpMw;
        }
      }
      if (contagemFocos === 0 || somaFrp <= 0) continue;

      const latCentro = arredondar(somaLat / somaFrp, 4);
      const lonCentro = arredondar(somaLon / somaFrp, 4);
      if (pontoSobChuvaAtiva(lonCentro, latCentro, bolhasChuvaAtivas)) continue;

      const nucleosInternos: ParLonLat[][] = [];
      for (const nucBruto of contornosNucleos) {
        if (Math.abs(calcularAreaAssinada(nucBruto)) <= 0.00008) continue;
        const cNuc = calcularCentroideAnel(nucBruto);
        if (!pontoEmPoligono(cNuc[0], cNuc[1], contornoSuave)) continue;
        const nucSuave = simplificarAnelUniforme(
          suavizarChaikin(nucBruto, 2),
          24,
        );
        if (nucSuave.length >= 3) nucleosInternos.push(nucSuave);
      }

      candidatos.push({
        contornoSuave,
        nucleosInternos,
        latCentro,
        lonCentro,
        potenciaTotalMw: arredondar(somaFrp, 1),
        totalFocosInternos: contagemFocos,
      });
    }
  }

  if (candidatos.length === 0) return [];

  const condicoesAtuais =
    await consultarCondicoesAtuaisCentroidesIncendioOpenMeteo(
      candidatos.map((c) => ({ lat: c.latCentro, lon: c.lonCentro })),
      saude,
      opcoes.urlOpenMeteoForecast ?? URL_OPEN_METEO_FORECAST,
    );

  const todasBolhasFogo: BolhaIncendioJson[] = [];
  let contadorFogo = 1;
  for (let idx = 0; idx < candidatos.length; idx++) {
    const cand = candidatos[idx];
    const cond = condicoesAtuais[idx] ?? {
      rumoGraus: 0,
      velKmh: 0,
      precipMmH: 0,
      codigoWmo: 0,
    };
    if (cond.precipMmH >= 0.60 && cond.codigoWmo >= 51) continue;

    const possuiVentoConhecido = cond.velKmh > 0;
    const bolhaFogo: BolhaIncendioJson = {
      id: `incendio_${contadorFogo++}`,
      lat: cand.latCentro,
      lon: cand.lonCentro,
      potencia_frp_mw: cand.potenciaTotalMw,
      total_focos: cand.totalFocosInternos,
      vento_rumo_graus: possuiVentoConhecido ? arredondar(cond.rumoGraus, 1) : 0,
      vento_kmh: possuiVentoConhecido ? arredondar(cond.velKmh, 1) : 0,
      fonte_satelite: fontePrimaria,
      contorno_externo: cand.contornoSuave,
    };
    if (cand.nucleosInternos.length > 0) {
      bolhaFogo.nucleos_intensos = cand.nucleosInternos;
    }
    todasBolhasFogo.push(bolhaFogo);
  }

  return todasBolhasFogo;
}

function pontoSobChuvaAtiva(
  lon: number,
  lat: number,
  bolhasChuva: BolhaChuvaJson[],
): boolean {
  for (const b of bolhasChuva) {
    if (pontoEmPoligono(lon, lat, b.contorno_externo)) return true;
    for (const v of b.contorno_externo) {
      const dx = lon - v[0];
      const dy = lat - v[1];
      if (dx * dx + dy * dy <= 0.042 * 0.042) return true;
    }
  }
  return false;
}

async function buscarFocosNasaFirmsViirs(
  regioes: RegiaoSinotica[],
  chaveNasaFirms: string,
  urlBaseNasaFirms: string,
  saude?: RegistroSaudeFontes,
): Promise<FocoCalorSatelite[]> {
  const focos: FocoCalorSatelite[] = [];
  const falhas: string[] = [];
  let consultasTotais = 0;

  for (const reg of regioes) {
    const bbox = `${reg.minLon.toFixed(2)},${reg.minLat.toFixed(2)},${reg.maxLon.toFixed(2)},${reg.maxLat.toFixed(2)}`;
    const resultados = await Promise.allSettled(
      SENSORES_NASA_FIRMS_VIIRS.map(async (sensor) => {
        const url = `${urlBaseNasaFirms}/${encodeURIComponent(chaveNasaFirms)}/${sensor}/${bbox}/1`;
        const resp = await fetch(url, {
          headers: { "User-Agent": "ArestaSupabaseClimaSync/2.5" },
        });
        if (!resp.ok) {
          throw new Error(`${sensor} HTTP ${resp.status}`);
        }
        const csv = await resp.text();
        return extrairFocosDeCsv(
          csv,
          "latitude",
          "longitude",
          "frp",
          `NASA_FIRMS_${sensor}`,
        );
      }),
    );
    consultasTotais += SENSORES_NASA_FIRMS_VIIRS.length;
    for (let i = 0; i < resultados.length; i++) {
      const res = resultados[i];
      if (res.status === "fulfilled") {
        focos.push(...res.value);
      } else {
        const msg =
          res.reason instanceof Error ? res.reason.message : String(res.reason);
        falhas.push(msg);
      }
    }
  }

  if (consultasTotais > 0 && falhas.length === consultasTotais) {
    throw new Error(`NASA FIRMS indisponível (${falhas.join("; ")})`);
  }

  const deduplicados = deduplicarFocosPorCelula650m(focos);
  if (falhas.length > 0) {
    saude?.registrarParcial(
      "nasa_firms",
      `${deduplicados.length} focos VIIRS (${falhas.join("; ")})`,
    );
  } else {
    saude?.registrarSucesso(
      "nasa_firms",
      `${deduplicados.length} focos VIIRS (SNPP+NOAA20+NOAA21)`,
    );
  }
  return deduplicados;
}

async function buscarFocosInpeBdQueimadas(
  regioes: RegiaoSinotica[],
  saude?: RegistroSaudeFontes,
  urlBaseInpe = URL_INPE_FOCOS_DIARIO_BR,
): Promise<FocoCalorSatelite[]> {
  const agora = new Date();
  const datasUtc = [agora];
  if (agora.getUTCHours() < 12) {
    datasUtc.push(new Date(agora.getTime() - 86400 * 1000));
  }
  const formatarDia = (d: Date): string =>
    `${d.getUTCFullYear()}${String(d.getUTCMonth() + 1).padStart(2, "0")}${String(d.getUTCDate()).padStart(2, "0")}`;

  const focos: FocoCalorSatelite[] = [];
  const falhas: string[] = [];
  for (const d of datasUtc) {
    const url = `${urlBaseInpe}/focos_diario_br_${formatarDia(d)}.csv`;
    let resp: Response;
    try {
      resp = await fetch(url, {
        headers: { "User-Agent": "ArestaSupabaseClimaSync/2.4" },
      });
    } catch (erro) {
      falhas.push(`${formatarDia(d)}: ${erro}`);
      continue;
    }
    if (!resp.ok) {
      falhas.push(`${formatarDia(d)}: HTTP ${resp.status}`);
      continue;
    }
    const csv = await resp.text();
    for (const f of extrairFocosDeCsv(
      csv,
      "lat",
      "lon",
      "frp",
      "INPE_NASA_VIIRS",
    )) {
      const dentro = regioes.some(
        (r) =>
          f.lat >= r.minLat &&
          f.lat <= r.maxLat &&
          f.lon >= r.minLon &&
          f.lon <= r.maxLon,
      );
      if (dentro) focos.push(f);
    }
  }
  if (falhas.length === datasUtc.length) {
    // Sem nenhum arquivo do dia, "zero focos" seria uma mentira: aborta para preservar os slots
    saude?.registrarFalha("inpe_bdqueimadas", falhas.join("; "));
    throw new Error(`INPE BDQueimadas indisponível (${falhas.join("; ")})`);
  }
  if (falhas.length > 0) {
    saude?.registrarParcial("inpe_bdqueimadas", falhas.join("; "));
  } else {
    saude?.registrarSucesso("inpe_bdqueimadas", `${focos.length} focos na região`);
  }
  return deduplicarFocosPorCelula650m(focos);
}

/**
 * Extrai focos termais válidos filtrando áreas industriais, baixa confiança e reflexo solar
 * de baixa potência em satélites geoestacionários (`GOES`), deduplicando múltiplas varreduras
 * de 10 minutos na mesma célula de `~650 m` (`0,006°`) pelo pico real de `FRP (MW)`.
 */
export function extrairFocosDeCsv(
  csv: string,
  colLat: string,
  colLon: string,
  colFrp: string,
  fonte: string,
): FocoCalorSatelite[] {
  const linhas = csv.split(/\r?\n/);
  if (linhas.length < 2) return [];
  const cabecalho = linhas[0].split(",").map((c) => c.trim().toLowerCase());
  const iLat = cabecalho.indexOf(colLat);
  const iLon = cabecalho.indexOf(colLon);
  const iFrp = cabecalho.indexOf(colFrp);
  const iConf = cabecalho.indexOf("confidence");
  const iIndustrial = cabecalho.indexOf("id_area_industrial");
  const iPrecip = cabecalho.indexOf("precipitacao");
  const iRisco = cabecalho.indexOf("risco_fogo");
  const iSat =
    cabecalho.indexOf("satelite") >= 0
      ? cabecalho.indexOf("satelite")
      : cabecalho.indexOf("satellite");
  if (iLat < 0 || iLon < 0) return [];

  const saida: FocoCalorSatelite[] = [];
  for (let i = 1; i < linhas.length; i++) {
    const l = linhas[i];
    if (!l) continue;
    const cols = l.split(",");
    if (cols.length <= Math.max(iLat, iLon)) continue;
    const lat = Number(cols[iLat]);
    const lon = Number(cols[iLon]);
    if (!Number.isFinite(lat) || !Number.isFinite(lon)) continue;

    if (iConf >= 0 && iConf < cols.length) {
      const conf = cols[iConf].trim().toLowerCase();
      if (conf === "l" || conf === "low") continue;
      const confNum = Number(conf);
      if (Number.isFinite(confNum) && conf.length > 0 && confNum < 50) continue;
    }

    if (iIndustrial >= 0 && iIndustrial < cols.length) {
      const idInd = Number(cols[iIndustrial].trim());
      if (Number.isFinite(idInd) && idInd > 0) continue;
    }

    if (iPrecip >= 0 && iPrecip < cols.length) {
      const prec = Number(cols[iPrecip].trim());
      if (Number.isFinite(prec) && prec > 0.5) continue;
    }
    if (iRisco >= 0 && iRisco < cols.length) {
      const risco = Number(cols[iRisco].trim());
      if (Number.isFinite(risco) && risco >= 0 && risco < 0.25) continue;
    }

    if (iFrp < 0 || iFrp >= cols.length) continue;
    const textoFrp = cols[iFrp].trim();
    if (textoFrp.length === 0) continue;
    const frpMw = Number(textoFrp);
    if (!Number.isFinite(frpMw) || frpMw < 2.5) continue;

    if (iSat >= 0 && iSat < cols.length) {
      const sat = cols[iSat].trim().toUpperCase();
      if (sat.length > 0) {
        const ehPolar =
          sat.includes("NPP") ||
          sat.includes("NOAA") ||
          sat.includes("VIIRS") ||
          sat.includes("MODIS") ||
          sat.includes("AQUA") ||
          sat.includes("TERRA") ||
          sat === "N" ||
          sat === "N20" ||
          sat === "N21";
        if (!ehPolar && frpMw < 8.0) continue;
      }
    }

    saida.push({ lat, lon, frpMw, fonte });
  }
  return deduplicarFocosPorCelula650m(saida);
}

function deduplicarFocosPorCelula650m(
  focos: FocoCalorSatelite[],
): FocoCalorSatelite[] {
  const porCelula = new Map<string, FocoCalorSatelite>();
  for (const f of focos) {
    const chave = `${Math.round(f.lat / 0.006)}:${Math.round(f.lon / 0.006)}`;
    const existente = porCelula.get(chave);
    if (!existente || f.frpMw > existente.frpMw) {
      porCelula.set(chave, f);
    }
  }
  return Array.from(porCelula.values());
}

async function consultarCondicoesAtuaisCentroidesIncendioOpenMeteo(
  pontos: Array<{ lat: number; lon: number }>,
  saude?: RegistroSaudeFontes,
  urlOpenMeteoForecast = URL_OPEN_METEO_FORECAST,
): Promise<
  Array<{
    rumoGraus: number;
    velKmh: number;
    precipMmH: number;
    codigoWmo: number;
  }>
> {
  if (pontos.length === 0) return [];
  const tamanhoLote = 60;
  const resultado: Array<{
    rumoGraus: number;
    velKmh: number;
    precipMmH: number;
    codigoWmo: number;
  }> = [];

  for (let ini = 0; ini < pontos.length; ini += tamanhoLote) {
    const lote = pontos.slice(ini, ini + tamanhoLote);
    const lats = lote.map((p) => p.lat.toFixed(3)).join(",");
    const lons = lote.map((p) => p.lon.toFixed(3)).join(",");
    const url = `${urlOpenMeteoForecast}?latitude=${lats}&longitude=${lons}&current=wind_speed_10m,wind_direction_10m,precipitation,rain,showers,weather_code&timezone=UTC`;
    try {
      const resp = await fetch(url, {
        headers: { "User-Agent": "ArestaSupabaseClimaSync/2.5" },
      });
      if (!resp.ok) {
        // Sem vento medido, NÃO inventa direção 270°: registra velKmh = 0 (direção desconhecida)
        saude?.registrarParcial(
          "open_meteo_vento_incendio",
          `HTTP ${resp.status}; direção do vento desconhecida em ${lote.length} focos`,
        );
        resultado.push(
          ...lote.map(() => ({
            rumoGraus: 0,
            velKmh: 0,
            precipMmH: 0,
            codigoWmo: 0,
          })),
        );
        continue;
      }
      const json = await resp.json();
      const lista = Array.isArray(json) ? json : [json];
      resultado.push(
        ...lista.map((item) => {
          const cur = item?.current ?? {};
          const velBruta =
            cur.wind_speed_10m == null ? NaN : Number(cur.wind_speed_10m);
          const dirBruta =
            cur.wind_direction_10m == null
              ? NaN
              : Number(cur.wind_direction_10m);
          const ventoValido =
            Number.isFinite(velBruta) &&
            velBruta > 0 &&
            Number.isFinite(dirBruta);
          const velKmh = ventoValido ? velBruta : 0;
          const rumoGraus = ventoValido ? (dirBruta + 180) % 360 : 0;
          const codigoWmo = Number(cur.weather_code ?? 0);
          const precipMmH = Math.max(
            Number(cur.precipitation ?? 0),
            Number(cur.rain ?? 0),
            Number(cur.showers ?? 0),
          );
          return {
            rumoGraus,
            velKmh,
            precipMmH: Number.isFinite(precipMmH) ? precipMmH : 0,
            codigoWmo: Number.isFinite(codigoWmo) ? codigoWmo : 0,
          };
        }),
      );
    } catch (erro) {
      saude?.registrarParcial(
        "open_meteo_vento_incendio",
        `${erro}; direção do vento desconhecida em ${lote.length} focos`,
      );
      resultado.push(
        ...lote.map(() => ({
          rumoGraus: 0,
          velKmh: 0,
          precipMmH: 0,
          codigoWmo: 0,
        })),
      );
    }
  }
  return resultado;
}
