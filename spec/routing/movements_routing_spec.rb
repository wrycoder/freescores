require "rails_helper"

RSpec.describe "Movements routing", type: :routing do
  it "routes PATCH /movements/:id/move_up to movements#move_up" do
    expect(patch: "/movements/42/move_up").to route_to(
      controller: "movements",
      action: "move_up",
      id: "42"
    )
  end

  it "routes PATCH /movements/:id/move_down to movements#move_down" do
    expect(patch: "/movements/42/move_down").to route_to(
      controller: "movements",
      action: "move_down",
      id: "42"
    )
  end

  it "generates move_up_movement_path and move_down_movement_path" do
    expect(move_up_movement_path(42)).to eq("/movements/42/move_up")
    expect(move_down_movement_path(42)).to eq("/movements/42/move_down")
  end
end
