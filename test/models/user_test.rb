require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "grava senha apenas como hash e autentica" do
    user = User.create!(
      name: "Carla Dias",
      email: "Carla@Example.com",
      password: "senha-segura-12",
      password_confirmation: "senha-segura-12",
      provider: "password",
      consent_at: Time.current,
      consent_version: User::CONSENT_VERSION,
      adult: "1"
    )

    stored = User.find(user.id)
    assert_equal "carla@example.com", stored.email
    assert_nil stored.password
    assert stored.authenticate("senha-segura-12")
    assert_not_equal "senha-segura-12", stored.password_digest
  end

  test "recusa senha curta e cadastro sem consentimento" do
    user = User.new(
      name: "Carla",
      email: "carla@example.com",
      password: "curta",
      password_confirmation: "curta",
      provider: "password"
    )

    assert_not user.valid?
    assert_includes user.errors[:password], "precisa ter pelo menos 12 caracteres"
    assert_includes user.errors[:consent_version], "precisa ser aceita"
    assert_includes user.errors[:base], "A conta é só para maiores de 18 anos."
  end

  test "nao revela se o e-mail existe" do
    assert_nil User.authenticate_by_password("nao-existe@example.com", "senha-segura-12")
    assert_nil User.authenticate_by_password(users(:ana).email, "senha-errada-12")
    assert_equal users(:ana), User.authenticate_by_password(" Ana@Example.com ", "senha-segura-12")
  end

  test "exportacao nao inclui segredo" do
    data = users(:ana).personal_data

    assert_equal "ana@example.com", data[:email]
    assert_not data.key?(:password_digest)
    assert_not data.key?(:session_token)
    assert_not data.key?(:google_uid)
  end

  test "gera chave primaria uuid v7 e identifica administrador" do
    user = User.create!(
      name: "Teste UUID",
      email: "uuid@example.com",
      password: "senha-segura-12",
      password_confirmation: "senha-segura-12",
      provider: "password",
      consent_at: Time.current,
      consent_version: User::CONSENT_VERSION,
      adult: "1"
    )

    assert_match(/\A[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\z/i, user.id)
    assert_not user.admin?
    assert users(:admin).admin?
  end

  test "nao permite remover unico metodo de autenticacao" do
    assert_not users(:ana).disable_local_password!
    assert_not users(:ana).unlink_google!
  end

  test "recusa senha multibyte que excede 72 bytes do bcrypt" do
    multibyte_password = "é" * 40 # 40 caracteres, 80 bytes em UTF-8
    user = User.new(
      name: "Carla",
      email: "multibyte@example.com",
      password: multibyte_password,
      password_confirmation: multibyte_password,
      provider: "password",
      consent_at: Time.current,
      consent_version: User::CONSENT_VERSION,
      adult: "1"
    )

    assert_not user.valid?
    assert_includes user.errors[:password], "pode ter no máximo 72 bytes"
  end
end
