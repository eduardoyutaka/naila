module Admin
  # Base class for the Mission Control jobs panel mounted at /admin/jobs
  # (see config.mission_control.jobs in config/application.rb): reuses the
  # app's login and only lets administrators in.
  class MissionControlBaseController < ApplicationController
    before_action :authenticate!
    before_action :require_admin

    private

    # Engine controllers only see their own routes; reach the app's via main_app.
    def redirect_to_sign_in
      redirect_to main_app.login_path, alert: "Você precisa fazer login para acessar esta página."
    end

    def require_admin
      return if current_user.admin?

      redirect_to main_app.admin_root_path, alert: "Você não tem permissão para realizar esta ação."
    end
  end
end
