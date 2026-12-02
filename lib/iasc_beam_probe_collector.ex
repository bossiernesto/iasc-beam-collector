defmodule IascBeamProbeCollector do
  @moduledoc """
  Application entry point for the BEAM probe collector.
  """

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      BeamProbeEventBuffer,
      BeamProbeCollector
    ]

    Supervisor.start_link(children,
      strategy: :one_for_one,
      name: IascBeamProbeCollector.Supervisor
    )
  end

  @doc """
  Hello world.

  ## Examples

      iex> IascBeamProbeCollector.hello()
      :world

  """
  def hello do
    :world
  end
end
