defmodule TripPlanner.Trip do
  @enforce_keys [:location, :days, :description]
  defstruct [:location, :days, :description]
end
