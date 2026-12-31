import json, subprocess, tempfile, unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
class ToolTests(unittest.TestCase):
    def invoke(self, name, content, *args):
        with tempfile.TemporaryDirectory() as temp:
            p=Path(temp)/"input.json"
            p.write_text(json.dumps(content))
            return subprocess.run(["python3",str(ROOT/"scripts"/name),str(p),*args],text=True,capture_output=True)
    def test_release_values_valid(self):
        r=self.invoke("release_values.py",{"registry":"lab123.azurecr.io","source_sha":"a"*40,"images":{
          "trade-service":"sha256:"+"a"*64,"risk-service":"sha256:"+"b"*64,"reporting-service":"sha256:"+"c"*64}})
        self.assertEqual(r.returncode,0,r.stderr)
        self.assertEqual(json.loads(r.stdout)["registry"],"lab123.azurecr.io")
    def test_release_rejects_mutable_tag(self):
        self.assertNotEqual(self.invoke("release_values.py",{"registry":"lab123.azurecr.io","source_sha":"a"*40,"images":{
          "trade-service":"latest","risk-service":"sha256:"+"b"*64,"reporting-service":"sha256:"+"c"*64}}).returncode,0)
    def test_plan_rejects_delete(self):
        r=self.invoke("plan_summary.py",{"resource_changes":[{"address":"example.lab","mode":"managed","change":{"actions":["delete"]}}]})
        self.assertNotEqual(r.returncode,0)
    def test_plan_rejects_drift(self):
        r=self.invoke("plan_summary.py",{"resource_changes":[{"address":"example.lab","mode":"managed","change":{"actions":["create"]}}]},"--verify","not-the-fingerprint")
        self.assertNotEqual(r.returncode,0)
    def test_plan_create_allowed(self):
        self.assertEqual(self.invoke("plan_summary.py",{"resource_changes":[{"address":"example.lab","mode":"managed","change":{"actions":["create"]}}]}).returncode,0)
if __name__=="__main__": unittest.main()
