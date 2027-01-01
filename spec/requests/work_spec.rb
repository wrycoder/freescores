require "rails_helper"

RSpec.describe "Works", type: :request do
  let!(:trombone) { create(:instrument, name: "trombone", family: "brass", rank: 510) }
  let!(:oboe)     { create(:instrument, name: "oboe", family: "woodwinds", rank: 480) }
  let!(:piano)    { create(:instrument, name: "piano", family: "keyboard", rank: 900) }
  let!(:genre)    { create(:genre, name: "Miscellaneous Chamber Music") }

  let!(:works) do
    duos = 3.times.map do
      create_work_with_movement(genre: genre, instruments: { oboe => 1, piano => 1 })
    end
    trios = 2.times.map do
      create_work_with_movement(genre: genre, instruments: { trombone => 1, oboe => 1, piano => 1 })
    end
    duos + trios
  end

  let(:work) { works.first }
  let(:movement) { work.movements.first }

  def create_work_with_movement(genre:, instruments:, **attrs)
    w = build(:work, genre: genre, **attrs)
    w.add_instruments(instruments)
    w.save!
    create(:movement, work: w, title: "I. Allegro", position: 1)
    w
  end

  def create_recordings_for_all_works
    works.each do |w|
      m = w.movements.first || create(:movement, work: w, title: "I. Allegro", position: 1)
      m.recordings.create!(
        file_name: "#{Cicero.words(1)}.mp3",
        label: "Recording of #{w.title}"
      )
    end
  end

  def blank_parts_attributes
    (0..5).to_h { |i| [i.to_s, { instrument_id: "", quantity: 1 }] }
  end

  def parts_attributes_for(*instruments)
    attrs = blank_parts_attributes
    instruments.each_with_index do |inst, i|
      id = inst.respond_to?(:id) ? inst.id : inst
      attrs[i.to_s] = { instrument_id: id, quantity: 1 }
    end
    attrs
  end

  around do |example|
    previous_password = ENV["ADMIN_PASSWORD"]
    ENV["ADMIN_PASSWORD"] = "password"
    define_environment
    example.run
  ensure
    clear_environment
    ENV["ADMIN_PASSWORD"] = previous_password
  end

  context "when displaying a single work" do
    it "shows a properly-formatted list of instruments" do
      get work_path(work)
      formatted = ApplicationController.helpers.oxford_list(work.list_instruments)
      expect(response.body).to match(/#{Regexp.escape(formatted)}/)
    end

    it "shows links to associated scores" do
      score_1 = movement.scores.create!(
        file_name: "#{Cicero.words(1)}.pdf",
        label: "Score to #{work.title}"
      )
      score_2 = movement.scores.create!(
        file_name: "#{Cicero.words(1)}.pdf",
        label: "Score to #{work.title}"
      )

      get work_path(work)
      expect(response).to have_http_status(:success)
      expect(response.body).to match(/#{Regexp.escape(score_1.label)}/)
      expect(response.body).to match(/#{Regexp.escape(score_1.file_name)}/)
      expect(response.body).to match(/#{Regexp.escape(score_2.label)}/)
      expect(response.body).to match(/#{Regexp.escape(score_2.file_name)}/)
    end

    it "gives a logged-in user access to the liner note" do
      get work_path(work)
      expect(response).to have_http_status(:success)

      log_in_through_controller
      get work_path(work)
      expect(response.body).to match(/#{Regexp.escape(work.title)}/)
      expect(response.body).to match(/Add Liner Note/)

      create(:liner_note, work: work, note: Cicero.words(50))
      get work_path(work)
      expect(response.body).to match(/Edit Liner Note/)
    end

    it "enables a logged-in user to add a recording" do
      get work_path(work)
      expect(response.body).not_to match(/Add Recording/)

      log_in_through_controller
      get work_path(work)
      expect(response.body).to match(/Add Recording/)
    end

    it "enables a logged-in user to add a score" do
      get work_path(work)
      expect(response.body).not_to match(/Add Score/)

      log_in_through_controller
      get work_path(work)
      expect(response.body).to match(/Add Score/)
    end
  end

  context "when displaying multiple works" do
    before { create_recordings_for_all_works }

    it "filters works based on scope" do
      unrecorded = create_work_with_movement(genre: genre, instruments: { oboe => 1 })

      get works_path
      expect(response).to have_http_status(:ok)
      expect(response.body).not_to match(/#{Regexp.escape(unrecorded.title)}/)

      get works_path, params: { scope: :all }
      expect(response).to have_http_status(:ok)
      expect(response.body).to match(/#{Regexp.escape(unrecorded.title)}/)
    end

    it "sorts by genre_id" do
      get works_path, params: { sort_key: :genre_id, order: :ascending }
      page = Nokogiri::HTML(response.body)
      first_record = Work.order(:genre_id).first
      first_item = page.css(".works_list_row_1").first
      title_node = first_item.children[1].children[1].children[0].text
      expect(title_node).to match(/#{Regexp.escape(first_record.title)}/)
    end

    it "sorts by year composed, descending" do
      get works_path, params: { sort_key: :composed_in, order: :descending }
      page = Nokogiri::HTML(response.body)
      first_record = Work.order(:composed_in).last
      first_item = page.css(".works_list_row_1").first
      title_node = first_item.children[1].children[1].children[0].text
      expect(title_node).to match(/#{Regexp.escape(first_record.title)}/)
    end
  end

  context "when creating new works" do
    before { log_in_through_controller }

    it "screens for duplicates" do
      title = "Something Fancy"
      create_work_with_movement(genre: genre, instruments: { oboe => 1 }, title: title)

      post works_path, params: {
        work: {
          genre_id: genre.id,
          title: title,
          composed_in: 1978,
          parts_attributes: parts_attributes_for(oboe)
        }
      }

      expect(response).to have_http_status(:bad_request)
      expect(flash[:alert]).to match(/That title is already taken/)
    end

    it "correctly validates lyricist" do
      vocal_genre = create(:genre, name: "Art Song", vocal: true)
      soprano = create(:instrument, name: "soprano", family: "vocal")

      expect {
        post works_path, params: {
          work: {
            genre_id: vocal_genre.id,
            title: "Bada Bing",
            composed_in: 1974,
            parts_attributes: parts_attributes_for(soprano, piano)
          }
        }
      }.not_to change(Work, :count)

      expect(response).to have_http_status(:bad_request)
      expect(flash[:alert]).to match(/The music could not be added/)
    end

    it "accurately handles instrumental parts" do
      expect {
        post works_path, params: {
          work: {
            genre_id: genre.id,
            title: Cicero.words(3),
            score_link: "foo_bar.pdf",
            composed_in: 1996,
            parts_attributes: parts_attributes_for("83", work.id) # invalid instrument IDs
          }
        }
      }.to change(Work, :count).by(0).and change(Part, :count).by(0)

      expect(response).to have_http_status(:bad_request)

      expect {
        post works_path, params: {
          work: {
            genre_id: genre.id,
            title: Cicero.words(4),
            composed_in: 1978,
            parts_attributes: parts_attributes_for(oboe, piano)
          }
        }
      }.to change(Work, :count).by(1).and change(Part, :count).by(2)

      expect(response).to have_http_status(:success)
      expect(Work.last.scores.any?).to be false
    end

    it "ignores blank form inputs" do
      post works_path, params: {
        work: {
          genre_id: genre.id,
          title: Cicero.words(4),
          composed_in: 1978,
          score_link: "",
          parts_attributes: parts_attributes_for(oboe, piano)
        }
      }

      expect(response).to have_http_status(:success)
      expect(Work.last.scores.any?).to be false
    end
  end

  context "when editing existing works" do
    it "finds the right work" do
      expect { get edit_work_url }.to raise_error(ActionController::UrlGenerationError)

      get edit_work_url(work)
      expect(response).to have_http_status(:redirect)

      log_in_through_controller
      get edit_work_url(work)
      expect(response).to have_http_status(:success)
      expect(response.body).to match(/Composed in/)
      expect(response.body).to match(/Revised in/)
    end

    it "updates a work correctly" do
      expect(work.revised_in).to be_nil
      movement.recordings.destroy_all
      movement.scores.destroy_all

      log_in_through_controller
      patch work_url(work), params: {
        work: {
          revised_in: 2013,
          ascap: true
        }
      }

      expect(response).to have_http_status(:success)
      work.reload
      expect(work.revised_in).to eq(2013)
      expect(work.scores.any?).to be false
      expect(work.recordings.any?).to be false
      expect(work.ascap?).to be true
    end
  end

  context "when viewing existing works" do
    it "allows user to search by title" do
      title_fragment = work.title.split(" ")[1]
      get works_search_path, params: { search_term: title_fragment }
      expect(response).to have_http_status(:success)
      expect(response.body).to match(/#{Regexp.escape(title_fragment)}/)

      gandalf = create_work_with_movement(
        title: "Gandalf's Curse",
        genre: genre,
        instruments: { oboe => 1 }
      )
      get works_search_path, params: { search_term: gandalf.title }
      expect(response).to have_http_status(:success)
      expect(response.body).to include("Gandalf&#39;s Curse")
    end

    it "shows a message when no works match the search term" do
      get works_search_path, params: { search_term: "Clarity" }
      expect(response).to have_http_status(:ok)
      expect(flash.now[:notice]).to eq("No works found matching \"Clarity\".")
      expect(response.body).to include("No works found")
    end

    it "remembers the user's scope and sort_key" do
      get works_path
      page = Nokogiri::HTML(response.body)
      scope_form = page.at_xpath("//form[@class='scope-form']")
      expect(scope_form.attribute_nodes[0].value).to match(/sort_key/)
      expect(scope_form.attribute_nodes[0].value).to match(/composed_in/)
      scope_form.xpath(".//select/option[@selected]").each do |opt|
        expect(opt["value"]).to match(/recorded/)
      end

      search_form = page.at_xpath("//form[@class='search-form']")
      expect(search_form).not_to be_nil
      expect(search_form.attribute_nodes[0].value).to match(/scope/)
      expect(search_form.attribute_nodes[0].value).to match(/recorded/)

      get works_path, params: { sort_key: :genre_id, scope: :all }
      expect(response).to have_http_status(:success)
      page = Nokogiri::HTML(response.body)
      scope_form = page.at_xpath("//form[@class='scope-form']")
      expect(scope_form).not_to be_nil
      expect(scope_form.attribute_nodes[0].value).to match(/sort_key/)
      expect(scope_form.attribute_nodes[0].value).to match(/genre_id/)
      scope_form.xpath(".//select/option[@selected]").each do |opt|
        expect(opt["value"]).to match(/all/)
      end
    end

    it "allows user to see only vocal or instrumental works" do
      vocal_genre = create(:genre, name: "Song Cycle", vocal: true)
      soprano = create(:instrument, name: "soprano", rank: 10)
      song_cycle = create_work_with_movement(
        genre: vocal_genre,
        lyricist: "Stuart Smalley",
        instruments: { soprano => 1, piano => 1 }
      )

      get works_vocal_path
      expect(response).to have_http_status(:success)
      expect(response.body).to match(/#{Regexp.escape(song_cycle.title)}/)
      expect(response.body).not_to match(/#{Regexp.escape(work.title)}/)
      page = Nokogiri::HTML(response.body)
      expect(page.at_xpath("//a[@class='sort-by-title-link']")["href"])
        .to match(/#{Regexp.escape(works_vocal_path)}/)

      get works_instrumental_path
      expect(response).to have_http_status(:success)
      expect(response.body).not_to match(/#{Regexp.escape(song_cycle.title)}/)
      page = Nokogiri::HTML(response.body)
      expect(page.at_xpath("//a[@class='sort-by-genre-link']")["href"])
        .to match(/#{Regexp.escape(works_instrumental_path)}/)
    end
  end
end
