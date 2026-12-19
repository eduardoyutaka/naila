require "application_system_test_case"

class WeatherTest < ApplicationSystemTestCase
  test "operator opens the weather page" do
    sign_in users(:operator)
    visit admin_weather_path

    assert_selector "h1", text: "Meteorologia"
  end
end
