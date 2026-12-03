# "Parrainer quelqu'un" (ADR 0024), from "Mon compte", for the admins: e-mail a link that creates an account, list the
# links not used yet, cancel one.
class SponsorshipsController < ApplicationController
  def index
    authorize Invitation, policy_class: SponsorshipPolicy
    load_pending
    @invitation = Invitation.new
  end

  def create
    authorize Invitation, policy_class: SponsorshipPolicy
    result = Invitations::Sponsor.new.call(created_by: Current.user, email: params.dig(:invitation, :email))

    if result.success?
      redirect_to sponsorships_path, notice: t(".success", email: result.value!.email)
    else
      code, @invitation = result.failure
      flash.now[:alert] = t(".not_sent") if code == :not_sent
      load_pending
      render :index, status: :unprocessable_content
    end
  end

  def destroy
    invitation = authorize(find_sponsorship, policy_class: SponsorshipPolicy)
    invitation.destroy!
    redirect_to sponsorships_path, notice: t(".success", email: invitation.email), status: :see_other
  end

  private

  def find_sponsorship
    policy_scope(Invitation, policy_scope_class: SponsorshipPolicy::Scope).find(params[:id])
  end

  def load_pending
    @pending = policy_scope(Invitation, policy_scope_class: SponsorshipPolicy::Scope).usable.order(:created_at)
  end
end
