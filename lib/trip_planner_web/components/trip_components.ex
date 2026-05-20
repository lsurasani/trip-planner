defmodule TripPlannerWeb.TripComponents do
  use Phoenix.Component

  @status_messages [
    "Searching for destinations...",
    "Researching travel logistics...",
    "Checking flight options...",
    "Building your itinerary...",
    "Adding the finishing touches..."
  ]

  attr :tick, :integer, required: true

  def loading_indicator(assigns) do
    ~H"""
    <div class="card bg-base-100 shadow-xl max-w-2xl mx-auto">
      <div class="card-body gap-4">
        <p class="text-center font-medium text-base-content/70">{status_message(@tick)}</p>
        <progress class="progress progress-primary w-full" value={progress(@tick)} max="100">
        </progress>
      </div>
    </div>
    """
  end

  defp status_message(tick) do
    Enum.at(@status_messages, min(div(tick, 8), length(@status_messages) - 1))
  end

  defp progress(tick) do
    min(90, tick * 2)
  end
end
