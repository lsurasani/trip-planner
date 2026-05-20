defmodule TripPlannerWeb.TripLiveTest do
  use TripPlannerWeb.ConnCase, async: false
  import Phoenix.LiveViewTest
  import Mox

  setup :set_mox_global
  setup :verify_on_exit!

  defp submit_valid_form(view) do
    view
    |> form("form", %{location: "NYC", days: "5", description: "beach and relaxation"})
    |> render_submit()
  end

  describe "mount" do
    test "shows the form on initial load", %{conn: conn} do
      {:ok, _view, html} = live(conn, "/")
      assert html =~ "Where are you leaving from?"
      refute html =~ "Searching for destinations"
    end
  end

  describe "form validation" do
    test "shows error when location is blank", %{conn: conn} do
      {:ok, view, _html} = live(conn, "/")

      html =
        view
        |> form("form", %{location: "   ", days: "5", description: "beaches"})
        |> render_submit()

      assert html =~ "Please fill in your location and trip description."
    end

    test "shows error when description is blank", %{conn: conn} do
      {:ok, view, _html} = live(conn, "/")

      html =
        view
        |> form("form", %{location: "NYC", days: "5", description: "   "})
        |> render_submit()

      assert html =~ "Please fill in your location and trip description."
    end
  end

  describe "trip planning" do
    test "shows loading indicator after valid submission", %{conn: conn} do
      stub(TripPlanner.AnthropicMock, :request, fn _prompt, _pid -> :ok end)

      {:ok, view, _html} = live(conn, "/")
      submit_valid_form(view)

      html = render(view)
      assert html =~ "Searching for destinations"
      refute html =~ "Where are you leaving from?"
    end

    test "renders destination cards as they arrive", %{conn: conn} do
      stub(TripPlanner.AnthropicMock, :request, fn _prompt, _pid -> :ok end)

      {:ok, view, _html} = live(conn, "/")
      submit_valid_form(view)

      send(view.pid, {:claude_destination, "## Destination 1: Paris, France\nCity of light."})

      assert render(view) =~ "Paris"
    end

    test "clears loading indicator when done", %{conn: conn} do
      stub(TripPlanner.AnthropicMock, :request, fn _prompt, _pid -> :ok end)

      {:ok, view, _html} = live(conn, "/")
      submit_valid_form(view)

      send(view.pid, {:claude_destination, "## Destination 1: Paris, France\nCity of light."})
      send(view.pid, :claude_done)

      html = render(view)
      refute html =~ "Searching for destinations"
      assert html =~ "Paris"
      assert html =~ "Start over"
    end

    test "shows error and stops loading on claude_error", %{conn: conn} do
      stub(TripPlanner.AnthropicMock, :request, fn _prompt, _pid -> :ok end)

      {:ok, view, _html} = live(conn, "/")
      submit_valid_form(view)

      send(view.pid, {:claude_error, "timeout"})

      html = render(view)
      assert html =~ "Something went wrong"
      refute html =~ "Searching for destinations"
    end
  end

  describe "reset" do
    test "returns to the form after viewing destinations", %{conn: conn} do
      stub(TripPlanner.AnthropicMock, :request, fn _prompt, _pid -> :ok end)

      {:ok, view, _html} = live(conn, "/")
      submit_valid_form(view)

      send(view.pid, {:claude_destination, "## Destination 1: Paris, France\nCity of light."})
      send(view.pid, :claude_done)

      render_click(view, "reset")

      html = render(view)
      assert html =~ "Where are you leaving from?"
      refute html =~ "Paris"
    end
  end
end
