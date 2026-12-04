module Shopping
  # Tells every page showing the shopping list of the household to refresh itself (a Turbo "refresh" stream, through
  # Solid Cable): an article added on one phone appears on the others. Sent once the change is saved, never when it
  # fails. On the list, background_submit_controller.js takes the refresh and lets it wait for the gestures not sent
  # yet. The stream only says "refresh": the page then asks for the list, with the rights of whoever looks at it.
  class RefreshList
    include Dry::Monads[:result]

    def call(household:)
      Turbo::StreamsChannel.broadcast_refresh_to(household, :shopping)
      Success()
    end
  end
end
