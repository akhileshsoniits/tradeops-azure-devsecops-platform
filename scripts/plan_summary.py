"""Only publish resource actions; reject deletes/replacements and drift in the action set."""
import argparse, hashlib, json, os
from pathlib import Path

parser=argparse.ArgumentParser()
parser.add_argument("file")
parser.add_argument("--github", action="store_true")
parser.add_argument("--verify")
args=parser.parse_args()
doc=json.loads(Path(args.file).read_text())
actions=sorted((c["address"], c["change"]["actions"]) for c in doc.get("resource_changes",[])
               if c.get("mode")=="managed" and c["change"]["actions"]!=["no-op"])
digest=hashlib.sha256(json.dumps(actions,separators=(",",":")).encode()).hexdigest()
for address, changes in actions:
    print(address, ", ".join(changes))
if any("delete" in action for _,action in actions):
    raise SystemExit("Destructive change blocked: review and run approved manual procedure")
if args.verify is not None and args.verify != digest:
    raise SystemExit("Resource action set changed since plan; restart review")
if args.github:
    with open(os.environ["GITHUB_OUTPUT"],"a") as out: out.write(f"fingerprint={digest}\n")
    with open(os.environ["GITHUB_STEP_SUMMARY"],"a") as out:
        out.write("### Proposed resource actions (no attributes)\n\n")
        out.write("\n".join(f"- `{address}`: {', '.join(changes)}" for address,changes in actions) or "No managed resource changes.")
        out.write("\n\nReview actual plan securely; public action-set summary does not compare attribute values.\n")
