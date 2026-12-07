require "application_system_test_case"

class CalculationsTest < ApplicationSystemTestCase
  setup do
    visit root_path
    if page.has_button?("Sair", wait: 0)
      click_button "Sair"
      assert_no_button "Sair"
    end
    visit login_path
    fill_in "E-mail", with: users(:ana).email
    fill_in "Senha do PSI Tributos", with: "senha-segura-12"
    click_button "Entrar"
    assert_button "Sair"
  end

  test "calcula a sessao de 150 e mostra paciente e liquido" do
    visit root_path

    assert_selector "h1", text: "Calcule o tributo da sessão com a redução de 60%"
    fill_in "Valor a calcular", with: "150,00"
    choose "Uma sessão"
    choose "Repassar ao paciente"
    click_button "Calcular tributos"

    assert_selector "h1", text: "Resultado"
    assert_text "R$ 6,78"
    assert_text "R$ 156,78"
    assert_text "R$ 6,72"
    assert_text "R$ 0,06"
    assert_text "Absorvendo o tributo, o paciente continuaria pagando R$ 150,00 e você ficaria com R$ 143,51."
  end

  test "exemplo do mes de 6000 confere a reducao" do
    visit root_path
    click_button "Mês de R$ 6.000"

    assert_text "R$ 271,20"
    assert_text "R$ 678,00"
    assert_text "acima de R$ 40.500,00"
  end

  test "valor zerado permanece no formulario com alerta" do
    visit root_path
    fill_in "Valor a calcular", with: "0"
    click_button "Calcular tributos"

    assert_selector "h1", text: "Calcule o tributo da sessão com a redução de 60%"
    assert_text "Revise os campos antes de calcular"
    assert_text "precisa ser maior que zero"
  end

  test "checklist soma o tributo de cada sim conforme o municipio" do
    visit new_checklist_path

    fill_in "Preço de cada sessão", with: "150"
    fill_in "Sessões neste mês", with: "20"
    fill_in "Município do consultório", with: "Sao Paulo"
    assert_selector "[data-city-option]", text: "São Paulo — SP"
    find("[data-city-option]", text: "São Paulo — SP").click
    choose "Não", name: "checklist[receita_saude]"
    choose "Sim", name: "checklist[carne_leao]"
    choose "Sim", name: "checklist[income_tax_filed]"
    choose "Sim", name: "checklist[iss_current]"
    choose "Não", name: "checklist[inss_individual]"

    assert_selector "#cobranca", text: "3.195,60"
    click_button "Ver o que falta"

    assert_selector "h1", text: "2 pontos para acertar"
    assert_text "Recibo de toda sessão no Receita Saúde?"
    assert_text "INSS como contribuinte individual?"
    assert_text "3.195,60"
  end
end
