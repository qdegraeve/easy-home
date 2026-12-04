module Admin
  # The admin panel (ADR 0025): the accounts and the sponsorships, for the admins of the app only. Anyone else gets a
  # 404, as if the panel did not exist.
  class ApplicationController < Administrate::ApplicationController
    include Authentication

    before_action :require_admin

    private

    def require_admin
      head :not_found unless Current.user&.admin?
    end
  end
end
