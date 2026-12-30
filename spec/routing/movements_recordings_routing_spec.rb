# spec/routing/movements_recordings_routing_spec.rb
require "rails_helper"

RSpec.describe "Movement recordings routing", type: :routing do
  context "nested under movements" do
    it "routes GET /movements/:movement_id/recordings to recordings#index" do
      expect(get: "/movements/1/recordings").to route_to("recordings#index", movement_id: "1")
    end

    it "routes POST /movements/:movement_id/recordings to recordings#create" do
      expect(post: "/movements/1/recordings").to route_to("recordings#create", movement_id: "1")
    end

    it "routes GET /movements/:movement_id/recordings/new to recordings#new" do
      expect(get: "/movements/1/recordings/new").to route_to("recordings#new", movement_id: "1")
    end
  end

  context "shallow member routes" do
    it "routes GET /recordings/:id/edit to recordings#edit" do
      expect(get: "/recordings/2/edit").to route_to("recordings#edit", id: "2")
    end

    it "routes GET /recordings/:id to recordings#show" do
      expect(get: "/recordings/2").to route_to("recordings#show", id: "2")
    end

    it "routes PATCH /recordings/:id to recordings#update" do
      expect(patch: "recordings/2").to route_to("recordings#update", id: "2")
    end

    it "routes PUT /recordings/:id to recordings#update" do
      expect(put: "/recordings/2").to route_to("recordings#update", id: "2")
    end

    it "routes DELETE /recordings/:id to recordings#destroy" do
      expect(delete: "/recordings/2").to route_to("recordings#destroy", id: "2")
    end
  end
end
