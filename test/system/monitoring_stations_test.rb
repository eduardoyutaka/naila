require "application_system_test_case"

class MonitoringStationsTest < ApplicationSystemTestCase
  test "operator lists stations and opens a station" do
    sign_in users(:operator)
    visit admin_monitoring_stations_path

    station = monitoring_stations(:estacao_belem)
    assert_text station.name
    find("a[aria-label='Ver detalhes de #{station.name}']").click

    assert_current_path admin_monitoring_station_path(station)
    assert_selector "h1", text: station.name
  end

  test "coordinator creates a station" do
    sign_in users(:coordinator)
    visit new_admin_monitoring_station_path

    fill_in "Nome", with: "Pluviômetro Teste"
    fill_in "ID Externo", with: "PLUV-TESTE-01"
    fill_in "Fonte de Dados", with: "cemaden"
    fill_in "Latitude", with: "-25.4284"
    fill_in "Longitude", with: "-49.2733"
    select river_basins(:bacia_belem).name, from: "Bacia Hidrográfica"
    click_button "Criar Estação"

    assert_text "Estação criada com sucesso."
    assert_selector "h1", text: "Pluviômetro Teste"
  end

  test "coordinator edits a station" do
    station = monitoring_stations(:estacao_barigui)
    sign_in users(:coordinator)
    visit admin_monitoring_station_path(station)

    click_link "Editar Estação"
    fill_in "Nome", with: "Estação Barigui — Renomeada"
    click_button "Salvar Alterações"

    assert_text "Estação atualizada com sucesso."
    assert_selector "h1", text: "Estação Barigui — Renomeada"
  end
end
