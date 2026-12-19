require "application_system_test_case"

class AlarmsTest < ApplicationSystemTestCase
  test "operator lists alarms and opens a firing alarm" do
    alarm = alarms(:flood_alert_belem)
    sign_in users(:operator)
    visit admin_alarms_path

    assert_selector "h1", text: "Alarmes"
    find("a[aria-label='Ver detalhes de #{alarm.name}']").click

    assert_current_path admin_alarm_path(alarm)
    assert_selector "h1", text: alarm.name
    assert_no_button "Desativar Alarme"
  end

  test "coordinator acknowledges a firing alarm" do
    alarm = alarms(:flood_alert_belem)
    sign_in users(:coordinator)
    visit admin_alarm_path(alarm)

    click_button "Reconhecer Alarme"

    assert_text "Alarme reconhecido."
    assert_selector "[data-testid='acknowledgment-info']", text: users(:coordinator).name
  end

  test "coordinator disables and re-enables an alarm" do
    alarm = alarms(:flood_alert_belem)
    sign_in users(:coordinator)
    visit admin_alarm_path(alarm)

    click_button "Desativar Alarme"
    assert_text "Alarme desativado."

    click_button "Ativar Alarme"
    assert_text "Alarme ativado."
  end

  test "coordinator edits an alarm" do
    alarm = alarms(:flood_alert_belem)
    sign_in users(:coordinator)
    visit edit_admin_alarm_path(alarm)

    fill_in "Nome", with: "Alerta Belém — Ajustado"
    click_button "Salvar Alterações"

    assert_text "Alarme atualizado com sucesso."
    assert_selector "h1", text: "Alerta Belém — Ajustado"
  end
end
