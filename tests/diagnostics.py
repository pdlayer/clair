"""Positions des diagnostics : python3 tests/diagnostics.py /chemin/vers/clair."""
from pathlib import Path
import subprocess
import sys
import tempfile

compiler = Path(sys.argv[1]).resolve()


def write(path, content):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")
    return path


def error(main, code, file=None, line=None, token=None, mode="vérifier"):
    cmd = [compiler, mode, main]
    if mode == "compiler":
        cmd.extend(["-o", main.parent / "sortie"])
    result = subprocess.run(cmd, text=True, capture_output=True)
    assert result.returncode != 0 and f"Erreur [{code}]" in result.stderr, result.stderr
    locations = [s for s in result.stderr.splitlines() if s.startswith("  --> ")]
    if file is None:
        assert not locations, result.stderr
    else:
        excerpt = file.read_text(encoding="utf-8").split("\n")[line-1].rstrip("\r")
        col = excerpt.index(token) + 1
        assert locations == [f"  --> {file}:{line}:{col}"], result.stderr
        assert "   | " + excerpt in result.stderr.splitlines()
        prefix = "".join("\t" if ch == "\t" else " " for ch in excerpt[:col-1])
        assert "   | " + prefix + "^" in result.stderr.splitlines(), result.stderr


with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp).resolve()
    main = root / "main.clr"
    # Unicode (code points, not UTF-8 bytes), tabs and multiline source.
    write(main, 'fonc principal() : e64 {\n\tfixe numéro = $\n\t0\n}\n')
    error(main, "E0002", main, 2, "$")
    write(main, 'fonc principal( : e64 { 0 }\n')
    error(main, "E0101", main, 1, ":")
    write(main, 'fonc principal() : e64 {\n    fixe numéro: Fantome = 0\n    0\n}\n')
    error(main, "E0204", main, 2, "Fantome")
    # A semantic failure in codegen must point to its actual expression.
    write(main, 'fonc principal() : e64 {\n    fixe numéro = 4\n    introuvable\n}\n')
    error(main, "E0209", main, 3, "introuvable", "compiler")
    # Nested imports and location preservation through generic instantiation.
    write(main, 'importer "premier/a.clr"\nfonc principal() : e64 { identité[e64](1) }\n')
    first = write(root / "premier/a.clr", 'importer "second/b.clr"\n')
    second = write(root / "premier/second/b.clr", 'fonc identité[T](x: T) : T {\n    fixe numéro: Fantome = 0\n    x\n}\n')
    for mode in ("vérifier", "compiler"):
        error(main, "E0204", second, 2, "Fantome", mode)
    write(second, 'fonc identité[T](x: T) : T {\n    fixe numéro = $\n    x\n}\n')
    error(main, "E0002", second, 2, "$")
    write(first, '\nimporter "absent.clr"\n')
    error(main, "E0021", first, 2, "importer")
    error(root / "source_absente.clr", "E0021")
    # Missing entry point is not tied to any existing token.
    write(main, "fonc autre() {}\n")
    error(main, "E0400", mode="compiler")
    # Contract diagnostics are anchored at the actual declared function.
    write(main, '@pile(1 oct)\nfonc petit() {}\nfonc principal() : e64 { 0 }\n')
    error(main, "E0309", main, 2, "fonc", "compiler")
    # No location for successful programs.
    write(main, "fonc principal() : e64 { 0 }\n")
    result = subprocess.run([compiler, "vérifier", main], text=True, capture_output=True)
    assert result.returncode == 0 and "  --> " not in result.stderr

print("diagnostics : lexer, parseur, typage, génération, contrats, imports et génériques : OK")
