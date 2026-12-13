"""Exercise the original Maia exporter without a network, token or user cache."""
import json
import os
from pathlib import Path
import subprocess
import sys

sys.dont_write_bytecode = True
from integrity import HERE, check, verify

kit = HERE.parent
verify(kit)
work = Path(sys.argv[1]).resolve()
work.mkdir(mode=0o700, parents=True, exist_ok=False)
models = kit / "MaiaEmbedded/Resources/Models"
model = json.loads((models / "maia3-79m.json").read_text())
revision = model["checkpointRevision"]
checkpoint = kit / model["checkpointFile"]
check(checkpoint, model["checkpointSHA256"])
hub = work / "hub"
repo = hub / "models--UofTCSSLab--Maia3-79M"
(repo / "refs").mkdir(parents=True)
(repo / "refs/main").write_text(revision)
snapshot = repo / "snapshots" / revision
snapshot.mkdir(parents=True)
(snapshot / checkpoint.name).symlink_to(checkpoint)
out = work / model["onnxFile"]
subprocess.run([sys.executable, "-B", kit / "mobile-maia/tool/export_maia3_onnx.py",
                "--model", "maia3-79m", "--output", out], cwd=work, check=True,
               env=dict(os.environ, PYTHONPATH=str(kit / "maia3"), PYTHONNOUSERSITE="1",
                        HF_HOME=str(work), HF_HUB_CACHE=str(hub), HF_HUB_OFFLINE="1",
                        HF_HUB_DISABLE_TELEMETRY="1", HF_HUB_DISABLE_IMPLICIT_TOKEN="1"))
check(out, model["onnxSHA256"])
check(models / out.name, model["onnxSHA256"])
print("Verified byte-identical Maia-3 ONNX export:", model["onnxSHA256"])
