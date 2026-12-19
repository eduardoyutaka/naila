require "application_system_test_case"

class DashboardTest < ApplicationSystemTestCase
  test "operator sees the monitoring panel with severity counters, map and active alarms" do
    sign_in users(:operator)

    assert_selector "h1", text: "Painel de Monitoramento"
    %w[VIGILÂNCIA ATENÇÃO ALERTA ALARME EMERGÊNCIA].each { |level| assert_text level }
    assert_text "ESTAÇÕES CONECTADAS"
    assert_selector "[data-controller~='admin--map'] canvas", wait: 10
    assert_text alarms(:flood_alert_belem).name
  end

  test "dashboard loads without JavaScript errors" do
    sign_in users(:operator)
    assert_selector "[data-controller~='admin--map'] canvas", wait: 10

    errors = page.driver.browser.logs.get(:browser).select { |entry| entry.level == "SEVERE" }
    assert_empty errors.map(&:message)
  end

  test "sidebar links reach every section" do
    sign_in users(:admin)

    {
      "Estações" => admin_monitoring_stations_path,
      "Meteorologia" => admin_weather_path,
      "Alarmes" => admin_alarms_path,
      "Notificações" => admin_notification_rules_path,
      "Bacias" => admin_river_basins_path,
      "Usuários" => admin_users_path,
      "Painel" => admin_root_path
    }.each do |label, path|
      within("nav") { click_link label, match: :first }
      assert_current_path path
    end
  end
end
