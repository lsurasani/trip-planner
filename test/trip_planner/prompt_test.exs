defmodule TripPlanner.PromptTest do
  use ExUnit.Case, async: true
  import Mox

  setup :verify_on_exit!

  defp trip(attrs \\ []) do
    defaults = [location: "New York", days: "5", description: "beach and relaxation"]
    struct(TripPlanner.Trip, Keyword.merge(defaults, attrs))
  end

  test "prompt contains trip fields" do
    test_pid = self()

    expect(TripPlanner.AnthropicMock, :request, fn prompt, _parser_pid ->
      send(test_pid, {:prompt, prompt})
      :ok
    end)

    TripPlanner.Prompt.plan(trip(), test_pid)

    assert_receive {:prompt, prompt}
    assert prompt =~ "New York"
    assert prompt =~ "5"
    assert prompt =~ "beach and relaxation"
  end

  test "prompt asks for exactly 3 destinations" do
    test_pid = self()

    expect(TripPlanner.AnthropicMock, :request, fn prompt, _parser_pid ->
      send(test_pid, {:prompt, prompt})
      :ok
    end)

    TripPlanner.Prompt.plan(trip(), test_pid)

    assert_receive {:prompt, prompt}
    assert prompt =~ "3"
  end

  test "plan/2 calls anthropic with a parser pid, not the lv pid" do
    test_pid = self()

    expect(TripPlanner.AnthropicMock, :request, fn _prompt, parser_pid ->
      send(test_pid, {:parser_pid, parser_pid})
      :ok
    end)

    TripPlanner.Prompt.plan(trip(), test_pid)

    assert_receive {:parser_pid, parser_pid}
    assert parser_pid != test_pid
    assert is_pid(parser_pid)
  end
end
