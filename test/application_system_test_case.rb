require "test_helper"

# O Chrome atual rejeita origin "*" no comando de limpeza usado pelo Capybara no fim do teste.
module ChromeResetCompat
  def reset!
    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError
    browser.navigate.to("about:blank")
  end
end

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ]
end

Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeResetCompat)
