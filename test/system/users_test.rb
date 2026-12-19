require "application_system_test_case"

class UsersTest < ApplicationSystemTestCase
  test "admin creates an operator who can then sign in" do
    sign_in users(:admin)
    visit new_admin_user_path

    fill_in "Nome", with: "Fernanda Lopes"
    fill_in "Email", with: "fernanda@naila.test"
    fill_in "Departamento", with: "Defesa Civil"
    select "Operador", from: "Cargo"
    fill_in "Senha", with: "senha-segura-123"
    fill_in "Confirmar Senha", with: "senha-segura-123"
    click_button "Criar Usuário"

    assert_text "Usuário criado com sucesso."
    assert_text "Fernanda Lopes"

    find("button[title='Sair']").click
    sign_in User.find_by!(email_address: "fernanda@naila.test"), password: "senha-segura-123"
    assert_text "Fernanda Lopes"
  end
end
