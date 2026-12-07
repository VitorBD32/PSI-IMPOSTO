require "test_helper"

# O Chrome atual rejeita origin "*" no comando de limpeza usado pelo Capybara no fim do teste.
module ChromeResetCompat
  def reset!
    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError
    nil
  ensure
    clear_cookies_on_app_host
  end

  def clear_cookies_on_app_host
    return unless @browser

    @browser.navigate.to("http://#{Capybara.server_host}:#{Capybara.server_port}/")
    @browser.manage.delete_all_cookies
  rescue StandardError
    nil
  end
end

# O Chrome 158 devolve UnknownError quando o nó some no meio da navegação,
# em vez de StaleElementReferenceError. Sem isso o Capybara não tenta de novo.
module ChromeDetachedNode
  def invalid_element_errors
    super + [ Selenium::WebDriver::Error::UnknownError ]
  end
end

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ]
end

Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeResetCompat)
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeDetachedNode)
