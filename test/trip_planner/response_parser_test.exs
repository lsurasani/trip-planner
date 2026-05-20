defmodule TripPlanner.ResponseParserTest do
  use ExUnit.Case, async: true

  alias TripPlanner.ResponseParser

  defp start_parser(), do: ResponseParser.start(self())

  test "forwards error to LiveView" do
    pid = start_parser()
    send(pid, {:claude_error, "timeout"})
    assert_receive {:claude_error, "timeout"}
  end

  test "sends claude_done after flushing remaining destinations" do
    pid = start_parser()

    send(pid, {:claude_chunk, "## Destination 1: Paris, France\nGreat city.\n"})
    send(pid, :claude_done)

    assert_receive {:claude_destination, block}
    assert block =~ "Paris"
    assert_receive :claude_done
  end

  test "streams complete destination blocks as they arrive" do
    pid = start_parser()

    send(pid, {:claude_chunk, "## Destination 1: Paris, France\nGreat city.\n"})
    send(pid, {:claude_chunk, "## Destination 2: Tokyo, Japan\nAmazing food.\n"})

    assert_receive {:claude_destination, block}
    assert block =~ "Paris"

    send(pid, :claude_done)

    assert_receive {:claude_destination, block}
    assert block =~ "Tokyo"
    assert_receive :claude_done
  end

  test "does not send a partial (last) block mid-stream" do
    pid = start_parser()

    send(pid, {:claude_chunk, "## Destination 1: Paris, France\nGreat city.\n## Dest"})

    refute_receive {:claude_destination, _}, 50
  end

  test "handles all three destinations" do
    pid = start_parser()

    send(pid, {:claude_chunk, "## Destination 1: Paris, France\nCity of light.\n"})
    send(pid, {:claude_chunk, "## Destination 2: Tokyo, Japan\nAmazing food.\n"})
    send(pid, {:claude_chunk, "## Destination 3: Lisbon, Portugal\nGreat weather.\n"})
    send(pid, :claude_done)

    assert_receive {:claude_destination, d1}
    assert_receive {:claude_destination, d2}
    assert_receive {:claude_destination, d3}
    assert_receive :claude_done

    assert d1 =~ "Paris"
    assert d2 =~ "Tokyo"
    assert d3 =~ "Lisbon"
  end
end
