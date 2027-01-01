# SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
# SPDX-License-Identifier: MPL-2.0

"""Publicador transacional de fichas e screenshots das lojas na Google Play (androidpublisher v3).

Executa atualização atômica em uma única edição (`edits.insert` -> `listings.update` ->
`images.deleteall` + `images.upload` em ordem determinística -> `edits.commit`), abortando
sem efetuar `commit` diante de qualquer falha HTTP.
"""

from __future__ import annotations

import argparse
import base64
import importlib.util
import json
import os
import socket
import stat
import sys
import tempfile
from pathlib import Path
from typing import Any, Callable

QUANTIDADE_SCREENSHOTS_ESPERADA = 5


def obter_catalogo_idiomas() -> list[dict[str, Any]]:
    """Carrega `CATALOGO_IDIOMAS_OFICIAIS_ARESTA` da fonte canônica em `aresta_api`."""
    raiz_frontend = Path(__file__).resolve().parents[2]
    candidatos = [
        raiz_frontend / "lib" / "aresta_api" / "openapi" / "generated" / "python" / "idiomas_oficiais.py",
        raiz_frontend.parent / "aresta_api" / "openapi" / "generated" / "python" / "idiomas_oficiais.py",
    ]
    for caminho in candidatos:
        if caminho.exists():
            spec = importlib.util.spec_from_file_location("idiomas_oficiais_aresta", caminho)
            if spec and spec.loader:
                modulo = importlib.util.module_from_spec(spec)
                sys.modules[spec.name] = modulo
                spec.loader.exec_module(modulo)
                return [
                    {
                        "codigo_base": item.codigo_base,
                        "codigo_bcp47": item.codigo_bcp47,
                        "locale_google_play": item.locale_google_play,
                    }
                    for item in modulo.CATALOGO_IDIOMAS_OFICIAIS_ARESTA
                ]
    raise FileNotFoundError(
        "Contrato canônico idiomas_oficiais.py de aresta_api não encontrado."
    )


def preparar_arquivo_credencial_temp(raw_json: str, dir_temp: Path) -> Path:
    """Decodifica a credencial Service Account de `env:` e grava em `$RUNNER_TEMP` com permissão 0600."""
    conteudo = (raw_json or "").strip()
    if not conteudo:
        raise ValueError("Credencial ANDROID_PLAY_STORE_CONFIG_JSON está vazia.")

    if not conteudo.startswith("{"):
        try:
            conteudo = base64.b64decode(conteudo).decode("utf-8").strip()
        except Exception as exc:
            raise ValueError(
                f"ANDROID_PLAY_STORE_CONFIG_JSON não é JSON válido nem Base64: {exc}"
            ) from exc

    dados = json.loads(conteudo)
    if not isinstance(dados, dict) or not dados.get("client_email"):
        raise ValueError("Credencial JSON da Service Account inválida (client_email ausente).")

    chave_privada = dados.get("private_key", "")
    if isinstance(chave_privada, str) and "\\n" in chave_privada:
        dados["private_key"] = chave_privada.replace("\\n", "\n")

    dir_temp.mkdir(parents=True, exist_ok=True)
    destino = dir_temp / "play-service-account.json"
    destino.write_text(json.dumps(dados), encoding="utf-8")
    try:
        os.chmod(destino, stat.S_IRUSR | stat.S_IWUSR)
    except OSError:
        pass
    return destino


def _criar_servico_androidpublisher(caminho_credencial: Path) -> Any:
    """Instancia o cliente oficial `androidpublisher v3` (import lazy apenas em publicação real)."""
    import google_auth_httplib2  # type: ignore[import-not-found]
    import httplib2  # type: ignore[import-not-found]
    from google.oauth2 import service_account  # type: ignore[import-not-found]
    from googleapiclient.discovery import build  # type: ignore[import-not-found]

    socket.setdefaulttimeout(300)
    creds = service_account.Credentials.from_service_account_file(
        str(caminho_credencial),
        scopes=["https://www.googleapis.com/auth/androidpublisher"],
    )
    http_client = httplib2.Http(timeout=300)
    http_client.redirect_codes = set(http_client.redirect_codes) - {308}
    authed_http = google_auth_httplib2.AuthorizedHttp(creds, http=http_client)
    return build("androidpublisher", "v3", http=authed_http)


def _criar_midia_png(caminho: str) -> Any:
    from googleapiclient.http import MediaFileUpload  # type: ignore[import-not-found]

    return MediaFileUpload(caminho, mimetype="image/png", resumable=False)


def validar_lote_publicacao(
    listings_json: Path,
    dir_screenshots: Path,
) -> tuple[list[str], dict[str, dict[str, Any]], dict[str, list[Path]]]:
    """Valida Fail-Fast os 9 locales oficiais e os 5 PNGs ordenados por idioma antes de abrir edição."""
    catalogo = obter_catalogo_idiomas()
    locales_ordenados = [item["locale_google_play"] for item in catalogo]
    esperados = set(locales_ordenados)

    if not listings_json.exists():
        raise ValueError(f"Arquivo listings.json não encontrado: {listings_json}")
    listings = json.loads(listings_json.read_text(encoding="utf-8"))
    if not isinstance(listings, dict):
        raise ValueError("listings.json deve ser um objeto JSON mapeando locale_google_play.")

    recebidos = set(listings.keys())
    ausentes = sorted(esperados - recebidos)
    extras = sorted(recebidos - esperados)
    if ausentes or extras:
        raise ValueError(
            f"Paridade de idiomas inválida em listings.json (ausentes={ausentes}, extras={extras})."
        )

    shots_por_locale: dict[str, list[Path]] = {}
    for locale in locales_ordenados:
        pasta_locale = dir_screenshots / locale
        if not pasta_locale.is_dir():
            raise ValueError(f"Diretório de screenshots ausente para '{locale}': {pasta_locale}")
        arquivos = sorted(p for p in pasta_locale.iterdir() if p.is_file() and p.suffix.lower() == ".png")
        if len(arquivos) != QUANTIDADE_SCREENSHOTS_ESPERADA:
            raise ValueError(
                f"Esperados {QUANTIDADE_SCREENSHOTS_ESPERADA} screenshots PNG para '{locale}', "
                f"encontrados {len(arquivos)}."
            )
        shots_por_locale[locale] = arquivos

    return locales_ordenados, listings, shots_por_locale


def publicar_fichas_atomicas(
    *,
    servico: Any,
    package_name: str,
    listings_json: Path,
    dir_screenshots: Path,
    criador_midia: Callable[[str], Any] = _criar_midia_png,
) -> dict[str, Any]:
    """Atualiza fichas de texto e phoneScreenshots dos 9 idiomas em transação única atômica."""
    locales_ordenados, listings, shots_por_locale = validar_lote_publicacao(
        listings_json,
        dir_screenshots,
    )

    edicao = servico.edits().insert(packageName=package_name, body={}).execute()
    edit_id = edicao["id"]
    total_screenshots = 0

    for locale in locales_ordenados:
        dados = listings[locale]
        corpo_listing = {
            "language": locale,
            "title": dados["title"],
            "shortDescription": dados["shortDescription"],
            "fullDescription": dados["fullDescription"],
        }
        servico.edits().listings().update(
            packageName=package_name,
            editId=edit_id,
            language=locale,
            body=corpo_listing,
        ).execute(num_retries=2)

        servico.edits().images().deleteall(
            packageName=package_name,
            editId=edit_id,
            language=locale,
            imageType="phoneScreenshots",
        ).execute(num_retries=2)

        for arquivo_png in shots_por_locale[locale]:
            midia = criador_midia(str(arquivo_png))
            servico.edits().images().upload(
                packageName=package_name,
                editId=edit_id,
                language=locale,
                imageType="phoneScreenshots",
                media_body=midia,
            ).execute(num_retries=2)
            total_screenshots += 1

    servico.edits().commit(packageName=package_name, editId=edit_id).execute()
    return {
        "edit_id": edit_id,
        "idiomas_publicados": len(locales_ordenados),
        "screenshots_enviados": total_screenshots,
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Publica fichas e screenshots dos 9 idiomas na Google Play (transação atômica)."
    )
    parser.add_argument("--package-name", required=True)
    parser.add_argument("--listings-json", required=True)
    parser.add_argument("--dir-screenshots", required=True)
    args = parser.parse_args(argv)

    raw_sa = os.environ.get("ANDROID_PLAY_STORE_CONFIG_JSON", "")
    dir_temp = Path(os.environ.get("RUNNER_TEMP", tempfile.gettempdir()))
    caminho_sa = preparar_arquivo_credencial_temp(raw_sa, dir_temp)
    try:
        servico = _criar_servico_androidpublisher(caminho_sa)
        resumo = publicar_fichas_atomicas(
            servico=servico,
            package_name=args.package_name,
            listings_json=Path(args.listings_json),
            dir_screenshots=Path(args.dir_screenshots),
        )
        print(
            f"Google Play sincronizado com sucesso: edit_id={resumo['edit_id']} | "
            f"idiomas={resumo['idiomas_publicados']} | screenshots={resumo['screenshots_enviados']}"
        )
        return 0
    finally:
        if caminho_sa.exists():
            caminho_sa.unlink()


if __name__ == "__main__":
    sys.exit(main())
