require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  test "active user signs in" do
    post login_path, params: { email_address: users(:operator).email_address, password: "password123" }

    assert_redirected_to admin_root_path
    assert_equal users(:operator), Session.last.user
  end

  test "inactive user cannot sign in even with the right password" do
    assert_no_difference "Session.count" do
      post login_path, params: { email_address: users(:inactive).email_address, password: "password123" }
    end

    assert_redirected_to login_path
    follow_redirect!
    assert_select "body", text: /Usuário inativo/
  end

  test "deactivating a user ends their existing sessions" do
    user = users(:operator)
    sign_in_as user
    get admin_root_path
    assert_response :success

    user.update!(active: false)

    get admin_root_path
    assert_redirected_to login_path
  end
end
