# The refresh broadcast to every page showing the shopping list of a household (Shopping::RefreshList).
module ShoppingListHelpers
  def refresh_the_list_of(household)
    have_broadcasted_to("#{household.to_gid_param}:shopping").from_channel(Turbo::StreamsChannel)
  end
end

RSpec.configure { |config| config.include ShoppingListHelpers }
