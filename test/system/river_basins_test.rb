require "application_system_test_case"

class RiverBasinsTest < ApplicationSystemTestCase
  test "operator lists basins and opens a basin" do
    basin = river_basins(:bacia_belem)
    sign_in users(:operator)
    visit admin_river_basins_path

    assert_text basin.name
    find("a[aria-label='Ver detalhes de #{basin.name}']").click

    assert_current_path admin_river_basin_path(basin)
    assert_selector "h1", text: basin.name
  end

  test "coordinator edits a basin description" do
    basin = river_basins(:bacia_barigui)
    sign_in users(:coordinator)
    visit admin_river_basin_path(basin)

    click_link "Editar Bacia"
    fill_in "Descrição", with: "Descrição atualizada pelo teste."
    click_button "Salvar Alterações"

    assert_text "Bacia hidrográfica atualizada."
    assert_text "Descrição atualizada pelo teste."
  end
end
