# spec/routing/legacy_work_routes_spec.rb
require "rails_helper"

RSpec.describe "Legacy work routes", type: :routing do
  it "does not route recordings or scores directly under works" do
    expect(get: "/works/1/recordings").not_to be_routable
    expect(get: "/works/1/scores").not_to be_routable
  end
end
