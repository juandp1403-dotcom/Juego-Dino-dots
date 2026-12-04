"""Copia los .docx del autor a Markdown, para leerlos en GitHub. Uso: python tests/herramientas/documentos_a_md.py"""
import re
import zipfile
import xml.etree.ElementTree as ET
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
DOCUMENTOS = {"Diseños Juego Dino.docx": "DISENOS.md", "Historia del Juego 2D.docx": "HISTORIA.md"}
TITULOS = {"Ttulo1": "# ", "Subttulo": "## "}
W = "{http://schemas.openxmlformats.org/wordprocessingml/2006/main}"


def lineas(parrafo: ET.Element) -> list[str]:
	texto = ""
	for nodo in parrafo.iter():
		if nodo.tag == W + "t":
			texto += nodo.text or ""
		elif nodo.tag == W + "br":
			texto += "\n"
	return [t.strip() for t in texto.split("\n") if t.strip()]


def escapar(texto: str) -> str:
	texto = re.sub(r"([\`*_<>\[\]~|])", r"\\1", texto)
	return re.sub(r"^([#+-]|\d+(?=[.)]\s))", r"\\1" if not texto[0].isdigit() else r"\1\\", texto)


for origen, destino in DOCUMENTOS.items():
	xml = zipfile.ZipFile(RAIZ / origen).read("word/document.xml")
	salida: list[str] = []
	for parrafo in ET.fromstring(xml).iter(W + "p"):
		estilo = parrafo.find(f"{W}pPr/{W}pStyle")
		titulo = TITULOS.get(estilo.get(W + "val"), "") if estilo is not None else ""
		for i, linea in enumerate(lineas(parrafo)):   # tras un salto de línea, el título ya es texto normal
			salida.append((titulo if i == 0 else "") + escapar(linea))
	(RAIZ / "docs" / destino).write_text("\n\n".join(salida) + "\n", encoding="utf-8", newline="\n")
