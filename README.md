# IascBeamProbeCollector

`IascBeamProbeCollector` receives normalized `{:beam_probe_event, event_map}`
messages from [`iasc_beam_probe`](../iasc_beam_probe/README.md). The collector is
registered locally as `:beam_probe_collector`; it buffers events in memory in
arrival order and can optionally call a configured persistence function.

For the supervisor layout, event flow, callback behavior, and delivery
considerations, see [ARCHITECTURE.adoc](ARCHITECTURE.adoc).

Configure the probe in each observed application's `config/config.exs` to use
the collector's distributed node name and registered process:

```elixir
config :iasc_beam_probe, EventForwarder,
  observer_node: :"collector@127.0.0.1",
  observer_name: :beam_probe_collector
```

Start the collector with the matching node name, for example:

```shell
elixir --name collector@127.0.0.1 -S mix run --no-halt
```

Process lifecycle events, `:nodeup`/`:nodedown` notifications, and
`:node_metrics` snapshots are kept as event maps in the same FIFO buffer. Read
or clear the buffer with `BeamProbeEventBuffer.events/0` and
`BeamProbeEventBuffer.clear/0`.

To also persist events, configure a function that accepts one event map and
returns `:ok` (or `{:error, reason}`):

```elixir
config :iasc_beam_probe_collector, :event_callback,
  {MyApp.EventPersistence, :persist}
```

Callback errors are logged; events remain in the in-memory buffer. The buffer
is volatile and is lost when the collector restarts.

## Installation

If [available in Hex](https://hex.pm/docs/publish), the package can be installed
by adding `iasc_beam_probe_collector` to your list of dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:iasc_beam_probe_collector, "~> 0.1.0"}
  ]
end
```

Documentation can be generated with [ExDoc](https://github.com/elixir-lang/ex_doc)
and published on [HexDocs](https://hexdocs.pm). Once published, the docs can
be found at <https://hexdocs.pm/iasc_beam_probe_collector>.

