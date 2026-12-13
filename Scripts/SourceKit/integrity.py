"""File checks shared between the private assembler and the extracted source kit."""
from hashlib import file_digest
from pathlib import Path
import json

HERE = Path(__file__).resolve().parent
PINS = json.loads((HERE / "inputs.json").read_text())
NAME = (f"ChessNotationFluency-{PINS['version']}-b{PINS['build']}-"
        f"{PINS['revisions']['ChessNotationFluency'][:12]}-source")


def require(condition, message):
    if not condition:
        raise ValueError(message)


def sha(path, algorithm="sha256"):
    with path.open("rb") as f:
        return file_digest(f, algorithm).hexdigest()


def check(path, digest):
    require(path.is_file() and not path.is_symlink() and sha(path) == digest,
            f"Missing or mismatched file: {path}")


def files(root):
    for path in sorted(root.rglob("*"), key=str):
        rel = path.relative_to(root)
        require(not path.is_symlink() and (path.is_file() or path.is_dir()),
                f"Unexpected link or special file: {rel}")
        require(not set(rel.parts).intersection({".git", ".build", "xcuserdata", "node_modules",
                                                "__pycache__", "DerivedData", ".DS_Store"}),
                f"Local state: {rel}")
        require(not str(rel).lower().endswith((".p12", ".p8", ".mobileprovision", ".provisionprofile",
                                               ".pfx", ".pem", ".cer", ".certsigningrequest", ".key",
                                               ".dylib", ".a", ".dll", ".exe", ".app", ".jar", ".so",
                                               ".xcarchive", ".pkg", ".ipa", ".xcuserstate", ".pyc"))
                and not any(c in str(rel) for c in "\n\r\\"), f"Unexpected file: {rel}")
        if path.is_file() and str(rel) != "SHA256SUMS":
            yield path


def manifest(root):
    return "".join(f"{sha(p)}  ./{p.relative_to(root)}\n" for p in files(root))


def verify(root):
    content = (root / "SHA256SUMS").read_text()
    require(content == manifest(root), "Contents differ from SHA256SUMS; use a fresh extraction.")
    print(f"Verified {len(content.splitlines())} source files.", flush=True)
