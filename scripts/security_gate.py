"""Evaluate an actual Trivy JSON image report; fail closed on missing/malformed data."""
import json
import sys
from pathlib import Path


def evaluate(report):
    if not isinstance(report, dict) or report.get("SchemaVersion") != 2:
        raise ValueError("Unsupported or missing Trivy JSON schema version")
    results = report.get("Results")
    if not isinstance(results, list) or not results:
        raise ValueError("Missing scan targets; cannot establish that a scan ran")
    high, fixable = [], []
    for target in results:
        if not isinstance(target, dict) or not target.get("Target"):
            raise ValueError("Invalid scan target")
        vulns = target.get("Vulnerabilities")
        if vulns is None:
            vulns = []
        if not isinstance(vulns, list):
            raise ValueError("Invalid vulnerability list")
        for v in vulns:
            if not isinstance(v, dict) or not all(v.get(k) for k in ("VulnerabilityID", "PkgName", "Severity")):
                raise ValueError("Malformed vulnerability entry")
            if v["Severity"].upper() in {"HIGH", "CRITICAL"}:
                item = (v["VulnerabilityID"], v["PkgName"], v.get("InstalledVersion", "?"), v.get("FixedVersion") or "", v["Severity"])
                high.append(item)
                if item[3].strip():
                    fixable.append(item)
    return high, fixable


def main(path):
    try:
        report = json.loads(Path(path).read_text())
        high, fixable = evaluate(report)
    except (OSError, ValueError, TypeError, AttributeError) as exc:
        print(f"BLOCKED: report unavailable or invalid: {exc}")
        return 2
    print(f"HIGH/CRITICAL findings: {len(high)}; fixable: {len(fixable)}")
    for cve, package, installed, fixed, severity in high:
        print(f"{severity} {cve} {package} {installed} -> {fixed or 'no fix listed'}")
    if fixable:
        print("BLOCKED: update affected packages or the base image, rebuild and rescan.")
        return 1
    print("PASS: no fixable HIGH/CRITICAL findings in this report. Review unfixed findings separately.")
    return 0


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("Usage: security_gate.py TRIVY_JSON")
    raise SystemExit(main(sys.argv[1]))
