require "test_helper"

# Chrome 159+ rejects the wildcard origin Capybara 3.40 passes to
# Storage.clearDataForOrigin when resetting the session between tests
# ("invalid argument: * is not a valid URL"). Clear the app server's own
# origin instead, which is the only origin system tests ever visit.
module ChromeWildcardOriginReset
  private

  def execute_cdp(cmd, params = {})
    if cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"
      super("Network.clearBrowserCookies")
      origin = Capybara.current_session.server&.base_url
      params = params.merge(origin: origin)
      return unless origin
    end

    super
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeWildcardOriginReset)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 900 ]

  private

  def sign_in(user, password: "password123")
    visit login_path
    fill_in "Email", with: user.email_address
    fill_in "Senha", with: password
    click_button "Entrar"
    assert_current_path admin_root_path
  end
end
