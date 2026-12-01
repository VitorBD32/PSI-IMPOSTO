class PagesController < ApplicationController
  skip_before_action :require_authentication

  def premises
    @premises = TaxPremise.ordered
  end

  def timeline
  end
end
