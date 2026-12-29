# spec/routing/movements_scores_routing_spec.rb
require "rails_helper"

RSpec.describe "Movement scores routing", type: :routing do
  context "nested under movements" do
    it "routes GET /movements/:movement_id/scores to scores#index" do
      expect(get: "/movements/1/scores").to route_to("scores#index", movement_id: "1")
    end

    it "routes POST /movements/:movement_id/scores to scores#create" do
      expect(post: "/movements/1/scores").to route_to("scores#create", movement_id: "1")
    end

    it "routes GET /movements/:movement_id/scores/new to scores#new" do
      expect(get: "/movements/1/scores/new").to route_to("scores#new", movement_id: "1")
    end
  end

  context "shallow member routes" do
    it "routes GET /scores/:id/edit to scores#edit" do
      expect(get: "/scores/2/edit").to route_to("scores#edit", id: "2")
    end

    it "routes GET /scores/:id to scores#show" do
      expect(get: "/scores/2").to route_to("scores#show", id: "2")
    end

    it "routes PATCH /scores/:id to scores#update" do
      expect(patch: "/scores/2").to route_to("scores#update", id: "2")
    end

    it "routes PUT /scores/:id to scores#update" do
      expect(put: "/scores/2").to route_to("scores#update", id: "2")
    end

    it "routes DELETE /scores/:id to scores#destroy" do
      expect(delete: "/scores/2").to route_to("scores#destroy", id: "2")
    end
  end
end
