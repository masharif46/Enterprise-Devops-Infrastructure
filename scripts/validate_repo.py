"""Lightweight static checks; not a substitute for vendor CLI validators."""
from pathlib import Path
import ast
import json
import subprocess
import xml.etree.ElementTree as ET
import yaml

root = Path(__file__).resolve().parents[1]
counts = dict(yaml=0, python=0, bash=0, json=0, svg=0)
for path in sorted(root.rglob("*")):
    if not path.is_file() or any(p in {".venv", ".git", ".terraform", "__pycache__", ".pytest_cache", "raw"} for p in path.relative_to(root).parts):
        continue
    if path.suffix in {".yaml", ".yml"} and "templates" not in path.parts:
        list(yaml.safe_load_all(path.read_text()))
        counts["yaml"] += 1
    elif path.suffix == ".py":
        ast.parse(path.read_text(), filename=str(path))
        counts["python"] += 1
    elif path.suffix == ".sh":
        subprocess.run(["bash", "-n", str(path)], check=True)
        counts["bash"] += 1
    elif path.suffix == ".json":
        json.loads(path.read_text())
        counts["json"] += 1
    elif path.suffix == ".svg":
        ET.parse(path)
        counts["svg"] += 1
print("Static checks passed:", counts)
print("Helm templates, Terraform provider semantics, Ansible and live deployments require their respective tools.")
