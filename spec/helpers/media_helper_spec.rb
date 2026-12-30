# spec/helpers/media_helper_spec.rb
require "rails_helper"

RSpec.describe MediaHelper, type: :helper do
  around do |example|
    keys = %w[MEDIA_HOST FILE_ROOT]
    saved = keys.each_with_object({}) { |k, h| h[k] = ENV[k] if ENV.key?(k) }
    example.run
  ensure
    keys.each do |k|
      if saved.key?(k)
        ENV[k] = saved[k]
      else
        ENV.delete(k)
      end
    end
  end

  describe "#media_url_for" do
    it "builds a URL from MEDIA_HOST, FILE_ROOT, and the media file_name" do
      ENV["MEDIA_HOST"] = "http://ourserver.com"
      ENV["FILE_ROOT"] = "recordings/mp3"

      media = double("Recording", file_name: "sowash_juice.mp3")

      expect(helper.media_url_for(media)).to eq("http://ourserver.com/recordings/mp3/sowash_juice.mp3")
    end

    it "normalizes extra leading/trailing slashes" do
      ENV["MEDIA_HOST"] = "http://ourserver.com/"
      ENV["FILE_ROOT"] = "/recordings/mp3/"

      media = double("Score", file_name: "/sowash_juice.pdf")

      expect(helper.media_url_for(media)).to eq("http://ourserver.com/recordings/mp3/sowash_juice.pdf")
    end

    it "raises when MEDIA_HOST is missing or blank" do
      ENV.delete("MEDIA_HOST")
      ENV["FILE_ROOT"] = "recordings/mp3"
      media = double("Recording", file_name: "track.mp3")

      expect { helper.media_url_for(media) }.to raise_error(RuntimeError, /MEDIA_HOST/)

      ENV["MEDIA_HOST"] = ""
      expect { helper.media_url_for(media) }.to raise_error(RuntimeError, /MEDIA_HOST/)
    end

    it "raises when FILE_ROOT is missing or blank" do
      ENV["MEDIA_HOST"] = "http://ourserver.com"
      ENV.delete("FILE_ROOT")
      media = double("Recording", file_name: "track.mp3")

      expect { helper.media_url_for(media) }.to raise_error(RuntimeError, /FILE_ROOT/)

      ENV["FILE_ROOT"] = "   "
      expect { helper.media_url_for(media) }.to raise_error(RuntimeError, /FILE_ROOT/)
    end
  end
end
