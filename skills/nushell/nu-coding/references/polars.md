# Polars plugin

Use it only when native commands are measurably too slow on large tabular data, and ask the user before switching: the plugin is installed and registered separately (`plugin add`, then `plugin use polars`), and its commands differ from the builtins. Native table commands stay the default for small and one-off data.

## Pattern

Stay lazy: open or convert to a lazy frame, chain expressions, collect once at the end.

```nu
polars open events.parquet                      # lazy by default for CSV, Parquet, NDJSON
| polars filter ((polars col status) == "active")
| polars group-by service
| polars agg [(polars col latency | polars mean)]
| polars collect
| polars into-nu                                # back to a Nushell table
```

- `polars open` reads CSV, JSON, NDJSON, Arrow, Avro, and Parquet; `--eager` makes an eager frame. Existing Nushell data: `polars into-df`, then `polars into-lazy`.
- Write with `polars save out.parquet` rather than collecting into Nushell first.
- Filter and compute with expressions (`polars col`, `polars lit`, `polars when ... | polars otherwise`), not closures: a closure pulls every row back into Nushell.

## Check

Run `help polars <command>` against the installed plugin: its commands change between Nushell versions, and the plugin version must match `nu`'s.
