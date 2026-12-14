module Contacts
  # The star of the sheet of an address: one tap adds it to the favorites or takes it back. The sheet is shown again in
  # place (the dialog stays open), the list behind is refreshed once it is closed.
  class FavoritesController < ApplicationController
    def create
      change_favorite(true)
    end

    def destroy
      change_favorite(false)
    end

    private

    def change_favorite(favorite)
      contact = policy_scope(Contact).find(params[:contact_id])
      authorize contact, :update?
      contact.update!(favorite:)
      redirect_to contact_path(contact), status: :see_other
    end
  end
end
