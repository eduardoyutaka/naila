# CARTO basemap tiles need an API key; without one CARTO serves an
# "API KEY REQUIRED" watermark. The key is public by nature (it rides on every
# tile URL), so it's handed to the map controllers through a <meta> tag.
module BasemapHelper
  def carto_basemap_key
    ENV["CARTO_BASEMAP_KEY"].presence || Rails.application.credentials.dig(:carto, :basemap_key).presence
  end

  def carto_basemap_meta_tag
    key = carto_basemap_key
    tag.meta(name: "carto-basemap-key", content: key) if key
  end
end
