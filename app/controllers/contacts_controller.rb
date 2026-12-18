# The useful addresses of the community (ADR 0029, "Adresses"; ADR 0033): a doctor, a plumber, a restaurant, those of
# every household of the user grouped by category with the favorites first. show is the sheet of an address: a modal
# over the list (a page when visited directly). Members add and change them; a guest never sees them. Opening an
# address never changes the active household.
class ContactsController < ApplicationController
  include HouseholdChoice

  def index
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize Contact
    @groups = ContactGroupsQuery.new(policy_scope(Contact).includes(:household)).call
    @address_books = ContactPolicy::Scope.new(Current.user, Contact).households.order(:name, :id)
    @creatable_households = creatable_households(Contact)
  end

  def show
    @contact = find_contact
  end

  def new
    return redirect_to(new_household_path) unless current_household

    @contact = household_for_new(Contact, nil).contacts.build(category: "other")
    authorize @contact
    @households = creatable_households(Contact)
  end

  def create
    return redirect_to(new_household_path) unless current_household

    @contact = household_for_new(Contact, params[:household_id]).contacts.build(contact_params)
    authorize @contact

    if @contact.save
      redirect_to contacts_path, notice: t(".success", name: @contact.name)
    else
      @households = creatable_households(Contact)
      render :new, status: :unprocessable_content
    end
  end

  def edit
    @contact = find_contact
  end

  def update
    @contact = find_contact

    if @contact.update(contact_params)
      redirect_to contacts_path, notice: t(".success", name: @contact.name)
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    contact = find_contact
    contact.destroy!
    redirect_to contacts_path, notice: t(".success", name: contact.name), status: :see_other
  end

  private

  def find_contact
    policy_scope(Contact).find(params[:id]).tap { |contact| authorize contact }
  end

  def contact_params
    params.expect(contact: [ :name, :category, :phone, :address, :url, :notes, :favorite ])
  end
end
