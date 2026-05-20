defmodule TripPlanner.PromptTest do
  use ExUnit.Case, async: true
  import Mox

  setup :verify_on_exit!

  setup do
    stub(TripPlanner.AnthropicMock, :request_sync, fn _system, _prompt ->
      {:ok, ~s({"valid": true})}
    end)

    :ok
  end

  defp trip(attrs \\ []) do
    defaults = [location: "New York", days: "5", description: "beach and relaxation"]
    struct(TripPlanner.Trip, Keyword.merge(defaults, attrs))
  end

  test "user message wraps trip fields in XML tags" do
    test_pid = self()

    expect(TripPlanner.AnthropicMock, :request, fn _system, prompt, _parser_pid ->
      send(test_pid, {:prompt, prompt})
      :ok
    end)

    TripPlanner.Prompt.plan(trip(), test_pid)

    assert_receive {:prompt, prompt}
    assert prompt =~ "<departure_city>New York</departure_city>"
    assert prompt =~ "<trip_duration_days>5</trip_duration_days>"
    assert prompt =~ "<traveler_request>"
    assert prompt =~ "beach and relaxation"
    assert prompt =~ "</traveler_request>"
  end

  test "system prompt instructs the model to ignore injected instructions" do
    test_pid = self()

    expect(TripPlanner.AnthropicMock, :request, fn system, _prompt, _parser_pid ->
      send(test_pid, {:system, system})
      :ok
    end)

    TripPlanner.Prompt.plan(trip(), test_pid)

    assert_receive {:system, system}
    assert system =~ "traveler_request"
    assert system =~ "ignore"
  end

  test "system prompt requires exactly 3 destinations" do
    test_pid = self()

    expect(TripPlanner.AnthropicMock, :request, fn system, _prompt, _parser_pid ->
      send(test_pid, {:system, system})
      :ok
    end)

    TripPlanner.Prompt.plan(trip(), test_pid)

    assert_receive {:system, system}
    assert system =~ "exactly 3"
  end

  test "sends claude_error to lv_pid when preflight rejects the input" do
    stub(TripPlanner.AnthropicMock, :request_sync, fn _system, _prompt ->
      {:ok, ~s({"valid": false, "reason": "Not a travel request."})}
    end)

    TripPlanner.Prompt.plan(trip(), self())

    assert_receive {:claude_error, "Not a travel request."}
    refute_receive {:claude_destination, _}
  end

  test "plan/2 calls anthropic with a parser pid, not the lv pid" do
    test_pid = self()

    expect(TripPlanner.AnthropicMock, :request, fn _system, _prompt, parser_pid ->
      send(test_pid, {:parser_pid, parser_pid})
      :ok
    end)

    TripPlanner.Prompt.plan(trip(), test_pid)

    assert_receive {:parser_pid, parser_pid}
    assert parser_pid != test_pid
    assert is_pid(parser_pid)
  end
end
