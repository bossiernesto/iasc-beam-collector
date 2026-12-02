defmodule BeamProbeCollector do
  @moduledoc """
  Receives normalized events sent by `iasc_beam_probe` and submits them to the
  collector's event buffer.
  """

  use GenServer
  require Logger

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: :beam_probe_collector)
  end

  @impl true
  def init(_opts), do: {:ok, %{}}

  @impl true
  def handle_info({:beam_probe_event, %{event: _event} = event}, state) do
    :ok = BeamProbeEventBuffer.ingest(event)
    {:noreply, state}
  end

  def handle_info({:beam_probe_event, event}, state) do
    Logger.warning("Ignoring invalid beam probe event: #{inspect(event)}")
    {:noreply, state}
  end

  def handle_info(_message, state), do: {:noreply, state}
end
