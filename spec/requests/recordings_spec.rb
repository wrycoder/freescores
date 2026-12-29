require 'rails_helper'

RSpec.describe "Recordings", type: :request do
  let(:genre) { create(:genre) }
  let(:instrument) { create(:instrument) }
  let(:work) do
    create(:work, genre: genre).tap do |w|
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

  context "Adding recordings" do
    it "can only be done by an authorized user" do
      get sessions_destroy_path
      get new_movement_recording_path(movement)
      expect(response).to have_http_status(:redirect)
      expect(flash[:alert]).to match(/Please log in/)

      follow_redirect!
      log_in_through_controller

      get new_movement_recording_path(movement)
      expect(response).to have_http_status(:success)
    end

    it "works without errors" do
      log_in_through_controller

      expect {
        post movement_recordings_path(movement), params: {
          recording: {
            label: "1. Allegro",
            file_name: "allegro.mp3"
          }
        }
      }.to change(Recording, :count).by(1)

      expect(response).to have_http_status(:redirect)
      follow_redirect!
      expect(response.body).to match(/#{Regexp.escape(work.title)}/)
    end

    it "handles invalid data correctly" do
      log_in_through_controller

      expect {
        post movement_recordings_path(movement), params: {
          recording: {
            label: "Recording of First Movement",
            file_name: "music.xls"
          }
        }
      }.not_to change(Recording, :count)

      expect(response).to have_http_status(:bad_request)
      expect(response.body).to match(/must be MP3/)
    end

  end

  context "Destroying recordings" do
    it "can be done without errors" do
      recording = create(:recording, file_name: "testrec.mp3", movement: movement)
      log_in_through_controller

      expect {
        delete recording_path(recording)
      }.to change(Recording, :count).by(-1)

      expect(response).to have_http_status(:redirect)
      expect(flash[:notice]).to match(/Recording deleted/)
      follow_redirect!
      expect(response.body).to match(/#{Regexp.escape(work.title)}/)
    end
  end
end
