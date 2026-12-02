defmodule BeamProbeEventBuffer do
  @moduledoc """
  In-memory FIFO event buffer with an optional persistence callback.

  Configure `:event_callback` under `:iasc_beam_probe_collector` as
  `{module, function}` to call that function with each event map.
  """

  use GenServer
  require Logger

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @impl true
  def init(opts) do
    callback =
      Keyword.get(
        opts,
        :event_callback,
        Application.get_env(:iasc_beam_probe_collector, :event_callback)
      )

    validate_callback!(callback)
    {:ok, %{events: :queue.new(), callback: callback}}
  end

  @impl true
  def handle_cast({:ingest, event}, state) do
    invoke_callback(state.callback, event)
    {:noreply, %{state | events: :queue.in(event, state.events)}}
  end

  @impl true
  def handle_call(:events, _from, state) do
    {:reply, :queue.to_list(state.events), state}
  end

  def handle_call(:clear, _from, state) do
    {:reply, :ok, %{state | events: :queue.new()}}
  end

  @doc "Submits an event map to the in-memory buffer and configured callback."
  def ingest(%{event: _} = event) do
    GenServer.cast(__MODULE__, {:ingest, event})
    :ok
  end

  def ingest(event), do: {:error, {:invalid_event, event}}

  @doc "Returns buffered event maps in arrival order."
  def events, do: GenServer.call(__MODULE__, :events)

  @doc "Removes all events from the in-memory buffer."
  def clear, do: GenServer.call(__MODULE__, :clear)

  defp validate_callback!(nil), do: :ok

  defp validate_callback!({module, function})
       when is_atom(module) and is_atom(function),
       do: :ok

  defp validate_callback!(_callback) do
    raise ArgumentError, "event_callback must be nil or a {module, function} tuple"
  end

  defp invoke_callback(nil, _event), do: :ok

  defp invoke_callback({module, function}, event) do
    case apply(module, function, [event]) do
      :ok ->
        :ok

      {:error, reason} ->
        Logger.error("Beam probe event callback failed: #{inspect(reason)}")

      other ->
        Logger.error("Beam probe event callback returned an unexpected value: #{inspect(other)}")
    end
  end
end
