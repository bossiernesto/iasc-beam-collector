defmodule IascBeamProbeCollectorTest do
  use ExUnit.Case
  doctest IascBeamProbeCollector

  setup do
    :ok = BeamProbeEventBuffer.clear()
    :ok
  end

  test "greets the world" do
    assert IascBeamProbeCollector.hello() == :world
  end

  test "starts a locally registered collector and event buffer under supervision" do
    assert Process.whereis(:beam_probe_collector)
    assert Process.whereis(BeamProbeEventBuffer)

    children =
      IascBeamProbeCollector.Supervisor
      |> Supervisor.which_children()
      |> Enum.map(&elem(&1, 0))

    assert Enum.sort(children) == Enum.sort([BeamProbeCollector, BeamProbeEventBuffer])
  end

  test "routes process, node connection, and node metrics events into the buffer" do
    events = [
      %{event: :spawn, node: node(), pid: self(), occurred_at: 1},
      %{event: :nodeup, node: node(), remote_node: :worker@host, occurred_at: 2},
      %{event: :nodedown, node: node(), remote_node: :worker@host, occurred_at: 3},
      %{event: :node_metrics, node: node(), process_count: 10, occurred_at: 4}
    ]

    Enum.each(events, &send(:beam_probe_collector, {:beam_probe_event, &1}))

    assert_eventually(fn -> BeamProbeEventBuffer.events() == events end)
  end

  test "ignores beam probe messages that do not contain a normalized event" do
    send(:beam_probe_collector, {:beam_probe_event, %{node: node()}})
    send(:beam_probe_collector, :unrelated)

    assert %{} = :sys.get_state(:beam_probe_collector)
    assert BeamProbeEventBuffer.events() == []
  end

  test "invokes the configured persistence callback for each event" do
    event = %{event: :nodedown, node: node(), remote_node: :worker@host}
    assert {:ok, state} = BeamProbeEventBuffer.init(event_callback: {__MODULE__, :persist})

    assert {:noreply, _state} =
             BeamProbeEventBuffer.handle_cast({:ingest, event}, state)

    assert_receive {:persisted, ^event}
  end

  def persist(event) do
    send(self(), {:persisted, event})
    :ok
  end

  defp assert_eventually(predicate, timeout_ms \\ 1_000) do
    deadline = System.monotonic_time(:millisecond) + timeout_ms
    assert_eventually_until(predicate, deadline)
  end

  defp assert_eventually_until(predicate, deadline) do
    if predicate.() do
      :ok
    else
      if System.monotonic_time(:millisecond) >= deadline do
        flunk("condition was not met before the timeout")
      end

      Process.sleep(10)
      assert_eventually_until(predicate, deadline)
    end
  end
end
