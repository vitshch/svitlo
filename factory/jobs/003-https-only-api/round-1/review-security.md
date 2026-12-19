VERDICT: PASS

## Findings
None.

## Notes
- Network: `Fetcher` still gets its address only from `Settings.url()` (Fetcher.mc:17). No other code reads `apiUrl` for a request. `DEFAULT_URL` and the `properties.xml` default are both https. No new hosts, request options are unchanged, and `queue` is still passed through the `makeWebRequest` params dictionary, so the SDK encodes it.
- Untrusted settings value: `isHttpsUrl` and `urlIgnored` check for null and call `toString()` before `length()` and `substring()`. `substring(0, 8)` only runs after `length() > 8`, so a short value cannot index out of range. A Number or Boolean in `apiUrl` becomes a non-https string and falls back safely. There are no loops, so nothing can freeze the watch.
- The scheme check is a prefix match only. Leading whitespace (`" https://…"`) is rejected: the app falls back to the default and shows the notice, so it fails safe. A value like `"https://<garbage>"` passes and makes `makeWebRequest` return an error code, which is the same as before this change and does not crash. Validating the host is out of scope in the spec.
- The check does not cover a custom https server that redirects to http. Whether redirects are followed is decided by the phone, and the spec puts this out of scope. Not blocking.
- `drawDays` reads `Settings.get("apiUrl", null)` on every redraw. This is cheap, and the code is not in the background or glance path.
- Manifest, permissions and `proxy/worker.js` are unchanged. The diff contains no secrets, keys or personal data. The tests use only placeholder hosts (`x.dev`, `my.workers.dev`).
