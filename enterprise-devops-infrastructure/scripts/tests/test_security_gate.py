"""Synthetic fixtures test the gate logic, not actual vulnerability findings."""
import importlib.util
import pathlib
import unittest

spec = importlib.util.spec_from_file_location("security_gate", pathlib.Path(__file__).resolve().parents[1] / "security_gate.py")
gate = importlib.util.module_from_spec(spec)
spec.loader.exec_module(gate)


def report(vulns):
    return {"SchemaVersion": 2, "Results": [{"Target": "synthetic test fixture", "Vulnerabilities": vulns}]}


class GateTests(unittest.TestCase):
    def test_clean(self):
        self.assertEqual(gate.evaluate(report(None)), ([], []))

    def test_fixable_critical(self):
        v = dict(VulnerabilityID="TEST-1", PkgName="demo", Severity="CRITICAL", InstalledVersion="1", FixedVersion="2")
        high, fixable = gate.evaluate(report([v]))
        self.assertEqual(len(high), 1)
        self.assertEqual(len(fixable), 1)

    def test_unfixed_high_reported(self):
        v = dict(VulnerabilityID="TEST-2", PkgName="demo", Severity="HIGH", InstalledVersion="1", FixedVersion="")
        high, fixable = gate.evaluate(report([v]))
        self.assertEqual(len(high), 1)
        self.assertFalse(fixable)

    def test_missing_report_targets(self):
        with self.assertRaises(ValueError):
            gate.evaluate({"SchemaVersion": 2, "Results": []})

    def test_malformed_entry(self):
        with self.assertRaises(ValueError):
            gate.evaluate(report([{}]))
