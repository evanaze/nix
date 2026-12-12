# Provisioned Grafana dashboards

Drop dashboard JSON files here (one file per dashboard). They are
provisioned into Grafana via `services.grafana.provision.dashboards`
(see `../default.nix`).

## Exporting an existing dashboard from the UI

1. Open the dashboard in Grafana.
2. Dashboard settings (⚙, top right) → **JSON Model**.
3. Copy the JSON and save it here as `<name>.json`.

Export via **Share → Export** also works, but **uncheck** "Export for
sharing externally" so the `uid` and datasource references are kept —
that keeps the provisioned copy replacing the database copy cleanly.

## Notes

- Each dashboard JSON must contain a unique `uid` and `title`.
- Provisioned dashboards are read-only in the UI by default
  (`allowUiUpdates = false`); edit the JSON here and redeploy instead.
- Deleting a JSON file here deletes the dashboard from Grafana on the
  next deploy (`disableDeletion = false`).
