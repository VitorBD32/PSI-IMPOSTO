require "test_helper"

class TaxPremiseTest < ActiveSupport::TestCase
  test "a regra em destaque e a de 2027" do
    assert_equal 2027, TaxPremise.current.year
    assert_equal BigDecimal("0.0448"), TaxPremise.current.effective_cbs_rate
    assert_equal BigDecimal("0.0004"), TaxPremise.current.effective_ibs_rate
  end
end
