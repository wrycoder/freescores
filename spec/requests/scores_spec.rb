require 'rails_helper'

RSpec.describe "Scores", type: :request do
  let(:genre) { create(:genre) }
  let(:instrument) { create(:instrument) }
  let(:work) do
    build(:work, genre: genre).tap do |w|
      w.add_instruments({ instrument => 1 })
      w.save!
    end
  end
  let!(:movement) { create(:movement, work: work, title: 'I. Allegro', position: 1) }

  around do |example|
    previous_password = ENV["ADMIN_PASSWORD"]
    ENV["ADMIN_PASSWORD"] = 'password'
    define_environment
    example.run
  ensure
    clear_environment
    ENV["ADMIN_PASSWORD"] = previous_password
  end

  context "Adding scores" do
    it "can only be done by an authorized user" do
      get new_movement_score_path(movement)
      expect(response).to have_http_status(:redirect)
      expect(flash[:alert]).to match(/Please log in/)

      follow_redirect!
      log_in_through_controller

      get new_movement_score_path(movement)
      expect(response).to have_http_status(:success)
    end

    it "works without errors" do
      log_in_through_controller

      expect {
        post movement_scores_path(movement), params: {
          score: {
            label: "Sheet music for 1. Allegro",
            file_name: "allegro.pdf"
          }
        }
      }.to change(Score, :count).by(1)

      expect(response).to have_http_status(:redirect)
      follow_redirect!
      expect(response.body).to match(/#{Regexp.escape(work.title)}/)
    end

    it "handles invalid data correctly" do
      log_in_through_controller

      expect {
        post movement_scores_path(movement), params: {
          score: {
            label: "First Movement Music",
            file_name: "foobar.txt"
          }
        }
      }.not_to change(Score, :count)

      expect(response).to have_http_status(:bad_request)
      expect(response.body).to match(/must be in PDF/)
    end
  end

  context "destroying scores" do
    it "works without errors" do
      score = create(:score, file_name: "allegro.pdf", movement: movement)
      log_in_through_controller

      expect {
        delete score_path(score)
      }.to change(Score, :count).by(-1)

      expect(response).to have_http_status(:redirect)
      expect(flash[:notice]).to match(/Score deleted/)
      follow_redirect!
      expect(response.body).to match(/#{Regexp.escape(work.title)}/)
    end
  end
end
