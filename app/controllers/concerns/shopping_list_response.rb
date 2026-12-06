# Every gesture on the shopping list comes back to it. Sent in the background (background_submit_controller.js, with
# the X-Background-Submit header), the answer is empty: the page refreshes itself once all its sendings are answered,
# and shows the message kept in the flash. Sent by Turbo or as a plain form, a redirect.
module ShoppingListResponse
  private

  # `to`: where a plain form came from (the sheet of a task, "Ajouter aux courses"), else the list.
  def back_to_list(notice: nil, alert: nil, to: nil)
    flash[:notice] = notice if notice
    flash[:alert] = alert if alert
    return head(:no_content) if request.headers["X-Background-Submit"]

    redirect_to to || shopping_items_path, status: :see_other
  end
end
