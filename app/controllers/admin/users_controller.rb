module Admin
  # The accounts (ADR 0025). Creating one sends a sponsorship link to its address (ADR 0024): the person creates the
  # account. Editing sets admin and the AI; disabling one signs it out everywhere and keeps it from signing in again.
  class UsersController < Admin::ApplicationController
    def create
      result = Invitations::Sponsor.new.call(created_by: Current.user, email: resource_params[:email])
      if result.success?
        return redirect_to(admin_invitations_path, notice: t(".success", email: result.value!.email))
      end

      code, invitation = result.failure
      user = User.new(email: invitation.email)
      invitation.errors.each { |error| user.errors.add(error.attribute, error.message) }
      user.errors.add(:base, t(".not_sent")) if code == :not_sent
      render :new, locals: { page: Administrate::Page::Form.new(dashboard, user) }, status: :unprocessable_content
    end

    def update
      user = requested_resource
      if user == Current.user && resource_params[:admin] == "0"
        return redirect_to(admin_user_path(user), alert: t(".self_admin"))
      end

      super
    end

    def disable
      result = Accounts::Disable.new.call(user: requested_resource, by: Current.user)
      notice, alert = result.success? ? [ t(".success"), nil ] : [ nil, t(".#{result.failure.first}") ]
      redirect_to admin_user_path(requested_resource), notice:, alert:
    end

    def enable
      requested_resource.update!(disabled_at: nil)
      redirect_to admin_user_path(requested_resource), notice: t(".success")
    end

    private

    def default_sorting_attribute
      :created_at
    end
  end
end
