require "application_system_test_case"

# The admin must fit a phone screen (390px) without horizontal scrolling.
class ResponsiveLayoutTest < ApplicationSystemTestCase
  setup do
    sign_in users(:admin)
    page.driver.browser.manage.window.resize_to(390, 844)
  end

  test "detail pages with charts fit a phone screen" do
    [
      admin_alarm_path(alarms(:flood_alert_belem)),
      admin_monitoring_station_path(monitoring_stations(:estacao_belem)),
      admin_river_basin_path(river_basins(:bacia_belem))
    ].each do |path|
      visit path
      assert_selector "canvas", minimum: 1, wait: 10

      overflow = evaluate_script("document.documentElement.scrollWidth - window.innerWidth")
      assert_operator overflow, :<=, 0, "#{path} scrolls sideways by #{overflow}px at 390px"
    end
  end

  test "list pages fit a phone screen" do
    [ admin_root_path, admin_monitoring_stations_path, admin_alarms_path, admin_river_basins_path,
      admin_notification_rules_path, admin_users_path, admin_weather_path ].each do |path|
      visit path

      overflow = evaluate_script("document.documentElement.scrollWidth - window.innerWidth")
      assert_operator overflow, :<=, 0, "#{path} scrolls sideways by #{overflow}px at 390px"
    end
  end
end
