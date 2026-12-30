"""Régressions des facettes : python3 tests/facettes.py /chemin/vers/clair."""
from pathlib import Path
import re
import subprocess
import sys
import tempfile

racine = Path(__file__).resolve().parent.parent
compilateur = Path(sys.argv[1]).resolve()
fixtures = racine / "tests" / "facettes"
erreurs = []
nombre = 0
cibles = (
    "x86_64-linux", "aarch64-linux", "x86_64-macos", "aarch64-macos",
    "x86_64-windows", "aarch64-windows", "x86_64-android", "aarch64-android",
    "x86_64-freebsd", "aarch64-freebsd", "x86_64-netbsd", "x86_64-openbsd", "x86_64-dragonfly",
)


def executer(args):
    return subprocess.run(
        [str(compilateur), *map(str, args)],
        cwd=racine, capture_output=True, encoding="utf-8", timeout=60,
    )


def verifier(condition, resultat, details):
    if not condition:
        raise AssertionError(
            f"{details}\ncode : {resultat.returncode}\n"
            f"stdout : {resultat.stdout}\nstderr : {resultat.stderr}"
        )


def positif(source, attendu, destination):
    res = executer(["vérifier", source])
    verifier(res.returncode == 0, res, "vérification refusée")
    res = executer(["compiler", source, "-o", destination, "--vérifier-mémoire"])
    verifier(res.returncode == 0, res, "compilation refusée")
    res = subprocess.run([str(destination)], capture_output=True, encoding="utf-8", timeout=30)
    verifier(
        res.returncode == 0 and not res.stderr and res.stdout == attendu.read_text(),
        res, f"sortie attendue : {attendu.read_text()!r}",
    )


def negatif(source, code, destination):
    # La vérification des programmes modulaires doit signaler aussi les
    # anciens noms globaux non résolus (E0209), pas seulement la compilation.
    commandes = [["vérifier", source], ["compiler", source, "-o", destination]]
    for commande in commandes:
        res = executer(commande)
        verifier(
            res.returncode != 0 and f"Erreur [{code}]" in res.stderr,
            res, f"{commande[0]} : diagnostic attendu : {code}",
        )
        if source.name == "alias_interne_E0330.clr":
            # Rapport sur le site d'utilisation réel, pas sur un nom interne
            # généré ni sur le fichier du module importé.
            ligne = source.read_text(encoding="utf-8").splitlines()[1]
            colonne = ligne.index("R.Source") + 1
            verifier(
                f"nom non exporté : R.Source" in res.stderr
                and f"  --> {source}:2:{colonne}" in res.stderr
                and f"   | {ligne}" in res.stderr
                and "   | " + " " * (colonne - 1) + "^" in res.stderr,
                res, f"{commande[0]} : emplacement du membre non exporté incorrect",
            )


def croise(source, cible, destination):
    res = executer(["compiler", source, "-o", destination, "--cible", cible,
                    "--vérifier-mémoire"])
    verifier(res.returncode == 0, res, f"compilation croisée {cible} refusée")


def test(nom, fonction, *args):
    global nombre
    nombre += 1
    try:
        fonction(*args)
    except (AssertionError, subprocess.TimeoutExpired, OSError) as exc:
        erreurs.append((nom, str(exc)))
        print(f"ÉCHEC {nom} : {exc}", file=sys.stderr)


with tempfile.TemporaryDirectory(prefix="clair_facettes_") as tmp:
    destination = Path(tmp) / "programme"
    for source in sorted(fixtures.glob("*.clr")):
        test(source.name, positif, source, source.with_suffix(".stdout"), destination)
    test("exemple", positif, racine / "examples" / "facettes" / "principal.clr",
         fixtures / "exemple.stdout", destination)
    for source in sorted((fixtures / "erreurs").glob("*.clr")):
        code = re.search(r"_(E\d{4})$", source.stem).group(1)
        test(source.name, negatif, source, code, destination)
    for cible in cibles:
        test(f"identités : {cible}", croise, fixtures / "identites.clr", cible, destination)

print(f"Facettes : {nombre-len(erreurs)}/{nombre} cas")
sys.exit(bool(erreurs))
