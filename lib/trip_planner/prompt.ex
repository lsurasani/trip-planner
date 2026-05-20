defmodule TripPlanner.Prompt do
  def plan(%TripPlanner.Trip{} = trip, lv_pid) do
    parser_pid = TripPlanner.ResponseParser.start(lv_pid)
    anthropic = Application.get_env(:trip_planner, :anthropic, TripPlanner.Anthropic)

    trip
    |> build()
    |> anthropic.request(parser_pid)
  end

  defp build(%TripPlanner.Trip{location: location, days: days, description: description}) do
    """
    A traveler is departing from #{location} and wants to plan a #{days}-day trip. Here's what they're looking for:

    #{description}

    Please suggest exactly 3 potential destinations they could travel to. Consider travel logistics from #{location} where relevant (e.g. flight time, visa requirements, time zone impact).

    For each destination, use this exact structure:

    ## Destination [N]: [City/Region, Country]

    [One sentence overview of why this destination fits]

    ### Why you'll love it
    - [Reason 1 tied to the trip description]
    - [Reason 2 tied to the trip description]
    - [Reason 3 tied to the trip description]

    ### Things to consider
    Use markdown bullet points (lines starting with "- ") for each item:
    - [Potential drawback or challenge]
    - [Another practical consideration, e.g. travel time or cost from #{location}]

    ### #{days}-Day Sample Itinerary
    **Day 1:** [Activities]
    **Day 2:** [Activities]
    [Continue for all #{days} days...]

    ---

    Be specific, practical, and tailor each suggestion to the traveler's description.
    """
  end
end
