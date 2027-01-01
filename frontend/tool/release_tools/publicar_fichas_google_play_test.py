# SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
# SPDX-License-Identifier: MPL-2.0

from __future__ import annotations

import base64
import json
import sys
import tempfile
import unittest
from pathlib import Path

DIR_ATUAL = Path(__file__).resolve().parent
if str(DIR_ATUAL) not in sys.path:
    sys.path.insert(0, str(DIR_ATUAL))

import publicar_fichas_google_play as publicador  # noqa: E402


class _ExecutavelFake:
    def __init__(self, acao):
        self._acao = acao

    def execute(self, num_retries: int = 0):  # noqa: ARG002
        return self._acao()


class _ListingsFake:
    def __init__(self, registro: list[tuple], falhar_em_locale: str | None):
        self._registro = registro
        self._falhar_em_locale = falhar_em_locale

    def update(self, *, packageName: str, editId: str, language: str, body: dict):
        def _exec():
            self._registro.append(("listings.update", packageName, editId, language, body))
            if self._falhar_em_locale == language:
                raise RuntimeError(f"Erro HTTP 500 simulado em {language}")
            return {"language": language}

        return _ExecutavelFake(_exec)


class _ImagesFake:
    def __init__(self, registro: list[tuple], falhar_upload_em: str | None):
        self._registro = registro
        self._falhar_upload_em = falhar_upload_em

    def deleteall(self, *, packageName: str, editId: str, language: str, imageType: str):
        def _exec():
            self._registro.append(("images.deleteall", packageName, editId, language, imageType))
            return {}

        return _ExecutavelFake(_exec)

    def upload(
        self,
        *,
        packageName: str,
        editId: str,
        language: str,
        imageType: str,
        media_body,
    ):
        def _exec():
            caminho = getattr(media_body, "caminho", str(media_body))
            self._registro.append(
                ("images.upload", packageName, editId, language, imageType, Path(caminho).name)
            )
            if self._falhar_upload_em == language:
                raise RuntimeError(f"Falha de upload simulada em {language}")
            return {"image": {"id": Path(caminho).stem}}

        return _ExecutavelFake(_exec)


class _EditsFake:
    def __init__(
        self,
        registro: list[tuple],
        *,
        falhar_listing_em: str | None = None,
        falhar_upload_em: str | None = None,
    ):
        self._registro = registro
        self._listings = _ListingsFake(registro, falhar_listing_em)
        self._images = _ImagesFake(registro, falhar_upload_em)

    def insert(self, *, packageName: str, body: dict):
        def _exec():
            self._registro.append(("edits.insert", packageName, body))
            return {"id": "edit-atomico-001"}

        return _ExecutavelFake(_exec)

    def listings(self):
        return self._listings

    def images(self):
        return self._images

    def commit(self, *, packageName: str, editId: str):
        def _exec():
            self._registro.append(("edits.commit", packageName, editId))
            return {"id": editId}

        return _ExecutavelFake(_exec)


class _ServicoAndroidPublisherFake:
    def __init__(self, *, falhar_listing_em: str | None = None, falhar_upload_em: str | None = None):
        self.registro: list[tuple] = []
        self._edits = _EditsFake(
            self.registro,
            falhar_listing_em=falhar_listing_em,
            falhar_upload_em=falhar_upload_em,
        )

    def edits(self):
        return self._edits


class _MidiaFake:
    def __init__(self, caminho: str):
        self.caminho = caminho


def _criar_lote_valido(raiz: Path) -> tuple[Path, Path]:
    listings: dict[str, dict[str, str]] = {}
    dir_shots = raiz / "screenshots"
    for item in publicador.obter_catalogo_idiomas():
        loc = item["locale_google_play"]
        listings[loc] = {
            "bcp47": item["codigo_bcp47"],
            "title": f"Aresta {loc}",
            "shortDescription": f"Curta {loc}",
            "fullDescription": f"Completa {loc}",
        }
        pasta = dir_shots / loc
        pasta.mkdir(parents=True, exist_ok=True)
        for idx in range(1, 6):
            (pasta / f"0{idx}_tela_{idx}.png").write_bytes(b"\x89PNG\r\n\x1a\n")
    arq_listings = raiz / "listings.json"
    arq_listings.write_text(json.dumps(listings, ensure_ascii=False), encoding="utf-8")
    return arq_listings, dir_shots


class TestePublicarFichasGooglePlay(unittest.TestCase):
    def test_prepara_credencial_em_temp_a_partir_de_json_ou_base64(self) -> None:
        cred = {
            "client_email": "bot@aresta.iam.gserviceaccount.com",
            "private_key": "-----BEGIN PRIVATE KEY-----\\nABC\\n-----END PRIVATE KEY-----",
        }
        b64 = base64.b64encode(json.dumps(cred).encode("utf-8")).decode("ascii")
        with tempfile.TemporaryDirectory() as tmp:
            caminho = publicador.preparar_arquivo_credencial_temp(b64, Path(tmp))
            carregado = json.loads(caminho.read_text(encoding="utf-8"))
            self.assertEqual(carregado["client_email"], cred["client_email"])
            self.assertIn("\nABC\n", carregado["private_key"])

        with tempfile.TemporaryDirectory() as tmp:
            with self.assertRaises(ValueError):
                publicador.preparar_arquivo_credencial_temp("   ", Path(tmp))

    def test_publica_9_idiomas_e_45_screenshots_em_transacao_atomica_deterministica(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            arq_listings, dir_shots = _criar_lote_valido(Path(tmp))
            servico = _ServicoAndroidPublisherFake()

            resumo = publicador.publicar_fichas_atomicas(
                servico=servico,
                package_name="app.escalada.croquis",
                listings_json=arq_listings,
                dir_screenshots=dir_shots,
                criador_midia=_MidiaFake,
            )

            self.assertEqual(resumo["idiomas_publicados"], 9)
            self.assertEqual(resumo["screenshots_enviados"], 45)
            self.assertEqual(servico.registro[0][0], "edits.insert")
            self.assertEqual(servico.registro[-1], ("edits.commit", "app.escalada.croquis", "edit-atomico-001"))

            updates = [r for r in servico.registro if r[0] == "listings.update"]
            self.assertEqual(len(updates), 9)
            self.assertEqual(
                [u[3] for u in updates],
                [i["locale_google_play"] for i in publicador.obter_catalogo_idiomas()],
            )
            uploads_ja = [r[5] for r in servico.registro if r[0] == "images.upload" and r[3] == "ja-JP"]
            self.assertEqual(
                uploads_ja,
                [f"0{i}_tela_{i}.png" for i in range(1, 6)],
            )

    def test_aborta_sem_commit_quando_falha_http_ocorre_no_meio_da_transacao(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            arq_listings, dir_shots = _criar_lote_valido(Path(tmp))
            servico = _ServicoAndroidPublisherFake(falhar_upload_em="ar")

            with self.assertRaises(RuntimeError):
                publicador.publicar_fichas_atomicas(
                    servico=servico,
                    package_name="app.escalada.croquis",
                    listings_json=arq_listings,
                    dir_screenshots=dir_shots,
                    criador_midia=_MidiaFake,
                )

            commits = [r for r in servico.registro if r[0] == "edits.commit"]
            self.assertEqual(commits, [])

    def test_rejeita_listings_com_idioma_faltante_antes_de_abrir_transacao(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            arq_listings, dir_shots = _criar_lote_valido(Path(tmp))
            dados = json.loads(arq_listings.read_text(encoding="utf-8"))
            dados.pop("ja-JP")
            arq_listings.write_text(json.dumps(dados), encoding="utf-8")
            servico = _ServicoAndroidPublisherFake()

            with self.assertRaises(ValueError):
                publicador.publicar_fichas_atomicas(
                    servico=servico,
                    package_name="app.escalada.croquis",
                    listings_json=arq_listings,
                    dir_screenshots=dir_shots,
                    criador_midia=_MidiaFake,
                )
            self.assertEqual(servico.registro, [])

    def test_rejeita_credencial_invalida_e_contagem_de_screenshots_divergente(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            raiz = Path(tmp)
            arq_listings, dir_shots = _criar_lote_valido(raiz)
            with self.assertRaises(ValueError):
                publicador.preparar_arquivo_credencial_temp("!!!invalido!!!", raiz)
            with self.assertRaises(ValueError):
                publicador.preparar_arquivo_credencial_temp(json.dumps({}), raiz)
            (dir_shots / "ar" / "05_tela_5.png").unlink()
            with self.assertRaises(ValueError):
                publicador.validar_lote_publicacao(arq_listings, dir_shots)


if __name__ == "__main__":
    unittest.main()
