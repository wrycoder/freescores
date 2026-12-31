require 'rails_helper'

RSpec.describe "LinerNotes", type: :request do
  let!(:genre) { create(:genre) }
  let!(:instrument) { create(:instrument) }
  let!(:work) do
    build(:work, genre: genre).tap do |w|
      w.add_instruments({ instrument => 1 })
      w.save!
    end
  end

  around(:each) do |example|
    original_admin_password = ENV['ADMIN_PASSWORD']
    ENV['ADMIN_PASSWORD'] = 'password'
    example.run
  ensure
    if original_admin_password.nil?
      ENV.delete('ADMIN_PASSWORD')
    else
      ENV['ADMIN_PASSWORD'] = original_admin_password
    end
  end

  describe "adding new liner notes" do
    it "gates access and validates work_id" do
      get new_liner_note_path
      expect(response).to have_http_status(:redirect)

      log_in_through_controller

      get new_liner_note_path(work_id: work.id)
      expect(response).to have_http_status(:success)
      expect(response.body).to include("Add liner note for #{work.title}")

      get new_liner_note_path(work_id: 12_352)
      expect(response).to have_http_status(:redirect)
      expect(flash[:alert]).to match(/Invalid work/)
    end

    it "allows user to create a new liner note" do
      log_in_through_controller

      expect {
        post liner_notes_path, params: {
          liner_note: {
            work_id: work.id,
            note: Cicero.words(100)
          }
        }
      }.to change(LinerNote, :count).by(1)

      expect(response).to have_http_status(:redirect)
    end
  end

  describe "editing existing liner notes" do
    let!(:liner_note) { create(:liner_note, work_id: work.id) }

    it "allows user to retrieve an existing liner note" do
      log_in_through_controller

      get edit_liner_note_path(work.id)
      expect(response).to have_http_status(:success)
      expect(response.body).to include(liner_note.note)
    end

    it "allows user to append text to an existing liner note" do
      log_in_through_controller

      updated_note = "#{liner_note.note} And then I added this."
      patch liner_note_path(liner_note), params: {
        liner_note: {
          note: updated_note,
          work_id: liner_note.work_id
        }
      }

      expect(response).to have_http_status(:redirect)
      expect(liner_note.reload.note).to eq(updated_note)
    end
  end
end
