# app/helpers/media_helper.rb
module MediaHelper
  def media_url_for(media)
    host = ENV["MEDIA_HOST"].to_s.strip
    root = ENV["FILE_ROOT"].to_s.strip
    file = media.file_name.to_s.strip
    raise "System misconfigured: no MEDIA_HOST defined" if host.empty?
    raise "System misconfigured: no FILE_ROOT defined" if root.empty?

    segments = [host, root, file].map { |s| s.gsub(%r{\A/+|/+\z}, "") }
    "#{segments[0]}/#{segments[1]}/#{segments[2]}"
  end

  def media_link_to(asset, fallback_label:)
    link_to(asset.label.presence || fallback_label, media_url_for(asset), class: "me-2")
  end
end
