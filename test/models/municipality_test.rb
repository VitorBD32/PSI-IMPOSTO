require "test_helper"

class MunicipalityTest < ActiveSupport::TestCase
  test "full text search encontra a capital pelo prefixo sem acento" do
    results = Municipality.search("sao paul")

    assert_equal "3550308", results.first.ibge_code
    assert_includes results.map(&:ibge_code), "2412609"
  end

  test "cidade do painel usa a aliquota publicada do item 04.16.01" do
    place = municipalities(:adamantina).to_place

    assert_equal BigDecimal("0.03"), place.iss_rate
    assert_match "03/09/2026", place.legal_basis
    assert_match "3%", place.legal_basis
  end

  test "capital fora do extrato continua com a aliquota ja conferida" do
    place = municipalities(:sao_paulo).to_place

    assert_equal "3550308", place.code
    assert_equal BigDecimal("0.02"), place.iss_rate
    assert_match "São Paulo", place.legal_basis
  end

  test "municipio sem publicacao pede a aliquota local" do
    place = municipalities(:santos).to_place

    assert_nil place.iss_rate
    assert_match "2% e 5%", place.legal_basis
  end
end
