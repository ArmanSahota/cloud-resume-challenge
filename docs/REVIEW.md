# Portfolio release

Copy frontend, docs and tools into the repository root on a review branch. Keep your existing backend, infrastructure and .github directories. Review the public PDF, employment dates, internship availability and badge links before merging. The first section of the site shows a measurement from the WebSocket opening to the first count message. It includes network and browser time.

For a local preview run `python -m http.server 8000 --directory frontend --bind 127.0.0.1` and open http://127.0.0.1:8000. Local previews leave the real counters disconnected. The simulation is local on every host. For the credential images, allow access to images.credly.com. The deployment link uses the public GitHub API over HTTPS and falls back to Actions history when unavailable.

## Test the deployment

1. Open a pull request to main. Check the backend test job and confirm both deploy jobs are skipped. Check that the intended frontend files appear in the diff.
2. Merge when ready. On the main push, inspect the 15 tests, updates to all four functions, S3 sync and CloudFront invalidation. Record the main commit SHA.
3. Update your local main. From the repository root run `python tools/verify_deploy.py` with the cloud-resume AWS profile signed in. Use `--ref SHA` for a specific fetched commit or `--frontend-only` to skip AWS. This compares Git contents to CloudFront files, the root page and deployed Lambda handlers. It briefly downloads code to memory via AWS CLI GetFunction. It makes no AWS writes. Matching handler code alone cannot prove an unchanged function was redeployed. Check the workflow logs too.
4. Open https://drlppvbkykx4i.cloudfront.net/ in a fresh browser session. Confirm the live connection and counts, then refresh the same tab. In developer tools, verify visit on first connection and getCount on refresh. A second independent session should increase live connections, then closing it should bring the count back down. Account for other visitors and disconnect delays.
5. Play the simulation. It should issue no WebSocket messages. Check the PDF, light mode, mobile navigation, project links and credential destinations.
6. If needed, revert the release commit in GitHub and let the pipeline redeploy. The existing S3 sync can leave extra unused files behind, so check any public files you intend to remove.
