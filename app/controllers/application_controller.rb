class ApplicationController < ActionController::Base
  include Authentication

  # Chrome e similares. Os testes usam o cliente do Rails e não enviam um navegador.
  allow_browser versions: :modern unless Rails.env.test?
end
