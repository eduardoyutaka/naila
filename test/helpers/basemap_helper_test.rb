require "test_helper"

class BasemapHelperTest < ActionView::TestCase
  setup { @original_key = ENV.delete("CARTO_BASEMAP_KEY") }
  teardown { ENV["CARTO_BASEMAP_KEY"] = @original_key }

  test "carto_basemap_key prefers the CARTO_BASEMAP_KEY env var" do
    ENV["CARTO_BASEMAP_KEY"] = "env-key"
    with_credentials_key("cred-key") { assert_equal "env-key", carto_basemap_key }
  end

  test "carto_basemap_key falls back to credentials" do
    with_credentials_key("cred-key") { assert_equal "cred-key", carto_basemap_key }
  end

  test "carto_basemap_key is nil when no key is configured" do
    with_credentials_key(nil) { assert_nil carto_basemap_key }
  end

  test "carto_basemap_meta_tag renders the key for the map controllers" do
    ENV["CARTO_BASEMAP_KEY"] = "env-key"
    assert_dom_equal '<meta name="carto-basemap-key" content="env-key">', carto_basemap_meta_tag
  end

  test "carto_basemap_meta_tag renders nothing without a key" do
    with_credentials_key(nil) { assert_nil carto_basemap_meta_tag }
  end

  private
    # Minitest 6 ships without `stub`; temporarily shadow credentials#dig instead.
    def with_credentials_key(value)
      credentials = Rails.application.credentials
      credentials.define_singleton_method(:dig) { |*keys| keys == [ :carto, :basemap_key ] ? value : super(*keys) }
      yield
    ensure
      credentials.singleton_class.remove_method(:dig)
    end
end
