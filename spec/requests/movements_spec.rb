require "rails_helper"

RSpec.describe "Movement reordering", type: :request do
  let(:genre) { create(:genre) }
  let(:work)  { create(:work, genre: genre) }

  let!(:m1) { create(:movement, work: work, title: "I. First", position: 1) }
  let!(:m2) { create(:movement, work: work, title: "II. Second", position: 2) }
  let!(:m3) { create(:movement, work: work, title: "III. Third", position: 3) }

  describe "GET /works/:work_id/movements/new" do
    it "returns http success when logged in" do
      log_in_through_controller

      get new_work_movement_path(work)

      expect(response).to have_http_status(:success)
    end

    it "rejects unauthenticated requests" do
      get new_work_movement_path(work)

      expect(response).to have_http_status(:unauthorized).or be_redirect
    end
  end

  describe "PATCH /movements/:id/move_up" do
    it "swaps positions with the preceding movement when logged in" do
      log_in_through_controller

      patch move_up_movement_path(m2)

      expect(response).to redirect_to(work_path(work))
      expect(m2.reload.position).to eq(1)
      expect(m1.reload.position).to eq(2)
      expect(m3.reload.position).to eq(3)
    end

    it "is a no-op when already at the top" do
      log_in_through_controller

      patch move_up_movement_path(m1)

      expect(response).to redirect_to(work_path(work))
      expect(work.movements.order(:position).pluck(:id)).to eq([m1.id, m2.id, m3.id])
    end

    it "rejects unauthenticated requests" do
      patch move_up_movement_path(m2)

      expect(response).to have_http_status(:unauthorized).or be_redirect
      expect(m2.reload.position).to eq(2)
    end
  end

  describe "PATCH /movements/:id/move_down" do
    it "swaps positions with the following movement when logged in" do
      log_in_through_controller

      patch move_down_movement_path(m2)

      expect(response).to redirect_to(work_path(work))
      expect(m2.reload.position).to eq(3)
      expect(m3.reload.position).to eq(2)
      expect(m1.reload.position).to eq(1)
    end

    it "is a no-op when already at the bottom" do
      log_in_through_controller

      patch move_down_movement_path(m3)

      expect(response).to redirect_to(work_path(work))
      expect(work.movements.order(:position).pluck(:id)).to eq([m1.id, m2.id, m3.id])
    end
  end
end
