VERDICT: PASS

## Findings
None.

## Notes
- The notice goes through `Txt.t`, and the Ukrainian and English texts match. It is short enough for one line on the list page. It is orange and sits right under the header, so the user can see why their custom address is not used.
- The README Troubleshooting row matches the spec. The row shows the Ukrainian text and the English meaning, like the other rows.
- Flow is unchanged. The list page is reached and left the same way as before, and BACK still works.
- No new settings, notifications or menu items. An empty setting falls back to the default without a notice, as the spec says.
- The notice is only on the list page. A user who looks only at the main page or the glance will not see why a proxy address is not used. This is intended by the spec.
- AC6 (simulator check) is manual and was not run here. On a round screen the extra line may hide the "updated" line when a day has three or more intervals. The spec accepts this.
