Generate environment release values from the verified release manifest using `python3 scripts/release_values.py release.json > helm/tradeops/environments/dev.release.yaml`.
Review the digest and commit through a pull request for GitOps.
The chart intentionally does not include real image digests before a release has been built and signed.
