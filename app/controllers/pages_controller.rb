class PagesController < ApplicationController
  def premises
    @premises = TaxPremise.ordered
  end

  def timeline
  end
end
