require "test_helper"

# The Mission Control jobs panel (/admin/jobs) reuses the app's login and is
# restricted to administrators; there is no separate shared password.
class Admin::JobsAccessTest < ActionDispatch::IntegrationTest
  test "visitors are sent to the login page" do
    get "/admin/jobs"

    assert_redirected_to "/login"
  end

  test "operators and coordinators are refused" do
    %i[operator coordinator].each do |role|
      sign_in_as users(role)
      get "/admin/jobs"

      assert_redirected_to "/admin"
      delete "/logout"
    end
  end

  test "administrators open the jobs panel without HTTP basic auth" do
    sign_in_as users(:admin)
    get "/admin/jobs"

    assert_response :success
    assert_select "body", text: /Queues|Filas|Jobs/i
  end
end
