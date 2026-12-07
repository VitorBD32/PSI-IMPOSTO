require "application_system_test_case"

class AuthenticationTest < ApplicationSystemTestCase
  test "cadastro com senha abre a calculadora" do
    visit signup_path

    fill_in "Nome", with: "Carla Dias"
    fill_in "E-mail", with: "carla@example.com"
    fill_in "Senha", with: "uma-senha-grande"
    fill_in "Confirme a senha", with: "uma-senha-grande"
    check "Sou maior de 18 anos."
    check "Li e aceito a política de privacidade."
    click_button "Criar conta"

    assert_selector "h1", text: "Calcule o tributo da sessão com a redução de 60%"
    assert_text "Conta criada"
  end

  test "senha errada nao reaparece na pagina" do
    visit login_path
    fill_in "E-mail", with: users(:ana).email
    fill_in "Senha do PSI Tributos", with: "senha-que-nao-pode-vazar"
    click_button "Entrar"

    assert_text "E-mail ou senha do PSI Tributos não conferem."
    assert_no_text "senha-que-nao-pode-vazar"
  end
end
