require "application_system_test_case"

class AuthenticationTest < ApplicationSystemTestCase
  test "unauthenticated user is redirected to login" do
    visit admin_root_path
    assert_current_path login_path
  end

  test "user can sign in with valid credentials" do
    sign_in users(:admin)
    assert_text users(:admin).name
  end

  test "signing in reaches the dashboard without a full page reload" do
    visit login_path
    execute_script "window.__sameDocument = true"
    fill_in "Email", with: users(:admin).email_address
    fill_in "Senha", with: "password123"
    click_button "Entrar"

    assert_text "Painel de Monitoramento"
    assert evaluate_script("window.__sameDocument === true"),
      "login caused a full reload (layouts track different assets)"
  end

  test "user cannot sign in with wrong password" do
    visit login_path
    fill_in "Email", with: users(:admin).email_address
    fill_in "Senha", with: "wrongpassword"
    click_button "Entrar"

    assert_current_path login_path
  end

  test "user can sign out" do
    sign_in users(:admin)

    find("button[title='Sair']").click
    assert_current_path login_path
  end

  test "root redirects to login when unauthenticated" do
    visit root_path
    assert_current_path login_path
  end
end
