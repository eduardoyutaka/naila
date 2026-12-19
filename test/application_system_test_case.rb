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

  # Under chromedriver 159, a tab that has gone through several Turbo form
  # submissions to the same URL can stop receiving input altogether (clicks,
  # keys and raw CDP events never reach the page, while scripts still run),
  # and the stuck state survives Capybara's reset into the next test. The
  # same steps in a plain Chrome 159 work, so start every test with a fresh
  # browser instead of reusing the tab.
  def after_teardown
    super
  ensure
    Capybara.current_session.quit
  end

  private

  def sign_in(user, password: "password123")
    visit login_path
    fill_in "Email", with: user.email_address
    fill_in "Senha", with: password
    click_button "Entrar"
    assert_current_path admin_root_path
  end
end
