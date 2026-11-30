# "Réglages": the account, the address of the house, the members, the notifications, the households, signing out.
# Out of the tabs: rarely visited.
class SettingsController < ApplicationController
  def show
    authorize Current.user, :update?, policy_class: UserPolicy
    @household = current_household
    @members_visible = @household && policy(HouseholdMember.new(household: @household)).index?
    @address_visible = @household && policy(@household).edit?
  end
end
