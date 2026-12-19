require "application_system_test_case"

class NotificationRulesTest < ApplicationSystemTestCase
  test "operator lists notification rules" do
    sign_in users(:operator)
    visit admin_notification_rules_path

    assert_selector "h1", text: "Regras de Notificação"
    assert_text notification_rules(:email_admins_alerta).name
  end

  test "coordinator creates an SMS rule for coordinators" do
    sign_in users(:coordinator)
    visit new_admin_notification_rule_path

    fill_in "Nome", with: "SMS Coordenadores — Alarme"
    select "SMS", from: "Canal"
    select "Alarme (3)", from: "Severidade mínima"
    check "Coordenadores"
    click_button "Criar Regra"

    assert_text "Regra criada com sucesso."
    assert_text "SMS Coordenadores — Alarme"
  end
end
