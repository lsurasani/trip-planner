defmodule TripPlannerWeb.TripLive do
  use TripPlannerWeb, :live_view

  def mount(_params, _session, socket) do
    {:ok,
     assign(socket,
       form: to_form(%{"location" => "", "days" => "7", "description" => ""}),
       loading: false,
       tick: 0,
       destinations: [],
       current_index: 0,
       error: nil
     )}
  end

  def handle_event("plan_trip", params, socket) do
    %{"location" => location, "days" => days, "description" => description} = params

    if String.trim(location) == "" or String.trim(description) == "" do
      {:noreply, assign(socket, error: "Please fill in your location and trip description.")}
    else
      trip = %TripPlanner.Trip{location: location, days: days, description: description}
      pid = self()

      Task.start(fn -> TripPlanner.Prompt.plan(trip, pid) end)
      {:ok, timer_ref} = :timer.send_interval(1000, self(), :tick)

      {:noreply,
       assign(socket, loading: true, tick: 0, destinations: [], error: nil, timer_ref: timer_ref)}
    end
  end

  def handle_event("reset", _params, socket) do
    {:noreply,
     assign(socket,
       loading: false,
       tick: 0,
       destinations: [],
       current_index: 0,
       error: nil,
       form: to_form(%{"location" => "", "days" => "7", "description" => ""})
     )}
  end

  def handle_event("prev_destination", _params, socket) do
    {:noreply, assign(socket, current_index: max(0, socket.assigns.current_index - 1))}
  end

  def handle_event("next_destination", _params, socket) do
    max_index = max(0, length(socket.assigns.destinations) - 1)
    {:noreply, assign(socket, current_index: min(max_index, socket.assigns.current_index + 1))}
  end

  def handle_info(:tick, socket) do
    {:noreply, assign(socket, tick: socket.assigns.tick + 1)}
  end

  def handle_info({:claude_destination, block}, socket) do
    {:noreply, assign(socket, destinations: socket.assigns.destinations ++ [block])}
  end

  def handle_info(:claude_done, socket) do
    :timer.cancel(socket.assigns.timer_ref)
    {:noreply, assign(socket, loading: false)}
  end

  def handle_info({:claude_error, reason}, socket) do
    :timer.cancel(socket.assigns.timer_ref)
    {:noreply, assign(socket, loading: false, error: "Something went wrong: #{reason}")}
  end

end
