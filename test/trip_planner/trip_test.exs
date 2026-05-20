defmodule TripPlanner.TripTest do
  use ExUnit.Case, async: true

  test "creates a struct with valid fields" do
    trip = %TripPlanner.Trip{location: "NYC", days: "5", description: "relax"}
    assert trip.location == "NYC"
    assert trip.days == "5"
    assert trip.description == "relax"
  end

  test "raises when required fields are missing" do
    assert_raise ArgumentError, fn ->
      struct!(TripPlanner.Trip, location: "NYC")
    end
  end
end
