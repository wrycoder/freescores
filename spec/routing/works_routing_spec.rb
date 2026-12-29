# spec/routing/works_routing_spec.rb
require "rails_helper"

RSpec.describe "Works routing", type: :routing do
  it "routes GET /works/search to works#search" do
    expect(get: "/works/search").to route_to("works#search")
  end
end
